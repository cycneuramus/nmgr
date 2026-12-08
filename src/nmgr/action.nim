import std/[algorithm, logging, os, paths, strformat, strutils]
import ./[config, errors, jobs, nomad]

type Action* = enum
  acUp = "up"
  acDown = "down"
  acFind = "find"
  acList = "list"
  acImage = "image"
  acLogs = "logs"
  acExec = "exec"
  acShell = "shell"
  acReconcile = "reconcile"
  acEdit = "edit"

const singleJobActions* = {acLogs, acExec, acShell, acEdit}

using
  jobs: seq[NomadJob]
  config: Config
  nomad: NomadClient

proc running(nomad; jobs): seq[NomadJob] =
  let names = nomad.runningJobNames()
  for job in jobs:
    if job.name in names:
      result.add(job)
    else:
      debug fmt"{job.name}: not running; skipping"

proc selectTask(nomad; job: NomadJob): string =
  let tasks = nomad.tasks(job.name)
  if tasks.len == 1:
    return tasks[0]

  echo fmt"Tasks for job {job.name}:"
  for idx, task in tasks:
    echo fmt"{idx + 1}. {task}"

  while true:
    stdout.write "\nSelect a task (number): "
    let inputLine = readLine(stdin)
    try:
      let choice = parseInt(inputLine)
      if choice in 1 .. tasks.len:
        return tasks[choice - 1]
      echo "Invalid choice. Please enter a valid number."
    except CatchableError:
      echo "Please enter a valid number."

proc up(jobs, config, nomad) =
  # Jobs arrive ordered: infra first in config order, then services by name
  for job in jobs:
    nomad.runJob(job)

proc down(jobs, config, nomad) =
  # Reverse of `up`: services by name, then infra in reverse config order
  for job in running(nomad, jobs).reversed:
    nomad.stopJob(job.name)

proc image(jobs, nomad) =
  for job in running(nomad, jobs):
    let
      live = nomad.liveImages(job.name).join("\n")
      spec = nomad.specImages(job).join("\n")

    if live.len == 0 and spec.len == 0:
      info fmt"{job.name}: no container images"
      continue

    var separator = ""
    if jobs.len > 1:
      echo &"Job: {job.name}\n"
      separator = "\n"

    echo &"Live images:\n{live}\n\nSpec images:\n{spec}{separator}"

proc logs(job: NomadJob, nomad) =
  let task = nomad.selectTask(job)
  nomad.tailLogs(taskName = task, jobName = job.name)

proc exec(job: NomadJob, nomad) =
  let task = nomad.selectTask(job)
  stdout.write fmt"Command to execute in {task}: "
  let subCmd = readLine(stdin)
  if nomad.allocExec(
    taskName = task, jobName = job.name, subCmd = subCmd.parseCmdLine()
  ) != 0:
    fail fmt"{job.name}: exec failed"

proc shell(job: NomadJob, nomad) =
  let task = nomad.selectTask(job)
  for shell in @["bash", "sh"]:
    # 126/127 = shell not found; return otherwise, i.e. on user exit from shell
    if nomad.allocExec(task, job.name, @[shell]) notin {126, 127}:
      return
  fail fmt"{job.name}: no shell found in container"

proc reconcile(jobs, nomad) =
  for job in running(nomad, jobs):
    if job.isInfra:
      debug fmt"{job.name}: skipping infra job"
      continue
    if nomad.liveImages(job.name) == nomad.specImages(job):
      debug fmt"{job.name}: no changes; skipping"
      continue

    info fmt"{job.name}: image changed; restarting"
    nomad.runJob(job)

proc edit(nomad: NomadClient, job: NomadJob) =
  let
    spec = job.specPath
    editor = getEnv("EDITOR")

  if editor.len == 0:
    fail "$EDITOR environment variable not set"

  let cmd = parseCmdLine(editor) & $spec
  if nomad.run(cmd) != 0:
    fail fmt"{job.name}: edit failed"

proc perform*(action: Action, jobs, config, nomad) =
  case action
  of acUp:
    up(jobs, config, nomad)
  of acDown:
    down(jobs, config, nomad)
  of acFind, acList:
    for job in jobs:
      echo job.name
  of acImage:
    image(jobs, nomad)
  of acReconcile:
    reconcile(jobs, nomad)
  of acLogs:
    logs(jobs[0], nomad)
  of acExec:
    exec(jobs[0], nomad)
  of acShell:
    shell(jobs[0], nomad)
  of acEdit:
    edit(nomad, jobs[0])
