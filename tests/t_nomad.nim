import std/[json, paths, tables, unittest]
import nmgr/[errors, nomad]
import ./helpers

suite "operator api":
  test "queries through the nomad CLI":
    let f = newFake()
    f.responses["/v1/jobs"] =
      $(%*[{"ID": "web", "Status": "running"}, {"ID": "db", "Status": "dead"}])
    check f.client.runningJobNames == @["web"]
    check f.captures ==
      @[(@["nomad", "operator", "api", "-X", "GET", "/v1/jobs"], Path(""))]

suite "runJob":
  test "runs the spec from its own directory":
    let f = newFake()
    f.client.runJob(mkJob("web"))
    check f.commands == @[(@["nomad", "run", "/jobs/web/web.hcl"], Path("/jobs/web"))]

  test "detach applies to services but never infra":
    let f = newFake()
    let c = f.client(detach = true)
    c.runJob(mkJob("web"))
    c.runJob(mkJob("traefik", infra = true))
    check f.commands[0][0] == @["nomad", "run", "-detach", "/jobs/web/web.hcl"]
    check f.commands[1][0] == @["nomad", "run", "/jobs/traefik/traefik.hcl"]

  test "non-zero exit raises NmgrError":
    let f = newFake()
    f.exitCodes = @[1]
    expect NmgrError:
      f.client.runJob(mkJob("web"))

  test "dry run executes nothing":
    let f = newFake()
    f.client(dryRun = true).runJob(mkJob("web"))
    check f.commands.len == 0

suite "stopJob":
  test "purge adds the flag":
    let f = newFake()
    f.client(purge = true).stopJob("web")
    check f.commands == @[(@["nomad", "job", "stop", "-purge", "web"], Path(""))]

  test "no purge stops without flags":
    let f = newFake()
    f.client.stopJob("web")
    check f.commands == @[(@["nomad", "job", "stop", "web"], Path(""))]

  test "non-zero exit raises NmgrError":
    let f = newFake()
    f.exitCodes = @[1]
    expect NmgrError:
      f.client.stopJob("web")

  test "dry run executes nothing":
    let f = newFake()
    f.client(dryRun = true, purge = true).stopJob("web")
    check f.commands.len == 0

suite "queries":
  test "allocId picks the running allocation of the task's group":
    let f = newFake()
    f.responses["/v1/job/web/allocations"] =
      $(
        %*[
          {"ID": "old", "ClientStatus": "complete", "TaskGroup": "web"},
          {"ID": "other", "ClientStatus": "running", "TaskGroup": "sidecar"},
          {"ID": "cur", "ClientStatus": "running", "TaskGroup": "web"},
        ]
      )
    check f.client.allocId("web", "web") == "cur"

  test "allocId raises when nothing is running":
    let f = newFake()
    f.responses["/v1/job/web/allocations"] = "[]"
    expect NmgrError:
      discard f.client.allocId("web", "web")

  test "tasks include group and task names":
    let f = newFake()
    f.responses["/v1/job/web"] =
      $(%*{
        "TaskGroups": [
          {"Name": "web", "Tasks": [{"Name": "app"}, {"Name": "metrics"}]},
          {"Name": "sidecar", "Tasks": [{"Name": "proxy"}]},
        ]
      })
    check f.client.tasks("web") == @[
      Task(group: "web", name: "app"),
      Task(group: "web", name: "metrics"),
      Task(group: "sidecar", name: "proxy"),
    ]

  test "tasks raises when the job has none":
    let f = newFake() # default body "{}"
    expect NmgrError:
      discard f.client.tasks("web")

  test "runningJobNames queries /v1/jobs":
    let f = newFake()
    f.responses["/v1/jobs"] =
      $(%*[{"ID": "web", "Status": "running"}, {"ID": "db", "Status": "dead"}])
    check f.client.runningJobNames == @["web"]

  test "liveImages are sorted":
    let f = newFake()
    f.responses["/v1/job/web"] = jobJson({"b": "redis:7", "a": "nginx:1"})
    check f.client.liveImages("web") == @["nginx:1", "redis:7"]

  test "specImages renders the spec via the nomad CLI":
    let f = newFake()
    let j = mkJob("web")
    f.specOutput[$j.specPath] = specJson({"b": "redis:7", "a": "nginx:2"})
    check f.client.specImages(j) == @["nginx:2", "redis:7"]
    check f.captures ==
      @[(@["nomad", "job", "run", "-output", "/jobs/web/web.hcl"], Path("/jobs/web"))]

  test "allocExec targets the running alloc and returns the exit code":
    let f = newFake()
    f.responses["/v1/job/web/allocations"] = allocsJson("a1")
    f.exitCodes = @[42]
    check f.client.allocExec(Task(group: "web", name: "app"), "web", @["ls", "-la"]) ==
      42
    check f.commands[0][0] ==
      @["nomad", "alloc", "exec", "-task", "app", "a1", "ls", "-la"]

suite "real processes":
  test "runProcess returns the exit code":
    check runProcess(@["sh", "-c", "exit 3"]) == 3

  test "captureProcess returns stdout":
    check captureProcess(@["sh", "-c", "echo hi"]) == "hi\n"

  test "captureProcess closes stdin":
    check captureProcess(@["sh", "-c", "timeout 2 cat"]) == ""

  test "captureProcess raises NmgrError on failure":
    expect NmgrError:
      discard captureProcess(@["sh", "-c", "echo oops >&2; exit 2"])
