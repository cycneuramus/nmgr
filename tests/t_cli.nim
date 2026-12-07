import std/[options, unittest]
import nmgr/cli
import pkg/argparse

var parser = buildParser()

suite "argument parsing":
  test "flags, action and targets":
    let opts = parser.parse(@["-n", "--purge", "down", "web", "db"])
    check opts.dry_run
    check opts.purge
    check not opts.detach
    check opts.action == "down"
    check opts.targets == @["web", "db"]
    check opts.config_opt.isNone

  test "config option":
    let opts = parser.parse(@["-c", "/tmp/cfg", "list"])
    check opts.config_opt.get == "/tmp/cfg"
    check opts.targets.len == 0
