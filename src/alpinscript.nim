## alpinscript — a self-contained runner for personal provisioning scripts.
##
## Scripts are embedded in this binary at compile time (see alpinscript/registry), so the
## whole toolkit travels as one file you can scp to a fresh VM.

import std/[os, strutils, options]
import alpinscript/[registry, runner]

const Version = "0.1.0"

proc printList() =
  let items = registry.scripts()
  if items.len == 0:
    echo "No scripts are bundled."
    return
  echo "Available scripts:"
  echo ""
  var width = 0
  for s in items:
    width = max(width, s.name.len)
  for s in items:
    echo "  " & s.name.alignLeft(width + 2) & s.description
  echo ""
  echo "Run a script:  alpinscript <name> [args...]   (e.g. alpinscript <name> --help)"

proc printHelp() =
  echo """alpinscript — a self-contained runner for personal provisioning scripts

Usage:
  alpinscript                  list available scripts
  alpinscript list             list available scripts
  alpinscript <name> [args]    run a script, forwarding args to it
  alpinscript show <name>      print a script's source
  alpinscript help             show this help
  alpinscript version          show the version
"""
  printList()

proc fail(msg: string) =
  stderr.writeLine "alpinscript: " & msg
  quit(1)

proc main() =
  let params = commandLineParams()
  if params.len == 0:
    printList()
    return

  let cmd = params[0]
  case cmd
  of "list":
    printList()
  of "help", "-h", "--help":
    printHelp()
  of "version", "-v", "--version":
    echo "alpinscript " & Version
  of "show":
    if params.len < 2:
      fail("show: missing script name (usage: alpinscript show <name>)")
    let s = registry.lookup(params[1])
    if s.isNone:
      fail("unknown script '" & params[1] & "' (try: alpinscript list)")
    stdout.write s.get.body
  else:
    let s = registry.lookup(cmd)
    if s.isNone:
      fail("unknown command or script '" & cmd & "' (try: alpinscript list)")
    runner.run(s.get, params[1 .. ^1])  # replaces this process on success

main()
