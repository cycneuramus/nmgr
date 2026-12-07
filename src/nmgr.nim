import std/[logging, os, paths, strformat]
import ./nmgr/[action, cli, config, errors, jobs, nomad, target]
import pkg/argparse

proc main() =
  addHandler(newConsoleLogger(fmtStr = "$levelname: "))
  setLogFilter(lvlInfo)

  var argParser = buildParser()
  let args =
    try:
      argParser.parse()
    except ShortCircuit as e:
      handleShortCircuit(e)
      return

  if args.verbose:
    setLogFilter(lvlDebug)

  if not args.config_opt.isSome:
    ensureDefaultConfig()

  let
    config = parseConfig(args.config_opt.get($defaultConfigPath).Path.expandTilde())
    action =
      try:
        parseEnum[Action](args.action)
      except ValueError:
        fail fmt"Unknown action: '{args.action}'"
    nomad = NomadClient(
      dryRun: args.dry_run,
      detach: args.detach,
      purge: args.purge,
      runCmd: runProcess,
      captureCmd: captureProcess,
    )

  var jobs = definedJobs(config)
  if action notin offlineActions:
    if findExe("nomad").len == 0:
      fail "'nomad' executable not found"

    let running = nomad.runningJobNames()
    for job in jobs.mitems:
      job.isRunning = job.name in running

  let targeted =
    if action == acFind:
      search(jobs, args.targets, config)
    else:
      resolve(args.targets, jobs, config)
  if targeted.len == 0:
    fail "No jobs targeted"
  if action in singleJobActions and targeted.len > 1:
    fail fmt"The '{action}' action only supports a single job"

  action.perform(targeted, config, nomad)

when isMainModule:
  try:
    main()
  except CatchableError as e:
    fatal e.msg
    quit(1)
