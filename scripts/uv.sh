#!/usr/bin/env bash
#: desc: Install uv, the Astral Python package manager
#: usage: alpinscript uv [--version <x.y.z>]
set -euo pipefail
# shellcheck source=scripts/_prelude.sh
source "${ALPINSCRIPT_PRELUDE:?ALPINSCRIPT_PRELUDE is not set; run via the alpinscript binary}"

version=""   # empty means latest

usage() {
  cat <<'EOF'
Install uv using Astral's official standalone installer.

Usage: alpinscript uv [--version X.Y.Z]

Options:
  --version X.Y.Z   Install a specific uv version (default: latest)
  -h, --help        Show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version) version="${2:?--version requires an argument}"; shift 2 ;;
    --version=*) version="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try: alpinscript uv --help)" ;;
  esac
done

if [ -n "$version" ]; then
  install_url="https://astral.sh/uv/${version}/install.sh"
else
  install_url="https://astral.sh/uv/install.sh"
fi

log "Installing uv${version:+ $version}"

# The installer is a POSIX sh script regardless of the user's interactive shell.
if command -v curl >/dev/null 2>&1; then
  run sh -c "curl -LsSf '$install_url' | sh"
elif command -v wget >/dev/null 2>&1; then
  run sh -c "wget -qO- '$install_url' | sh"
else
  die "need curl or wget to install uv"
fi

# The installer drops a per-shell activation script. Point the user at the right one:
# fish uses env.fish; every POSIX shell uses env.
case "$(current_shell)" in
  fish) env_file="$HOME/.local/bin/env.fish" ;;
  *)    env_file="$HOME/.local/bin/env" ;;
esac

uv_bin="$HOME/.local/bin/uv"
if [ -x "$uv_bin" ]; then
  log "Installed $("$uv_bin" --version)"
fi

if [ -f "$env_file" ]; then
  log "To use uv in this shell now:  source \"$env_file\"   (new shells pick it up automatically)"
else
  warn "uv activation script not found at $env_file; ensure ~/.local/bin is on your PATH."
fi
