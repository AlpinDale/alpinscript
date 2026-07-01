# alpinscript

A bunch of scripts for mostly personal use. Includes things like instantly installing
the CUDA toolkit, uv, nodejs, etc.

```console
$ scp dist/alpinscript vm:/usr/local/bin/alpinscript
$ ssh vm
$ alpinscript cuda --version 13.0
```

## Usage

```
alpinscript                  list available scripts
alpinscript <name> [args]    run a script, forwarding args to it
alpinscript show <name>      print a script's source (inspect before running)
alpinscript help             show help
alpinscript version          show the version
```

## Building

Requires [Nim](https://nim-lang.org) (the compiler and `nimble`).

```console
# Host binary for local development -> ./alpinscript
$ nimble build

# One portable APE (x86_64 + arm64, all OSes) -> dist/alpinscript
$ nim buildPortable
```

`buildPortable` drives Nim's C backend with [Cosmopolitan](https://github.com/jart/cosmopolitan)'s
`cosmocc`, which compiles for both architectures and fuses them into a single Actually Portable
Executable. Install the [cosmocc toolchain](https://cosmo.zip/pub/cosmocc/) and either place it at
`~/.cosmocc/` or point `$COSMOCC` at the `cosmocc` binary. It is not needed for host builds.

Cosmopolitan emits two debug sidecars next to the APE (`alpinscript.com.dbg`,
`alpinscript.aarch64.elf`); only `dist/alpinscript` is shipped.

## Adding a script

1. Drop a new file into `scripts/`, e.g. `scripts/rust.sh`.
2. Give it a shebang and a metadata header:
   ```bash
   #!/usr/bin/env bash
   #: desc: Install the Rust toolchain via rustup
   #: usage: alpinscript rust [--channel stable]
   set -euo pipefail
   # shellcheck source=scripts/_prelude.sh
   source "${ALPINSCRIPT_PRELUDE:?}"
   ```
3. Rebuild. It now appears in `alpinscript list` and runs as `alpinscript rust`.

Scripts do not have to be bash. Any interpreter named in the shebang works (e.g. a Python
script with `#!/usr/bin/env python3`). Files prefixed with `_` are treated as helpers and are
not listed as commands.
