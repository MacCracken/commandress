# Getting started with commandress

> **Status**: v0.8.0 — `cmdrs` is a working prompt with first-party shell adapters for zsh, bash, and agnoshi shipped under [`adapters/`](../../adapters/). See [`zsh-setup.md`](zsh-setup.md) / [`bash-setup.md`](bash-setup.md) for the one-line `source` integration.

## Build

```sh
cyrius deps                                    # resolve stdlib deps
cyrius build src/main.cyr build/cmdrs          # compile (binary: cmdrs)
cyrius test                                    # run [build].test + tests/*.tcyr
cyrius bench tests/commandress.bcyr            # benchmarks
```

The output binary is `build/cmdrs`.

### On macOS

The same commands build and test it on Apple Silicon. Intel Macs are untested. No macOS binary is
published, because Gatekeeper blocks a download that is not notarized, so build from source
([ADR 0018](../adr/0018-macos-is-a-host-target.md)).

- **`vcs` can be blank for the first few prompts after you install or update `sit`.** macOS checks
  an executable the first time it runs, which takes far longer than the 5 ms budget. It settles by
  itself. Until then the prompt paints without the branch.
- **`hostname` is what `uname -n` prints**, often with a `.local` ending.
- **`user` normally comes from `$USER`**, because `/etc/passwd` lists only system accounts there.
- **The build warns about `tty_winsize`.** It comes from a vendored library `cmdrs` never calls into,
  and is harmless.
- The Linux and agnos builds cannot be made on a Mac: that toolchain emits macOS programs only.

## Conceptual model

`cmdrs` is **stateless**: it takes shell context as input (env vars + CLI flags), reads its config, and prints one rendered prompt to stdout. The shell calls it once per prompt redraw.

```
shell ──exec("cmdrs")──> cmdrs ──read─→ env vars ($AGNOSHI_LAST_EXIT, $PWD, ...)
                              ──read─→ ~/.commandress
                              ──compose segments─→
                              ──ANSI emit─→ stdout
shell ──capture stdout─→ paint as prompt
```

Each **segment** is a pure function of the input context. Examples:

- `cwd` — reads `getcwd(2)`, or on agnos the kernel's `getcwd`#113, else `$PWD` on a kernel before 1.57.18; renders `~/foo/bar` (home-shortened, truncated)
- `exit` — reads last-exit env var, renders empty if 0 or a colored marker otherwise
- `git` — probes git state, renders `branch ✗` (dirty) / `branch ✓` (clean)
- `time` — reads wall clock, renders `HH:MM:SS`

Segments are independent — no shared mutable state, no ordering dependencies. Order in the rendered prompt comes from config.

## Layout

- `src/main.cyr` — entry point. Top-level `var r = main(); syscall(SYS_EXIT, r);`.
- `src/test.cyr` — top-level test entry referenced by `cyrius.cyml [build].test`.
- `tests/commandress.tcyr` — primary test suite (`cyrius test` auto-discovers).
- `tests/commandress.bcyr` — benchmarks (`cyrius bench`).
- `tests/commandress.fcyr` — fuzz harness (`cyrius fuzz`).

## Config

`~/.commandress` (no extension — [ADR 0006](../adr/0006-config-path-rename.md)). CYML;
the header zone is TOML. Both `[[section]]` and `[section]` are accepted; `[[section]]`
is the canonical spelling every shipped theme uses.

With no `~/.commandress`, `cmdrs` reads `commandress/config.cyml` under `$XDG_CONFIG_HOME`, or under
`~/.config` when that variable is not set ([ADR 0020](../adr/0020-config-under-xdg-config-home.md)).
**It reads one file, never both, and `~/.commandress` wins, even an empty one.** So to move a config:

```sh
mkdir -p ~/.config/commandress && mv -i ~/.commandress ~/.config/commandress/config.cyml
```

`$XDG_CONFIG_HOME` has to be an absolute path. A relative one is ignored, because it would let whatever
directory you are in supply your config.

