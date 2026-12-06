import std/[algorithm, json, osproc, paths, sequtils, streams, strformat, strutils]
import ./[errors, jobs, logging]

type
  Runner* = proc(cmd: seq[string], workingDir: Path): int
  Capturer* = proc(cmd: seq[string], workingDir: Path): string
  NomadClient* = object
    dryRun*, detach*, purge*: bool
    runCmd*: Runner
    captureCmd*: Capturer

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
    raise newException(NomadError, fmt"{cmdStr} failed: {errOut}")

proc parseNomadJson*(body: string): JsonNode =
  debug "Parsing JSON response"
  try:
    parseJson(body)
  except JsonParsingError as e:
    raise newException(NomadError, fmt"Failed to parse JSON response: {e.msg}")

iterator tasks(job: JsonNode): JsonNode =
  for group in job{"TaskGroups"}.getElems():
    for task in group{"Tasks"}.getElems():
      yield task

func collectImages(node: JsonNode, images: var seq[string]) =
  if node.isNil:
    return
  case node.kind
  of JObject:
    let image = node{"image"}.getStr()
    if image.len > 0:
      images.add(image)
    for _, value in node:
      collectImages(value, images)
  of JArray:
    for item in node:
      collectImages(item, images)
  else:
    discard

func images*(job: JsonNode): seq[string] =
  for task in job.tasks:
    collectImages(task{"Config"}, result)
  result.deduplicate()

func taskNames*(job: JsonNode): seq[string] =
  for task in job.tasks:
    let name = task{"Name"}.getStr()
    if name.len > 0:
      result.add(name)

func runningAllocId*(allocs: JsonNode): string =
  for alloc in allocs.getElems():
    if alloc{"ClientStatus"}.getStr() == "running":
      return alloc{"ID"}.getStr()

func runningJobNames*(jobs: JsonNode): seq[string] =
  for job in jobs.getElems():
    let name = job{"Name"}.getStr()
    if name.len > 0 and job{"Status"}.getStr() != "dead":
      result.add(name)

using self: NomadClient

proc run(self; cmd: seq[string], workingDir = Path("")): int =
  let cmdStr = cmd.join(" ")
  if self.dryRun:
    info fmt"[DRY RUN] {cmdStr}"
    return 0
  debug fmt"Executing: {cmdStr}"
  self.runCmd(cmd, workingDir)

proc api(self; path: string): JsonNode =
  # Force GET: `operator api` defaults to POST when stdin is not a TTY

  self
  .captureCmd(@["nomad", "operator", "api", "-X", "GET", path], Path(""))
  .parseNomadJson()

proc liveImages*(self; jobName: string): seq[string] =
  self.api("/v1/job/" & jobName).images.sorted()

proc specImages*(self; job: NomadJob): seq[string] =
  let output = self.captureCmd(
    @["nomad", "job", "run", "-output", $job.specPath], job.specPath.parentDir
  )
  output.parseNomadJson(){"Job"}.images.sorted()

proc tasks*(self; jobName: string): seq[string] =
  result = self.api("/v1/job/" & jobName).taskNames()
  if result.len == 0:
    raise newException(NomadError, fmt"No tasks found for {jobName}")

proc allocId*(self; jobName: string): string =
  result = self.api("/v1/job/" & jobName & "/allocations").runningAllocId()
  if result.len == 0:
    raise newException(NomadError, fmt"No allocation found for {jobName}")

proc runningJobNames*(self): seq[string] =
  result = self.api("/v1/jobs").runningJobNames()
  debug fmt"Running jobs from API: {result}"

proc runJob*(self; job: NomadJob) =
  var cmd = @["nomad", "run"]
  if self.detach and not job.isInfra:
    cmd.add("-detach")
  cmd.add($job.specPath)

  if self.run(cmd, workingDir = job.specPath.parentDir) != 0:
    raise newException(NomadError, fmt"'nomad run' failed for {job.name}")
  if not self.dryRun:
    info fmt"Started job: {job.name}"

proc stopJob*(self; jobName: string) =
  var cmd = @["nomad", "job", "stop"]
  if self.purge:
    cmd.add("-purge")
  if self.run(cmd & jobName) != 0:
    raise newException(NomadError, fmt"'nomad job stop' failed for {jobName}")
  if not self.dryRun:
    info fmt"Stopped job: {jobName} (purge={self.purge})"

proc tailLogs*(self; taskName: string, jobName: string) =
  let allocId = self.allocId(jobName)
  discard self.run(@["nomad", "logs", "-f", "-task", taskName, allocId])

proc allocExec*(self; taskName: string, jobName: string, subCmd: seq[string]): int =
  let allocId = self.allocId(jobName)
  self.run(@["nomad", "alloc", "exec", "-task", taskName, allocId] & subCmd)
