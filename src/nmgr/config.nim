import
  std/
    [appdirs, dirs, files, parsecfg, paths, sequtils, strformat, strutils, tables, with]
import ./[errors, logging]

type
  Filter* = object
    name*: string
    pattern*: string
    extendedSearch*: bool
    excludeInfra*: bool

  Config* = object
    baseDir*: Path
    ignoreDirs*: seq[Path]
    infraJobs*: seq[string]
    jobConfigPatterns*: seq[string]
    filters*: Table[string, Filter]

const defaultConfig = staticRead("../../data/config")
let defaultConfigPath* = appdirs.getConfigDir() / Path("nmgr/config")

proc ensureDefaultConfig*() =
  if not fileExists(defaultConfigPath):
    createDir(defaultConfigPath.parentDir)
    writeFile($defaultConfigPath, defaultConfig)
    echo fmt"Generated default config at {defaultConfigPath}"

proc parseConfig*(configPath: Path): Config =
  debug fmt"Loading config from: {configPath}"
  let parser =
    try:
      loadConfig($configPath)
    except CatchableError as e:
      raise newException(ConfigError, fmt"Error parsing config: {e.msg}")

  with result:
    baseDir = parser.getSectionValue("general", "base_dir", "").Path.expandTilde
    ignoreDirs = parser
      .getSectionValue("general", "ignore_dirs", "").splitWhitespace
      .mapIt(it.Path)
    infraJobs = parser.getSectionValue("general", "infra_jobs", "").splitWhitespace
    jobConfigPatterns =
      parser.getSectionValue("general", "job_config_patterns", "").splitWhitespace

  for section in parser.sections:
    if section.startsWith("filter."):
      let
        name = section["filter.".len .. ^1]
        filter = parser[section]
        pattern = filter.getOrDefault("pattern", "")
      if pattern.strip.len == 0:
        raise newException(
          ConfigError, fmt"Filter '{name}' is missing a non-empty pattern"
        )
      result.filters[name] = Filter(
        name: name,
        pattern: pattern,
        extendedSearch: filter.getOrDefault("extended_search", "false").parseBool,
        excludeInfra: filter.getOrDefault("exclude_infra", "false").parseBool,
      )

  debug fmt"Config loaded: baseDir={result.baseDir}, filters={result.filters.keys().toSeq()}"
