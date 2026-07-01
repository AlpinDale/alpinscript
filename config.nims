# Build tasks for alpinscript.
#
#   nimble build        -> host binary (./alpinscript), for local development
#   nim buildPortable   -> dist/alpinscript, a single Actually Portable Executable
#
# buildPortable drives Nim's C backend with Cosmopolitan's `cosmocc`, producing one fat APE
# that runs on Linux/macOS/Windows/*BSD across both x86_64 and arm64. Requires the cosmocc
# toolchain; its path defaults to ~/.cosmocc/bin/cosmocc and can be overridden via $COSMOCC.

import std/os

task build, "Build the host binary (release)":
  exec "nim c -d:release --outdir:. src/alpinscript.nim"

task buildPortable, "Build one portable APE (x86_64 + arm64, all OSes) via cosmocc":
  let cosmocc = getEnv("COSMOCC", getHomeDir() / ".cosmocc" / "bin" / "cosmocc")
  mkDir "dist"
  exec "nim c --os:linux --cpu:amd64 -d:release" &
    " --cc:gcc" &
    " --gcc.exe:" & cosmocc &
    " --gcc.linkerexe:" & cosmocc &
    " --out:dist/alpinscript" &
    " src/alpinscript.nim"
