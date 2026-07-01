# shellcheck shell=bash
# alpinscript shared prelude.
#
# Sourced by every bundled shell script via "$ALPINSCRIPT_PRELUDE". It is never executed
# on its own: it only defines helper functions and resolves how to escalate privileges.
# Helpers cover the cross-cutting concerns the scripts share — logging, running as root,
# shell/OS detection, and persisting environment changes across shells.

# --- output ----------------------------------------------------------------

if [ -t 2 ]; then
  _c_blue=$'\033[1;34m'; _c_yellow=$'\033[1;33m'; _c_red=$'\033[1;31m'; _c_reset=$'\033[0m'
else
  _c_blue=''; _c_yellow=''; _c_red=''; _c_reset=''
fi

log()  { printf '%s[alpinscript]%s %s\n' "$_c_blue" "$_c_reset" "$*" >&2; }
warn() { printf '%s[warn]%s %s\n' "$_c_yellow" "$_c_reset" "$*" >&2; }
die()  { printf '%s[error]%s %s\n' "$_c_red" "$_c_reset" "$*" >&2; exit 1; }

# Echo a command, then run it — keeps provisioning output auditable.
run() {
  printf '%s+%s %s\n' "$_c_blue" "$_c_reset" "$*" >&2
  "$@"
}

# --- privilege escalation --------------------------------------------------
#
# Resolve once how to run privileged commands. Already root -> no prefix (this also
# covers bare root VMs that lack the sudo package, since we never call sudo). Non-root
# with sudo -> use sudo. Non-root without sudo -> we cannot escalate, so fail clearly.

if [ "$(id -u)" -eq 0 ]; then
  SUDO=''
elif command -v sudo >/dev/null 2>&1; then
  SUDO='sudo'
else
  die 'this script needs root privileges: run it as root, or install sudo first'
fi

# Run a command as root (transparent no-op prefix when already root).
as_root() {
  if [ -n "$SUDO" ]; then
    run "$SUDO" "$@"
  else
    run "$@"
  fi
}

# --- apt helpers -----------------------------------------------------------

apt_update() { as_root apt-get update; }

apt_install() { as_root apt-get install -y "$@"; }

# --- shell / OS detection --------------------------------------------------

# Basename of the user's login shell (fish, bash, zsh, ...).
current_shell() {
  local sh="${SHELL:-}"
  if [ -z "$sh" ] && command -v getent >/dev/null 2>&1; then
    sh="$(getent passwd "$(id -un)" | cut -d: -f7)"
  fi
  basename "${sh:-sh}"
}

# Read a field from /etc/os-release, e.g. `os_release_field ID` -> "ubuntu".
os_release_field() {
  local key="$1"
  [ -r /etc/os-release ] || return 1
  # shellcheck disable=SC1091
  ( . /etc/os-release >/dev/null 2>&1; printf '%s' "${!key:-}" )
}

cpu_arch() { uname -m; }

# --- environment persistence (shell-aware) ---------------------------------

# Append a line to a file only if it is not already present.
_append_unique() {
  local file="$1" line="$2"
  touch "$file"
  grep -qxF -- "$line" "$file" 2>/dev/null || printf '%s\n' "$line" >>"$file"
}

# Persist an environment variable for future shells.
# Usage: persist_env NAME VALUE
persist_env() {
  local name="$1" value="$2"
  case "$(current_shell)" in
    fish)
      mkdir -p "$HOME/.config/fish"
      _append_unique "$HOME/.config/fish/config.fish" "set -gx $name $value"
      ;;
    *)
      _append_unique "$HOME/.bashrc" "export $name=$value"
      ;;
  esac
}

# Prepend a directory to PATH for future shells.
# Usage: persist_path DIR
persist_path() {
  local dir="$1"
  case "$(current_shell)" in
    fish)
      mkdir -p "$HOME/.config/fish"
      _append_unique "$HOME/.config/fish/config.fish" "fish_add_path $dir"
      ;;
    *)
      _append_unique "$HOME/.bashrc" "export PATH=\"$dir:\$PATH\""
      ;;
  esac
}
