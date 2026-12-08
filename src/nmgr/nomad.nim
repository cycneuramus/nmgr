import
  std/[algorithm, json, logging, osproc, paths, sequtils, streams, strformat, strutils]
import ./[errors, jobs]

type
  Runner* = proc(cmd: seq[string], workingDir: Path): int
  Capturer* = proc(cmd: seq[string], workingDir: Path): string
  NomadClient* = object
    dryRun*, detach*, purge*: bool
    runCmd*: Runner
    captureCmd*: Capturer

  Task* = object
    group*, name*: string

proc runProcess*(cmd: seq[string], workingDir = Path("")): int =
  let process = startProcess(
    cmd[0], $workingDir, cmd[1 ..^ 1], options = {poUsePath, poParentStreams}
  )
  defer:
    process.close()
  process.waitForExit()

proc captureProcess*(cmd: seq[string], workingDir = Path("")): string =
  let process = startProcess(cmd[0], $workingDir, cmd[1 ..^ 1], options = {poUsePath})
  defer:
    process.close()
  # `nomad operator api` reads stdin to EOF when it is not a TTY.
  process.inputStream.close()
  result = process.outputStream.readAll()
  let errOut = process.errorStream.readAll().strip()
  if process.waitForExit() != 0:
    let cmdStr = cmd.join(" ")
    fail fmt"{cmdStr} failed: {errOut}"

proc parseNomadJson*(body: string): JsonNode =
  try:
    parseJson(body)
  except JsonParsingError as e:
    fail fmt"Failed to parse JSON response: {e.msg}"

iterator tasks(job: JsonNode): JsonNode =
  for group in job{"TaskGroups"}.getElems():
    for task in group{"Tasks"}.getElems():
      yield task

func images*(job: JsonNode): seq[string] =
  for task in job.tasks:
    let image = task{"Config", "image"}.getStr()
    if image.len > 0:
      result.add(image)
  result = result.deduplicate()
  result.sort()

using self: NomadClient

proc run*(self; cmd: seq[string], workingDir = Path("")): int =
  let cmdStr = cmd.join(" ")
  if self.dryRun:
    info fmt"[DRY RUN] {cmdStr}"
    return 0
  debug fmt"Executing: {cmdStr}"
  self.runCmd(cmd, workingDir)

proc capture(self; cmd: seq[string], workingDir = Path("")): string =
  let cmdStr = cmd.join(" ")
  debug fmt"Executing: {cmdStr}"
  self.captureCmd(cmd, workingDir)

proc api(self; path: string): JsonNode =
  # Force GET: `operator api` defaults to POST when stdin is not a TTY

  self
  .capture(@["nomad", "operator", "api", "-X", "GET", path], Path(""))
  .parseNomadJson()

proc liveImages*(self; jobName: string): seq[string] =
  self.api("/v1/job/" & jobName).images

proc specImages*(self; job: NomadJob): seq[string] =
  let output = self.capture(
    @["nomad", "job", "run", "-output", $job.specPath], job.specPath.parentDir
  )
  output.parseNomadJson(){"Job"}.images

proc tasks*(self; jobName: string): seq[Task] =
  for group in self.api("/v1/job/" & jobName){"TaskGroups"}.getElems():
    for task in group{"Tasks"}.getElems():
      let name = task{"Name"}.getStr()
      if name.len > 0:
        result.add(Task(group: group{"Name"}.getStr(), name: name))
  if result.len == 0:
    fail fmt"No tasks found for {jobName}"

proc allocId*(self; jobName: string, group: string): string =
  for alloc in self.api("/v1/job/" & jobName & "/allocations").getElems():
    if alloc{"ClientStatus"}.getStr() == "running" and alloc{"TaskGroup"}.getStr == group:
      result = alloc{"ID"}.getStr()
      break
  if result.len == 0:
    fail fmt"No allocation found for {jobName}"

proc runningJobNames*(self): seq[string] =
  for job in self.api("/v1/jobs").getElems():
    # "ID" is the name in hcl specs' `job "..."`
    let id = job{"ID"}.getStr()
    if id.len > 0 and job{"Status"}.getStr() != "dead":
      result.add(id)
  debug fmt"Running jobs from API: {result}"

proc runJob*(self; job: NomadJob) =
  var cmd = @["nomad", "run"]
  if self.detach and not job.isInfra:
    cmd.add("-detach")
  cmd.add($job.specPath)

  if self.run(cmd, workingDir = job.specPath.parentDir) != 0:
    fail fmt"{job.name}: 'nomad run' failed"
  if not self.dryRun:
    info fmt"{job.name}: started"

proc stopJob*(self; jobName: string) =
  var cmd = @["nomad", "job", "stop"]
  if self.purge:
    cmd.add("-purge")
  if self.run(cmd & jobName) != 0:
    fail fmt"{jobName}: 'nomad job stop' failed"
  if not self.dryRun:
    info fmt"{jobName}: stopped (purge={self.purge})"

proc tailLogs*(self; task: Task, jobName: string) =
  let allocId = self.allocId(jobName, task.group)
  discard self.run(@["nomad", "logs", "-f", "-task", task.name, allocId])

proc allocExec*(self; task: Task, jobName: string, subCmd: seq[string]): int =
  let allocId = self.allocId(jobName, task.group)
  self.run(@["nomad", "alloc", "exec", "-task", task.name, allocId] & subCmd)
