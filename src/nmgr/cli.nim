import std/[appdirs, dirs, parsecfg, paths, streams, strformat, tables]
import ./[action, config, nomad, target]
import pkg/argparse

const version = staticRead("../../nmgr.nimble").newStringStream.loadConfig
  .getSectionValue("", "version")

template buildParser*(): untyped =
  newParser("nmgr"):
    help("Nomad job manager")

    flag("-n", "--dry-run", help = "Simulate execution")
    flag("-d", "--detach", help = "Run jobs without waiting for completion")
    flag("-p", "--purge", help = "Completely remove jobs when stopping")
    flag("-v", "--verbose", help = "Show detailed output")
    flag("--version", help = "Show program version and exit", shortcircuit = true)
    flag("--completion", help = "Install Bash completion script", shortcircuit = true)
    flag("--list-actions", help = "List all available actions", shortcircuit = true)
    flag("--list-targets", help = "List all available targets", shortcircuit = true)
    flag(
      "--list-running",
      help = "List running jobs from Nomad",
      hidden = true,
      shortcircuit = true,
    )

    option(
      "-c", "--config", help = "Path to config file (default: ~/.config/nmgr/config)"
    )

    arg("action", help = "Action to perform")
    arg("targets", help = "Targets to operate on", nargs = -1)

proc genCompletion*() =
  const completionScript = staticRead("../../data/completion.bash")
  let scriptPath = appdirs.getDataDir() / Path("bash-completion/completions/nmgr")

  createDir(scriptPath.parentDir)

  if fileExists($scriptPath) and
      readFile($scriptPath).strip() == completionScript.strip():
    echo fmt"Completion script is already up-to-date at {scriptPath}"
    return

  writeFile($scriptPath, completionScript)
  echo fmt"Bash completion script installed at {scriptPath}"

proc handleShortCircuit*(e: ref ShortCircuit) =
  case e.flag
  of "argparse_help":
    echo e.help
  of "version":
    echo version
  of "completion":
    genCompletion()
  of "list_actions":
    for a in Action:
      echo a
  of "list_targets":
    for t in builtinTargets:
      echo t
    for f in parseConfig(defaultConfigPath).filters.keys:
      echo f
  of "list_running":
    for job in NomadClient(runCmd: runProcess, captureCmd: captureProcess).runningJobNames():
      echo job
  else:
    raise e
