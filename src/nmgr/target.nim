import std/[dirs, files, logging, paths, strformat, strutils, tables]
import ./[config, errors, jobs]

# An enum here might be tempting to avoid writing the builtins again
# in matches(), but would actually be worse since all other potential
# targets are strings and thus would need separate handling anyway.
const builtinTargets* = ["infra", "services", "all"]

using
  jobs: seq[NomadJob]
  config: Config

proc grep*(job: NomadJob, filter: Filter, config): bool =
  ## Checks if the job's spec, or optionally its config files, contains
  ## a line matching the filter pattern
  if filter.excludeInfra and job.isInfra:
    return false

  var paths = @[job.specPath]
  if filter.extendedSearch:
    for (kind, path) in walkDir(job.specPath.parentDir):
      if kind != pcFile:
        continue
      let fileName = $path.extractFilename
      for pattern in config.jobConfigPatterns:
        if fileName.contains(pattern):
          paths.add(path)

  for path in paths:
    if not fileExists(path):
      continue
    for line in lines($path):
      if line.contains(filter.pattern):
        debug fmt"{job.name}: File '{path.extractFilename}' matches pattern '{filter.pattern}'"
        return true

proc matches*(job: NomadJob, target: string, config): bool =
  case target
  of "all":
    true
  of "infra":
    job.isInfra
  of "services":
    not job.isInfra
  elif target in config.filters:
    job.grep(config.filters[target], config)
  else:
    job.name == target

proc resolve*(targets: seq[string], jobs, config): seq[NomadJob] =
  for target in targets:
    if target in config.filters:
      debug fmt"Using config filter: {target}"

  var matched = newSeq[bool](targets.len)
  for job in jobs:
    var jobMatched = false
    for idx, target in targets:
      if job.matches(target, config):
        matched[idx] = true
        jobMatched = true
    if jobMatched:
      result.add(job)

  for idx, target in targets:
    if not matched[idx]:
      fail fmt"'{target}' not found"

proc search*(
    jobs: seq[NomadJob], patterns: seq[string], config: Config
): seq[NomadJob] =
  for job in jobs:
    for pattern in patterns:
      if job.grep(Filter(pattern: pattern), config):
        result.add(job)
        break
