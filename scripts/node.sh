#!/usr/bin/env bash
#: desc: Install Node.js via nvm
#: usage: alpinscript node [--version 24]
set -euo pipefail
# shellcheck source=scripts/_prelude.sh
source "${ALPINSCRIPT_PRELUDE:?ALPINSCRIPT_PRELUDE is not set; run via the alpinscript binary}"

readonly NVM_VERSION="v0.40.5"
node_version="24"

usage() {
  cat <<'EOF'
Install Node.js using nvm (Node Version Manager).

Usage: alpinscript node [--version MAJOR]

Options:
  --version MAJOR   Node.js major version to install (default: 24)
  -h, --help        Show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version) node_version="${2:?--version requires an argument}"; shift 2 ;;
    --version=*) node_version="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try: alpinscript node --help)" ;;
  esac
done

log "Installing nvm ${NVM_VERSION} and Node.js ${node_version}"

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
install_url="https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh"

# nvm's installer must run under bash; it appends its loader to the user's profile.
if command -v curl >/dev/null 2>&1; then
  run sh -c "curl -o- '$install_url' | bash"
elif command -v wget >/dev/null 2>&1; then
  run sh -c "wget -qO- '$install_url' | bash"
else
  die "need curl or wget to install nvm"
fi

# Load nvm into this shell so we can install Node right away.
# shellcheck disable=SC1091
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
command -v nvm >/dev/null 2>&1 || die "nvm failed to load from $NVM_DIR"

run nvm install "$node_version"
run nvm alias default "$node_version"
run nvm use "$node_version"

if [ "$(current_shell)" = "fish" ]; then
  warn "nvm has no native fish support; for fish consider a wrapper such as jorgebucaran/nvm.fish."
fi

log "Node.js $(node --version) installed via nvm."
