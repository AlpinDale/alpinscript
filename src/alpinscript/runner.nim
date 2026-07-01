## Executes a bundled script.
##
## The script and the shared prelude are materialized into a working directory under the
## system temp dir, the prelude's path is exported as `ALPINSCRIPT_PRELUDE`, and this
## process is *replaced* (via execvp) by the interpreter named in the script's shebang,
## running the script with the user's arguments forwarded verbatim. Exec-replacing rather
## than spawning a child keeps stdio and signal handling perfectly transparent, makes the
## script's exit status our own, and avoids the fork/posix_spawn machinery (which is the
## brittle path under some libc implementations).

import std/[os, strutils, posix]
import ./registry

proc interpreterArgv(body: string): seq[string] =
  ## The interpreter (and any flags) from the script's `#!` line; bash by default.
  let lines = body.splitLines()
  if lines.len > 0 and lines[0].startsWith("#!"):
    result = lines[0][2 .. ^1].strip().splitWhitespace()
  if result.len == 0:
    result = @["/usr/bin/env", "bash"]

proc run*(script: Script, args: seq[string]) =
  ## Materialize the script next to the shared prelude and exec it. A reused per-user
  ## working directory keeps the temp footprint bounded (we cannot clean up after exec).
  ## Returns only if exec fails, in which case it raises.
  let dir = getTempDir() / "alpinscript"
  createDir(dir)

  let preludePath = dir / "_prelude.sh"
  writeFile(preludePath, registry.prelude())
  let scriptPath = dir / (script.name & ".sh")
  writeFile(scriptPath, script.body)

  putEnv("ALPINSCRIPT_PRELUDE", preludePath)

  let argv = interpreterArgv(script.body) & scriptPath & args
  let cargv = allocCStringArray(argv)
  discard execvp(argv[0].cstring, cargv)

  # Reached only if exec failed.
  let err = osLastError()
  deallocCStringArray(cargv)
  raiseOSError(err, "failed to exec interpreter '" & argv[0] & "'")
