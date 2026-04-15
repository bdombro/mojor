#!/usr/bin/env bash

# Build mojor, install the binary to ~/.local/bin, write zsh completion to
# ~/.zsh/completions/_mojor (stdout from `mojor completion zsh`), and clear the run cache.
# Run from anywhere; paths are resolved from this script.
#
# Usage:
#   ./scripts/install.sh
#
# Dependencies:
#   - same as ./scripts/build.sh (nim, nimble, mojor.nimble deps)
#
# Shell: this script does not modify ~/.zshrc. Add ~/.zsh/completions to fpath before compinit
# (see README).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
mojor_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"

main() {
  local dist_bin="${mojor_ROOT}/dist/mojor"
  local local_bin="${HOME}/.local/bin"

  cd "${mojor_ROOT}"
  ./scripts/build.sh

  if [[ ! -f "${dist_bin}" ]]; then
    echo "install.sh: expected binary missing after build: ${dist_bin}" >&2
    exit 1
  fi

  if [[ ! -d "${local_bin}" ]]; then
    echo "install.sh: warning: ${local_bin} did not exist; creating it" >&2
    mkdir -p "${local_bin}"
  fi

  cp -f "${dist_bin}" "${local_bin}/mojor"
  chmod +x "${local_bin}/mojor"
  echo "install.sh: installed ${local_bin}/mojor"

  mkdir -p "${HOME}/.zsh/completions"
  # Use dist binary here: first exec of the freshly copied ~/.local/bin/mojor can stall on macOS
  # (Gatekeeper / notarization checks).
  set -x
  "${dist_bin}" completion zsh > "${HOME}/.zsh/completions/_mojor"
  "${dist_bin}" cache-clear
  rm -rf "${HOME}/.nimble/bin/mojor" 2>/dev/null || true
  set +x
}

main "$@"
