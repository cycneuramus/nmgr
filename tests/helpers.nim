import std/[dirs, json, paths, tables]
import nmgr/[jobs, nomad]

type
  CmdCall* = (seq[string], Path)
  FakeNomad* = ref object
    responses*: Table[string, string]
    commands*: seq[CmdCall]
    captures*: seq[CmdCall]
    exitCodes*: seq[int]
    specOutput*: Table[string, string]

proc newFake*(): FakeNomad =
  FakeNomad()

proc client*(f: FakeNomad, dryRun = false, detach = false, purge = false): NomadClient =
  proc fakeRun(cmd: seq[string], workingDir: Path): int =
    f.commands.add((cmd, workingDir))
    if f.exitCodes.len > 0:
      result = f.exitCodes[0]
      f.exitCodes.delete(0)

  proc fakeCapture(cmd: seq[string], workingDir: Path): string =
    f.captures.add((cmd, workingDir))
    let key = cmd[^1]
    if f.responses.hasKey(key):
      return f.responses[key]
    if f.specOutput.hasKey(key):
      return f.specOutput[key]
    if cmd.len >= 3 and cmd[0 .. 2] == @["nomad", "operator", "api"]:
      return "{}"
    """{"Job": {}}"""

  NomadClient(
    dryRun: dryRun,
    detach: detach,
    purge: purge,
    runCmd: fakeRun,
    captureCmd: fakeCapture,
  )

proc mkJob*(name: string, infra = false): NomadJob =
  NomadJob(
    name: name,
    specPath: Path("/jobs") / Path(name) / Path(name & ".hcl"),
    isInfra: infra,
  )

proc runningJson*(names: openArray[string]): string =
  var jobs = newJArray()
  for name in names:
    jobs.add(%*{"ID": name, "Status": "running"})
  $jobs

proc jobNode(tasks: openArray[(string, string)], group = "web"): JsonNode =
  ## One task group; each task is (name, image)
  var ts = newJArray()
  for (name, image) in tasks:
    ts.add(%*{"Name": name, "Config": {"image": image}})
  %*{"TaskGroups": [{"Name": group, "Tasks": ts}]}

proc jobJson*(tasks: openArray[(string, string)], group = "web"): string =
  $jobNode(tasks, group)

proc specJson*(tasks: openArray[(string, string)], group = "web"): string =
  $(%*{"Job": jobNode(tasks, group)})

proc allocsJson*(id: string, group = "web", status = "running"): string =
  $(%*[{"ID": id, "ClientStatus": status, "TaskGroup": group}])

proc writeTree*(root: Path, files: openArray[(string, string)]) =
  for (rel, content) in files:
    let path = root / Path(rel)
    createDir(path.parentDir)
    writeFile($path, content)
