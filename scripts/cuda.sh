#!/usr/bin/env bash
#: desc: Install the NVIDIA CUDA toolkit on a fresh Ubuntu VM
#: usage: alpinscript cuda [--version X.Y|latest]
set -euo pipefail
# shellcheck source=scripts/_prelude.sh
source "${ALPINSCRIPT_PRELUDE:?ALPINSCRIPT_PRELUDE is not set; run via the alpinscript binary}"

version="13.0"

usage() {
  cat <<'EOF'
Install the NVIDIA CUDA toolkit via NVIDIA's apt network repository.

Usage: alpinscript cuda [--version X.Y|latest]

Options:
  --version VER   CUDA minor version (X.Y, e.g. 12.8, 13.0, 13.5) or 'latest'
                  available in NVIDIA's apt repository (default: 13.0)
  -h, --help      Show this help

Detects the Ubuntu release (22.04 / 24.04) and CPU architecture
(x86_64 / arm64-sbsa) automatically.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version) version="${2:?--version requires an argument}"; shift 2 ;;
    --version=*) version="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try: alpinscript cuda --help)" ;;
  esac
done

if [ "$version" = "latest" ]; then
  pkg="cuda-toolkit"
  cuda_home="/usr/local/cuda"
elif [[ "$version" =~ ^[0-9]+\.[0-9]+$ ]]; then
  pkg="cuda-toolkit-${version/./-}"    # 13.0 -> 13-0
  cuda_home="/usr/local/cuda-${version}"
else
  die "invalid CUDA version '$version' (expected MAJOR.MINOR, e.g. 13.0, or 'latest')"
fi

# Map the running system to NVIDIA's repository path components.
distro_id="$(os_release_field ID || true)"
distro_ver="$(os_release_field VERSION_ID || true)"
[ "$distro_id" = "ubuntu" ] || die "unsupported distro '${distro_id:-unknown}' (only Ubuntu is supported)"
case "$distro_ver" in
  24.04) repo_distro="ubuntu2404" ;;
  22.04) repo_distro="ubuntu2204" ;;
  *) die "unsupported Ubuntu version '${distro_ver:-unknown}' (supported: 22.04, 24.04)" ;;
esac

case "$(cpu_arch)" in
  x86_64) repo_arch="x86_64" ;;
  aarch64|arm64) repo_arch="sbsa" ;;
  *) die "unsupported architecture '$(cpu_arch)' (supported: x86_64, arm64)" ;;
esac

repo_base="https://developer.download.nvidia.com/compute/cuda/repos/${repo_distro}/${repo_arch}"

log "Installing CUDA ${version} for ${repo_distro}/${repo_arch}"

# Base tooling (matches the original bootstrap; aria2/sudo kept for general use).
apt_update
apt_install tmux vim htop aria2 sudo curl wget rsync

# Register NVIDIA's CUDA network repository via its keyring package.
keyring_deb="cuda-keyring_1.1-1_all.deb"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
run wget -O "$workdir/$keyring_deb" "${repo_base}/${keyring_deb}"
as_root dpkg -i "$workdir/$keyring_deb"

# Install the toolkit from the freshly added repository.
apt_update
if ! apt-cache show "$pkg" >/dev/null 2>&1; then
  available="$(apt-cache pkgnames cuda-toolkit- 2>/dev/null \
    | grep -E '^cuda-toolkit-[0-9]+-[0-9]+$' \
    | sed 's/^cuda-toolkit-//; s/-/./' \
    | sort -Vu \
    | paste -sd' ' - || true)"
  die "CUDA ${version} (package '${pkg}') is not available in ${repo_distro}/${repo_arch}${available:+ (available: ${available})}"
fi
apt_install "$pkg"

# Persist CUDA_HOME and PATH for future shells (shell-aware, idempotent).
persist_env CUDA_HOME "$cuda_home"
persist_path "$cuda_home/bin"

log "CUDA ${version} installed at ${cuda_home}."
log "Open a new shell (or source your profile) to pick up CUDA_HOME and PATH."
