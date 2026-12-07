import std/[envvars, sequtils, tables, unittest]
import nmgr/[action, config, errors]
import ./helpers

let cfg = Config(infraJobs: @["traefik"])

suite "up":
  test "starts jobs in the order they were discovered":
    let f = newFake()
    acUp.perform(
      @[mkJob("traefik", infra = true), mkJob("api"), mkJob("web")], cfg, f.client
    )
    check f.commands.mapIt(it[0][^1]) ==
      @["/jobs/traefik/traefik.hcl", "/jobs/api/api.hcl", "/jobs/web/web.hcl"]
    check f.captures.len == 0

suite "down":
  test "stops running services in reverse name order, infra last":
    let f = newFake()
    f.responses["/v1/jobs"] = runningJson(["traefik", "api", "zeta"])
    acDown.perform(
      @[mkJob("traefik", infra = true), mkJob("api"), mkJob("web"), mkJob("zeta")],
      cfg,
      f.client,
    )
    check f.commands.mapIt(it[0]) ==
      @[
        @["nomad", "job", "stop", "zeta"],
        @["nomad", "job", "stop", "api"],
        @["nomad", "job", "stop", "traefik"],
      ]

suite "image":
  test "checks only running jobs":
    let f = newFake()
    f.responses["/v1/jobs"] = runningJson(["web"])
    f.responses["/v1/job/web"] = jobJson({"t": "nginx:1"})
    f.specOutput["/jobs/web/web.hcl"] = specJson({"t": "nginx:2"})
    acImage.perform(@[mkJob("web"), mkJob("stopped")], cfg, f.client)
    check f.captures.mapIt(it[0][^1]) ==
      @["/v1/jobs", "/v1/job/web", "/jobs/web/web.hcl"]

suite "reconcile":
  test "restarts only running services whose images changed":
    let f = newFake()
    f.responses["/v1/jobs"] = runningJson(["same", "changed", "infra"])
    for (name, live, spec) in [
      ("same", "nginx:1", "nginx:1"),
      ("changed", "nginx:1", "nginx:2"),
      ("infra", "traefik:2", "traefik:3"),
      ("stopped", "x:1", "x:2"),
    ]:
      f.responses["/v1/job/" & name] = jobJson({"t": live})
      f.specOutput["/jobs/" & name & "/" & name & ".hcl"] = specJson({"t": spec})

    acReconcile.perform(
      @[mkJob("same"), mkJob("changed"), mkJob("infra", infra = true), mkJob("stopped")],
      cfg,
      f.client,
    )
    check f.commands.mapIt(it[0]) == @[@["nomad", "run", "/jobs/changed/changed.hcl"]]

suite "shell":
  proc shellFake(exitCodes: seq[int]): FakeNomad =
    result = newFake()
    result.responses["/v1/job/web"] = jobJson({"app": "nginx"}) # single task: no prompt
    result.responses["/v1/job/web/allocations"] = allocsJson("a1")
    result.exitCodes = exitCodes

  test "uses bash when available":
    let f = shellFake(@[0])
    acShell.perform(@[mkJob("web")], cfg, f.client)
    check f.commands.mapIt(it[0][^1]) == @["bash"]

  test "a non-zero user exit is not treated as a missing shell":
    let f = shellFake(@[1])
    acShell.perform(@[mkJob("web")], cfg, f.client)
    check f.commands.len == 1

  test "falls back to sh":
    let f = shellFake(@[127, 0])
    acShell.perform(@[mkJob("web")], cfg, f.client)
    check f.commands.mapIt(it[0][^1]) == @["bash", "sh"]
    check f.commands[1][0] == @["nomad", "alloc", "exec", "-task", "app", "a1", "sh"]

  test "raises when no shell exists":
    let f = shellFake(@[127, 126])
    expect NmgrError:
      acShell.perform(@[mkJob("web")], cfg, f.client)

suite "edit":
  test "requires $EDITOR":
    delEnv("EDITOR")
    expect NmgrError:
      acEdit.perform(@[mkJob("web")], cfg, newFake().client)
