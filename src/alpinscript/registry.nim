## Compile-time registry of bundled scripts.
##
## Every `*.sh` file in the project's `scripts/` directory (except those prefixed with
## `_`, which are helpers) is read at compile time and baked into the binary, together
## with the metadata parsed from its header. Adding a new script is just dropping a file
## into `scripts/` and rebuilding — no manual registration.

import std/[os, strutils, options]

type
  Script* = object
    name*: string         ## command name (filename without extension)
    description*: string  ## from the `#: desc:` header line
    usage*: string        ## from the `#: usage:` header line
    body*: string         ## full script contents

const scriptsDir = currentSourcePath().parentDir.parentDir.parentDir / "scripts"

proc parseMeta(body: string): tuple[desc, usage: string] {.compileTime.} =
  ## Pull `#: desc:` / `#: usage:` annotations out of a script's header.
  for raw in body.splitLines():
    let line = raw.strip()
    if line.startsWith("#: desc:"):
      result.desc = line["#: desc:".len .. ^1].strip()
    elif line.startsWith("#: usage:"):
      result.usage = line["#: usage:".len .. ^1].strip()

proc listScriptFiles(): seq[string] {.compileTime.} =
  ## Runnable script filenames in scriptsDir, sorted, excluding `_`-prefixed helpers.
  let raw = staticExec("ls -1 " & quoteShell(scriptsDir))
  for name in raw.splitLines():
    let n = name.strip()
    if n.len > 0 and n.endsWith(".sh") and not n.startsWith("_"):
      result.add n

proc loadScripts(): seq[Script] {.compileTime.} =
  for fname in listScriptFiles():
    let body = staticRead(scriptsDir / fname)
    let meta = parseMeta(body)
    result.add Script(
      name: fname[0 ..< fname.len - ".sh".len],
      description: meta.desc,
      usage: meta.usage,
      body: body)

const
  EmbeddedScripts: seq[Script] = loadScripts()
  EmbeddedPrelude: string = staticRead(scriptsDir / "_prelude.sh")

proc scripts*(): seq[Script] = EmbeddedScripts
  ## All bundled runnable scripts.

proc prelude*(): string = EmbeddedPrelude
  ## The shared `_prelude.sh` helper sourced by every shell script.

proc lookup*(name: string): Option[Script] =
  ## Find a bundled script by command name.
  for s in EmbeddedScripts:
    if s.name == name:
      return some(s)
  none(Script)
