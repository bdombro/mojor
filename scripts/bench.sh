#!/usr/bin/env bash
#
# Compare wall-clock time to run the same tiny Nim program three different ways, using
# hyperfine (https://github.com/sharkdp/hyperfine). Each benchmark is a full process:
# kernel loads the shebang or ELF, then mojor / `nim r` / the compiled binary runs until exit.
#
# Artifacts (checked in under scripts/bench-assets/):
#   - mojor-hello           — `#!/usr/bin/env mojor` script
#   - nim_r_hello.nim      — `#!/usr/bin/env -S nim r` script (classic Nim “run this file”)
#   - mojor-hello.bin       — same program compiled once with `nim c` (no script runner)
#
# What the numbers mean:
#   Hyperfine reports mean ± σ over multiple runs. `--warmup` runs happen first and are
#   excluded from those statistics, which mostly measures “warm” behavior (e.g. mojor’s
#   metadata cache hit after stat(path/size/mtime), `nim r` not recompiling when nothing changed).
#   For cold-start / first-compile behavior, run the commands manually or clear caches and use hyperfine
#   without warmup / with `--runs 1` as a separate experiment.
#
# Prerequisites:
#   - hyperfine on PATH (e.g. brew install hyperfine)
#   - nim on PATH (for the `nim r` shebang script)
#   - mojor on PATH, or a release build at dist/mojor (this script prepends dist/ to PATH when
#     that binary exists so you can `just build` then benchmark without installing mojor)
#
# Usage (from repo root or anywhere):
#   ./scripts/bench.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
mojor_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"

main() {
  if ! command -v hyperfine >/dev/null 2>&1; then
    echo "bench.sh: hyperfine not found. Install it first, e.g.: brew install hyperfine" >&2
    exit 1
  fi

  # Prefer the local repo build when present so benchmarks reflect current source changes.
  if [[ -x "${mojor_ROOT}/dist/mojor" ]]; then
    PATH="${mojor_ROOT}/dist:${PATH}"
  fi

  # Paths are relative to repo root so they match docs and local mental model.
  hyperfine \
    --warmup 3 --runs 50  --shell=none \
    -n "compiled" "./scripts/bench-assets/hello-mojo" \
    -n "mojor" "./scripts/bench-assets/hello-mojor"
}

main "$@"