```cyml
[[prompt]]
segments       = ["cwd", "vcs", "exit"]     # default order
right_segments = ["time"]                   # optional; rendered by `cmdrs --side=right`
separator      = " "
leader         = ""                         # painted before the first segment, left prompt only
trailer        = " $ "

[[segments.cwd]]
home_shorten = true
max_length   = 40
fg           = "cyan"

[[segments.vcs]]
show_dirty   = true
dirty_marker = "*"
budget_ms    = 5                            # `sit status` watchdog, whole ms, 1 to 1000

[[segments.exit]]
hide_zero = true
fg        = "red"
```

A color can be a name, a 256-colour index, or hex, in `fg`, `bg` or a `[[palette]]` slot:

```cyml
[[segments.cwd]]
fg = "cyan"          # one of the 16 named colors; your terminal's theme picks the shade
bg = "24"            # a 256-colour index, 0 to 255
style = "bold"

[[segments.vcs]]
fg = "#8be9fd"       # exact, in a truecolor terminal
```

Anything else renders with no colour and no warning. `cmdrs` emits the form you wrote, so a
hex value on a terminal without truecolor shows however that terminal chooses.

To keep several colour schemes in one file, see
[switching between palettes](../themes/README.md#switching-between-palettes).

### Language versions

`python_env`, `node_env`, `rustup_env` and `cyrius_env` read pin files such as `.python-version`,
`.nvmrc`, `package.json` and `rust-toolchain`. In a project with no pin they render nothing, unless
you ask them to fall back on the tool itself:

```cyml
[[segments.node_env]]
shellout  = true       # off by default
budget_ms = 100        # optional, 1 to 1000, defaults to 50
```

`cyrius_env` has no `shellout`: with no `VERSION` it always asks `cyrius --version`. It takes `budget_ms`,
which defaults to 5 there. That answer is not cached, so a slow `cyrius` costs its time on every redraw.

`shellout` works on `python_env`, `node_env` and `rustup_env`. A pin file stops it, even an empty one,
and the tool only runs under a `pyproject.toml` or `requirements.txt`, a `package.json`, or a
`Cargo.toml`.

**It shows your machine's version, not the project's.** The tool runs from `/` with an almost empty
environment, so a repository cannot steer it ([ADR 0014](../adr/0014-version-probes-never-see-the-repo.md)).
So a project pinned some other way, such as `.tool-versions`, shows your global version. A
version-manager shim may need an environment it does not get, and then the segment stays empty.
The answer is cached for 60 s, so a version change can take that long to appear, and one prompt a
minute takes as long as the tool does: about 15 ms for `node`.

A pin file is read the way the tools read it: the first word of the first line that is not blank or
a `#` comment, at most 64 ASCII characters. If that pin is a symlink it must end at a file of the
same name, so `.nvmrc -> ../.nvmrc` and `~/.nvmrc -> ~/dotfiles/nvmrc` work, and a link to anything
else renders empty ([ADR 0015](../adr/0015-pins-keep-their-name-and-shape.md)).

### The clock

`time` shows local time, chosen as `date` chooses it: `TZ`, else `/etc/localtime`, else UTC. To show
UTC whatever the zone:

```cyml
[[segments.time]]
format = "%H:%M"
utc    = true
```

### Long values

Every segment takes `max_length`, in bytes, and a cut ends in `...`:

```cyml
[[segments.vcs]]
max_length = 32        # `0` for no limit
```

It defaults to 128 on `vcs` and the language segments, whose text a repository or the environment
chooses, and to no limit on the rest. `cwd` cuts at a `/` and keeps the end of the path. `vcs` keeps
the dirty marker.

Missing config file → baked-in defaults. Unknown field → warning on stderr, render
continues with defaults for that field. Every knob is listed in
[`../examples/commandress.cyml.example`](../examples/commandress.cyml.example); drop-in
palettes live in [`../themes/`](../themes/).
A config over 64 KB warns and uses the defaults, rather than being cut part-way.

### Writing values

The header zone is read as TOML by [bayan](https://github.com/MacCracken/bayan)
([ADR 0009](../adr/0009-config-parsing-via-bayan.md)).

| Form | Example | Notes |
|---|---|---|
| Basic string | `trailer = "\n$ "` | Decodes `\n`, `\t`, `\"`, `\\` and `\u` code points. An unknown escape stays as written. |
| Literal string | `separator = ' \ '` | Exactly the bytes between the quotes. Use this when you want a backslash. |
| Bool or number | `hide_zero = false` | Unquoted. |
| Array | `segments = ["cwd", "exit"]` | May span lines and hold comments. |

Comments can follow any value. If a key is repeated, the last value wins. Quote every string:
an unquoted one ends at `#`, `,` or `}`.

A newline in `trailer` gives a two-line prompt:

```cyml
[[prompt]]
segments = ["cwd", "vcs"]
trailer  = "\n$ "
```

A newline in `leader` leaves a blank line above the prompt, to set it apart from the last
command's output (1.7.1). It works with a one-line or a two-line prompt:

```cyml
[[prompt]]
leader   = "\n"
trailer  = "\n$ "
```

`leader`, `separator`, `trailer` and the glyphs are printed exactly as written, so an escape such as
`\u001b` reaches your terminal. That is intended for a file you wrote, but read any config you
paste in from elsewhere.

## Adding a segment

1. Create `src/segments/your_segment.cyr` exporting a pure `your_segment_render(...) → cstring` (0 for "render nothing")
2. Add a unit test in `tests/commandress.tcyr` — at least one happy path + one error path
3. Add a benchmark in `tests/commandress.bcyr` measuring render time
4. Register the segment in `src/render.cyr`'s dispatch table (`_seg_fn_for`, plus `_sgr_for` / `_bg_for`)
5. If it should be on by default, add it to `src/config.cyr`'s defaults
6. Bump `CHANGELOG.md` `[Unreleased] / Added`
7. If the segment design is non-trivial, file an ADR (see [`../adr/template.md`](../adr/template.md))

Segment output is sanitized at one chokepoint in `src/render.cyr`, so a new segment gets the
filter for free: control bytes go, and since 1.7.3 so do the characters that reorder or hide text.
`_sanitize_bytes` in `src/color.cyr` states both rules. Read the
[2026-11-06](../audit/2026-11-06-audit.md) and [2026-12-21](../audit/2026-12-21-audit.md) audits
first if your segment copies bytes from outside commandress.

## Running standalone

```sh
AGNOSHI_LAST_EXIT=0 ./build/cmdrs        # default config
AGNOSHI_LAST_EXIT=42 ./build/cmdrs       # non-zero exit rendered
./build/cmdrs --side=right               # right prompt (config `right_segments`)
./build/cmdrs --version                  # stdout
./build/cmdrs --help                     # generated flag table, stderr
HOME=/tmp/altconf ./build/cmdrs          # point at a different config
```

There is no `--config` or `--debug` flag; earlier drafts of this guide listed both and
neither was ever implemented. The config path is derived from `$HOME`, so set `HOME` to
test an alternative. The full CLI surface is `--side`, `--help`, `--version`
([ADR 0008](../adr/0008-cli-parsing-via-cmdit.md)).

## Integrating with agnoshi

```sh
# In your agnoshi rc file:
export AGNOSHI_PROMPT_CMD=cmdrs
```

agnoshi invokes `cmdrs` once per prompt redraw, captures stdout, paints it.

## Using `cmdrs` in zsh / bash

The first-party shell adapters live in [`adapters/`](../../adapters/). One `source` line in your shell rc wires `cmdrs` into the prompt loop:

```sh
# zsh (~/.zshrc)
source /path/to/commandress/adapters/zsh.sh

# bash (~/.bashrc)
source /path/to/commandress/adapters/bash.sh
```

Detailed setup + customization in [`zsh-setup.md`](zsh-setup.md) and [`bash-setup.md`](bash-setup.md). The agnoshi adapter ([`adapters/agnoshi.sh`](../../adapters/agnoshi.sh)) is the one-env-var contract (`AGNOSHI_PROMPT_CMD=cmdrs`) the AGNOS-native shell consumes.

## Next

See [`../development/roadmap.md`](../development/roadmap.md) for what is left to do and [`../adr/template.md`](../adr/template.md) for writing decision records.
