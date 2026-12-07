import std/[json, unittest]
import nmgr/[errors, nomad]

suite "parseNomadJson":
  test "parses valid JSON":
    check parseNomadJson("""{"ID": "x"}""")["ID"].getStr == "x"

  test "wraps parse failures in NmgrError":
    for body in ["", "not json", """{"unterminated": """]:
      expect NmgrError:
        discard parseNomadJson(body)

suite "job inspection":
  let job =
    %*{
      "TaskGroups": [
        {
          "Tasks": [
            {"Name": "app", "Config": {"image": "nginx:1.25"}},
            {"Name": "sidecar", "Config": {"image": "nginx:1.25"}},
          ]
        },
        {
          "Tasks": [
            {
              "Name": "db",
              "Config": {"image": "postgres:16", "extra": [{"image": "busybox"}]},
            },
            {"Name": "raw"},
            {"Name": "", "Config": {"command": "/bin/true"}},
          ]
        },
      ]
    }

  test "images: collects direct image keys, deduplicated and sorted":
    check job.images == @["nginx:1.25", "postgres:16"]

  test "images tolerates jobs without task groups":
    check newJObject().images.len == 0
