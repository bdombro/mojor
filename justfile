_:
    just --list

# Hyperfine: nimr vs `nim r` shebang vs compiled binary (see README **Benchmark**).
bench:
    ./scripts/bench.sh

# Builds the nimr binary (no zips, no cross-compilation) → nimr/dist/nimr.
build:
    ./scripts/build.sh

# Cross-compiled release zips → nimr/dist/ (version in filenames; default "dev").
build-cross version="dev":
    ./scripts/build-cross.sh "{{version}}"

# Installs Nimble dev dependencies (`nimble install --depsOnly` + `nimble setup`).
deps:
    nimble install -y --depsOnly
    nimble setup


# Installs the nimr binary to ~/.local/bin; install.sh refreshes ~/.zsh/completions/_nimr and clears cache using dist/nimr.
install:
    ./scripts/install.sh

# Runs ``build-cross`` then ``release.sh`` with the same resolved tag. For ``patch`` / ``minor`` /
# ``major``, the version is resolved once (GitHub latest + bump) and used for zip names and upload.
release VERSION:
    #!/usr/bin/env bash
    set -euo pipefail
    cd "{{justfile_directory()}}"
    if [[ "{{VERSION}}" =~ ^(patch|minor|major)$ ]]; then
      VER="$(./scripts/release.sh --print-version "{{VERSION}}")"
      ./scripts/build-cross.sh "$VER"
      ./scripts/release.sh "$VER"
    else
      ./scripts/build-cross.sh "{{VERSION}}"
      ./scripts/release.sh "{{VERSION}}"
    fi

test:
    #!/usr/bin/env bash
    set -euo pipefail
    cd "{{justfile_directory()}}"
    MOJOR=./dist/mojor

    # Count compiled binaries (files named s_*_t_*) under the mojor cache.
    cache_bin_count() { find ~/.cache/mojor -maxdepth 2 -name 's_*_t_*' -type f 2>/dev/null | wc -l | tr -d ' '; }

    # --- clear cache so every example starts cold ---
    "$MOJOR" cache-clear

    # --- hello: cold build then warm-cache hit ---
    echo "==> hello cold"
    "$MOJOR" run ./examples/hello

    echo "==> hello warm (should be instant, no new binary)"
    n_before=$(cache_bin_count)
    "$MOJOR" run ./examples/hello
    n_after=$(cache_bin_count)
    [[ "$n_before" == "$n_after" ]] || { echo "FAIL: warm hello created a new binary ($n_before -> $n_after)" >&2; exit 1; }
    echo "  binary count unchanged ($n_before): OK"

    # --- tensor: cold then warm ---
    echo "==> tensor cold"
    "$MOJOR" run ./examples/tensor

    echo "==> tensor warm"
    n_before=$(cache_bin_count)
    "$MOJOR" run ./examples/tensor
    n_after=$(cache_bin_count)
    [[ "$n_before" == "$n_after" ]] || { echo "FAIL: warm tensor created a new binary ($n_before -> $n_after)" >&2; exit 1; }
    echo "  binary count unchanged ($n_before): OK"

    # --- numpy: cold then warm (Python interop + pypi dep) ---
    echo "==> numpy cold"
    "$MOJOR" run ./examples/numpy

    echo "==> numpy warm"
    n_before=$(cache_bin_count)
    "$MOJOR" run ./examples/numpy
    n_after=$(cache_bin_count)
    [[ "$n_before" == "$n_after" ]] || { echo "FAIL: warm numpy created a new binary ($n_before -> $n_after)" >&2; exit 1; }
    echo "  binary count unchanged ($n_before): OK"

    # --- invalidation: change hello source, expect a new binary entry ---
    echo "==> invalidation: append a newline to hello source, expect rebuild"
    paths_before=$(find ~/.cache/mojor -maxdepth 2 -name 's_*_t_*' -type f 2>/dev/null | sort)
    # Append an empty line so the file size changes → different cache key without a sleep.
    orig_hello=$(cat ./examples/hello)
    printf '\n' >> ./examples/hello
    "$MOJOR" run ./examples/hello
    # Restore original content.
    printf '%s' "$orig_hello" > ./examples/hello
    paths_after=$(find ~/.cache/mojor -maxdepth 2 -name 's_*_t_*' -type f 2>/dev/null | sort)
    [[ "$paths_before" != "$paths_after" ]] || { echo "FAIL: cache was not invalidated after source change" >&2; exit 1; }
    echo "  cached binary set changed after source edit: OK"

    echo ""
    echo "All tests passed."

