# mojor: single-file Nim runner

**NOTICE** This app has been merged into my multi-language app -- https://github.com/bdombro/shebangsy

**mojor** runs a Mojo source file like a script: shebang, `chmod +x`, run. It can **skip recompiling** when nothing important changed, **install Mojo/Python packages** for you, and **paper over** filenames that are not valid Mojo module names.

**Supported platforms:** macOS and Linux (POSIX). Windows is not supported.

### Startup cost

Expect on the order of **~6 ms** extra startup versus running a pre-built binary directly (see [Benchmark](#benchmark)). Most of that is process startup and the CLI stack, not the cache lookup itself.

### My similar tools

- [gor](https://github.com/bdombro/gor) — Go
- [nimr](https://github.com/bdombro/nimr) — Nim

---

## Quick start

1. Put **`mojor` on your `PATH`** (see [Install](#install)).
2. Start your script with `#!/usr/bin/env mojor`.
3. `chmod +x` and run it.

Examples in this repo: [mojor-stat](./examples/hello-mojor)

Minimal script `foo`:

```nim
#!/usr/bin/env mojor

def main():
    print("Hello, world!")
```

```sh
chmod +x foo
./foo   # prints bar
```

See [examples](./examples) for more.

---

## Benchmark

[`./scripts/bench.sh`](./scripts/bench.sh) uses [hyperfine](https://github.com/sharkdp/hyperfine) to compare two ways to run the same tiny program:

| Label | What it measures |
|--------|------------------|
| **compiled** | `mojo build` output bin run directly |
| **mojor** | Warm run: running a mojor powered hello-world example. |

Rough minimum times (machine-dependent; see your own hyperfine output):

| | Time |
|--|------|
| compiled | ~7 ms |
| mojor (warm) | ~13 ms |

---

## Dependencies: `# requires:`

In the **first 40 lines** of your script (after the shebang), list Nimble packages as a **comma-separated** list. You can use several lines; they are merged in order.

```nim
# requires: mojo,matrix,click
# requires: mojo@0.27"
```

**When it runs:** directives are handled on first run and are cached until the file changes.

**What mojor does:** for each package it ...add this

Example: [numpy](./examples/numpy)

---

## Run cache (`~/.cache/mojor`)

- **Layout:** under `$HOME/.cache/mojor`, one **folder per script path** (flattened path segments joined by `__`). Inside that folder, cached executables are named like `s_<bytes>_t_<unix_seconds>` (whole-second mtime from `stat`).
- **Cleanup:** after a successful compile, **older binaries in that same folder are removed**. There is **no** “delete if unused for N days” sweep. Wipe everything with **`mojor cache-clear`**.
- **Run:** on a warm hit or after compile, mojor **`execv`s** into the cached binary—no parent `mojor` left waiting on a child.
- **Concurrent misses:** if two processes compile the same cache entry at once, they **serialize** with **`flock`** on a **`.lock`** file next to that binary; the second waits for the first compile, then runs the same output.

---

## Command line

In addition to shebang, you can use cli.

```text
mojor -h
mojor script.nim [args...]
mojor run -h
mojor run script.nim [args...]
mojor cache-clear
mojor completion zsh > ~/.zsh/completions/_mojor
```

---

## Install

**Releases:** prebuilt binaries are on the [releases](https://github.com/bdombro/mojor/releases) page. You can copy them to your path (e.g. `~/.local/bin`).

```sh
curl -sSL https://api.github.com/repos/bdombro/mojor/releases/latest | grep -Eo 'https://[^"]*aarch64-apple-darwin[^"]*\.zip' | head -1 | xargs curl -sSL -o mojor.zip
unzip -o mojor.zip && chmod +x mojor
mv mojor ~/.local/bin/
rm mojor.zip
```

**From a clone** (builds, copies to `~/.local/bin/mojor`, writes zsh completion, clears cache):

```sh
just install
# or: ./scripts/install.sh
```

---

## Completions

### Zsh

Generate the completion script (stdout—redirect to install):

```sh
# If using zsh fpath feature
mojor completion zsh > ~/.zsh/completions/_mojor
# else
echo 'eval "$(mojor completion zsh)"' >> ~/.zshrc
```
---

## Building

```sh
just build
# or: ./scripts/build.sh
```

Cross-compiled zips (macOS host + Linux glibc) land in `dist/`:

```sh
just build-cross
# or ./scripts/build-cross.sh
```

---

## Editor tips (VS Code / Cursor)

**Shebang files without `.mojo`:** install [Shebang Language Associator](https://marketplace.visualstudio.com/items?itemName=davidhewitt.shebang-language-associator) and add:

```json
  "shebang.associations": [
    {
      "pattern": "^#!/usr/bin/env mojor$",
      "language": "python"
    }
  ]
```

---

## License

MIT
