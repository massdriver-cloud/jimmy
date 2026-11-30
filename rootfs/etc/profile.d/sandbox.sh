# shellcheck shell=bash
if [ -z "${SANDBOX_PROFILE_LOADED:-}" ]; then
  SANDBOX_PROFILE_LOADED=1
  # shellcheck source=/dev/null
  [ -r /run/sandbox/env ] && . /run/sandbox/env
  export PATH="$HOME/.local/bin:$PATH"
  if [ -n "${BASH_VERSION:-}" ] && command -v mise >/dev/null; then
    eval "$(mise activate bash)"
  fi
fi
