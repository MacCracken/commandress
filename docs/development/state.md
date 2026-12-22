# commandress — Current State

> Refreshed every release. CLAUDE.md is preferences/process/procedures
> (durable); this file is **state** (volatile).

## Version

**1.8.0** — 2026-12-21. **A config can live under `$XDG_CONFIG_HOME`**: with no `~/.commandress`, `commandress/config.cyml` there or under `~/.config` is read ([ADR 0020](../adr/0020-config-under-xdg-config-home.md)). `cyrius_env` takes a `budget_ms`. Both additive.

**1.7.4** — 2026-12-21. Prior: **A release publishes the binary CI tested**, not a second build (audit SC-08), checked against a digest that reaches the release job apart from the file. A cache entry written just after a second begins is no longer thrown away, which had crashed a run of the suite now and then.

**1.7.3** — 2026-12-21. Prior: **The prompt no longer paints characters that reorder or hide text**: the filter drops Unicode's bidi controls, the invisible U+200B, U+2060..U+206F and U+FEFF, the line and paragraph separators and the tag characters, and runs to a fixed point so a dropped byte cannot join one back together. bayan moves to 1.11.7, which reads a `package.json` whole or not at all. A scoped audit closes the 1.7.3 slot ([2026-12-21](../audit/2026-12-21-audit.md)).

**1.7.2** — 2026-12-21. Prior: **A config saved with a UTF-8 BOM keeps its first table**, where it lost it with no warning. The clock's zone code is the stdlib's `chrono_tz`, and the darshini pin is gone ([ADR 0019](../adr/0019-local-time-through-the-stdlib.md)): all 1,795 zone files here render as `date` and 1.7.1 do. On agnos `cmdrs_getcwd` calls the stdlib's `sys_getcwd`, booted on agnos 1.58.2: 30 of 30. The roadmap holds open work only, in release slots.

**1.7.1** — 2026-12-21. Prior: **`[[prompt]] leader`**: text painted before the first left segment, so `"\n"` puts a blank line above the prompt. Additive and empty by default, so nothing changes without it. No measurable cost.

**1.7.0** — 2026-12-20. Prior: **macOS on Apple Silicon is a supported host** ([ADR 0018](../adr/0018-macos-is-a-host-target.md)), and the toolchain moves to cyrius 6.7.24. Raw syscalls, `struct stat` offsets and open flags became the stdlib's names, the shellout watchdog waits with `poll(2)` on every host, and ADR 0015's name rule asks `fcntl(F_GETPATH)` on macOS. Tools are found with the stdlib's `path_which`, which retires `find_in_path`. CI has a macOS job. No schema or output change.

**1.6.0** — 2026-11-10. Prior: **The cwd-based segments work on agnos**: `cmdrs_getcwd` asks the kernel's `getcwd`#113 there (agnos 1.57.18), and on an older kernel reads `$PWD`, in the normalized form agnsh 2.2.0 exports. The pin readers keep ADR 0015's name rule there through a `readlink` walk, since agnos has no `/proc`, and every read checks for a regular file with `fd_kind` ([ADR 0017](../adr/0017-agnos-working-directory.md)). Booted on kernel 1.57.19. Linux is unchanged.

**1.5.3** — 2026-11-06. Prior: **cmdit 1.5.1**: closes audit D-05 and D-06. A good flag after a bad one counts, through `cmdit_continue_on_error`, and a C1 control in a bad flag no longer reaches stderr.

**1.5.2** — 2026-11-06. Prior: **`sit` 1.13.1 or later**: the release that refuses a symlink out of a repository, checked through `cmdrs` on `sit` 1.13.2. No code change beyond the version. The `which()` gap and the two cmdit items are now filed in their own repos.

**1.5.1** — 2026-11-06. Prior: **Local time**: `time` shows local time, chosen as `date` chooses it, through darshini's `src/tz.cyr`, pinned at 1.8.3. `utc = true` keeps UTC ([ADR 0016](../adr/0016-local-time-through-darshini.md)).

**1.5.0** — 2026-11-06. Prior: **Pins and lengths**: a symlinked pin must end at a file of the same name, which closes the audit's T-05 and a route to `/proc/self/environ` it missed. A pin is the first word of its first meaningful line, at most 64 ASCII characters. Every segment takes `max_length`, on by default at 128 bytes on `vcs` and the language segments ([ADR 0015](../adr/0015-pins-keep-their-name-and-shape.md)).

**1.4.1** — 2026-11-06. Prior: **Opt-in version probes**: `python_env`, `node_env` and `rustup_env` can ask the tool in a project with no pin file, with `shellout = true`. Each runs from `/` with a fixed environment and a 60 s per-tool cache, because in the cwd `rustup` tried to download a repo's toolchain and `rustc` ran a repo's binary ([ADR 0014](../adr/0014-version-probes-never-see-the-repo.md)). Off by default, and nothing changes with it off.

**1.4.0** — 2026-11-06. Prior: **`package.json` → `engines.node`**: `node_env` shows the nearest `package.json`'s range when no `.nvmrc` is above it, read with bayan's flat JSON parser ([ADR 0013](../adr/0013-package-json-via-flat-bayan-json.md)). Second repo-controlled input to reach a parser, bounded the same way.

**1.3.1** — 2026-11-06. Prior: **Multi-palette**: `[[palettes.<name>]]` tables and a top-level `palette = "<name>"` selector, the last of the colour work reserved at the freeze. The selected palette overrides `[[palette]]` slot by slot. Additive, and with no selector nothing changes.

**1.3.0** — 2026-11-06. Prior: **Hex and 256-colour values**, the two forms ADR 0007 reserved, and right-prompt powerline transitions that point the right way. Additive, with the left prompt byte-identical. The suite now runs `render_prompt`.

**1.2.3** — 2026-11-06. Prior: **P(-1) audit, hardening, optimization and security sweep.** [The report](../audit/2026-11-06-audit.md) records 2 HIGH, 6 MEDIUM, 20 LOW and 5 INFO fixed. Both shell adapters could run commands from a directory name under option states stock software sets (T-01, T-02), now closed by keeping the bytes out of the prompt variable ([ADR 0011](../adr/0011-prompt-holds-a-reference-not-the-bytes.md)). The C1 filter could be bypassed and a repo could drive a real VTE (T-03), and it now holds an invariant on its output. The lock guard is replaced (SC-01, SC-02), CI runs the shipped binary (SC-03) and proves the adapters on real shells. The cache is bounded by construction ([ADR 0012](../adr/0012-cache-bounded-by-construction.md)). `--agnos` booted on a real kernel for the first time, and works. Cold start falls from 402 to **295 µs** on a THP `always` host. Toolchain, deps, schema and output format are unchanged.

**1.2.2** — 2026-11-06. Prior: quick roadmap items: the djb2 cache collision fixed, `rust-toolchain.toml`, `budget_ms`, a powerline theme, dead-code elimination on every build.

## Role

Structured shell prompt renderer for [agnoshi](https://github.com/MacCracken/agnoshi) (and eventually bash/zsh). Binary name: `cmdrs`. Sovereign-stack equivalent of [starship](https://starship.rs/), in Cyrius.

## Toolchain

- **Cyrius pin**: `6.7.24` (in `cyrius.cyml [package].cyrius`)

## Hosts

| Target | Status |
|---|---|
| x86_64 Linux | Primary. CI, and the released binary |
| arm64 macOS | Supported since 1.7.0. CI, built from source. Run on macOS 27.2.1 |
| x86_64 agnos | `cyrius build --agnos`, compiled in CI. Booted at 1.8.0 on agnos 1.58.2 |
| arm64 Linux | `cyrius build --aarch64` succeeds on cyrius 6.7.24. Not run |
| Intel macOS | Not tried |

## Source

| Module | Status |
|---|---|
| `src/main.cyr` | **M1 + cmdit (1.1.5)** — builds the cmdit handle, handles `--help` / `--version`, loads config, builds Context, dispatches to `render_prompt(cfg, ctx, side)`. No longer calls `args_init()` (cmdit_argv does, and it is not idempotent — 2 MB per call) |
| `src/cli.cyr` | **1.1.5 + continue-on-error (1.5.3)** — the CLI surface, extracted from `main.cyr` so it is testable (`main.cyr` ends in a bare `_agnos_entry();` and cannot be included). `cmdrs_version()` (the compiled-in version literal, asserted against the `VERSION` file by the suite), `cli_register(cli)` (registers `--side` as a `cmdit_enum` over `left\|right`, and turns on `cmdit_continue_on_error`), `cli_side_for(cli, f, pr)` (the degrade policy: a bad flag never exits non-zero, and a good `--side` on either side of it counts). Per [ADR 0008](../adr/0008-cli-parsing-via-cmdit.md) |
| `src/config.cyr` | **M1 + M3 (0.4.0) + M5 (0.6.0–0.6.1) + bayan (1.1.9)** — CYML loader for `~/.commandress` (renamed from `~/.commandress.cyml` per ADR 0006). Schema: `[[prompt]]` (segments, right_segments, separator, leader, trailer, separator_style, separator_glyph, right_separator_glyph) + `[[segments.cwd]]` (home_shorten, max_length, fg/bg/style) + `[[segments.exit]]` (hide_zero, fg/bg/style) + `[[segments.vcs]]` (show_dirty, dirty_marker, fg/bg/style) + `[[segments.time]]` (format, fg/bg/style) + `[[segments.{hostname,user,cyrius_env,python_env,node_env,rustup_env}]]` (fg/bg/style only) + optional `[[palette]]` (named-slot table referenced via `fg = "palette:<name>"`). Per-segment storage: pre-baked SGR cstring + raw bg cstring (the latter only used by powerline transitions). Defaults baked in (including opinionated default theme); partial-override-safe; missing file → defaults; unknown fields warn to stderr. `CFG_SIZE` 384 B. **1.1.9**: parsed by bayan's sublibs per [ADR 0009](../adr/0009-config-parsing-via-bayan.md). `_section_pairs` keeps "first populated section wins", `_load_palette` keeps dotted palette names resolvable, and `_warn_nested_keys` keeps unknown dotted fields warning. Multi-palette (1.3.1): `_load_palette` lays the selected `[[palettes.<name>]]` over `[[palette]]` |
| `src/context.cyr` | **M1 (0.2.0)** — `{ home, last_exit }` per-invocation context handed to every segment dispatcher. `thp_opt_out()` (1.2.3) runs first in `main` |
| `src/render.cyr` | **M1 + M3 (0.4.0) + M4 (0.5.0) + M5 (0.6.0–0.6.1) + `cap_output` (1.5.0)** — table-driven registry (name → dispatcher fn ptr). Each dispatcher caps its segment's output to its `max_length` (ADR 0015). `render_prompt(cfg, ctx, side)` paints either `cfg.segments` (side=0) or `cfg.right_segments` (side=1); left side paints `cfg.leader` first (1.7.1) and `cfg.trailer` last, right side skips both. Each painted segment wraps in its pre-computed SGR opener + `\x1b[0m` reset; emits raw when SGR is 0. **Plain mode** (default): segments joined by `cfg.separator`. **Powerline mode** (`cfg.separator_style == 1`): adjacent segments separated by `<fg=prev_bg; bg=next_bg>` SGR + glyph + reset; trailing transition (`fg=last_bg; bg=default`) closes the chain when last segment has a bg. `_sgr_for(cfg, name)` and `_bg_for(cfg, name)` mirror `_seg_fn_for` for SGR / raw-bg resolution. Unknown segments warn to stderr (name sanitized since 1.1.6 — audit P-02). **1.1.6**: every stdout write goes through `_emit`, which loops on partial writes and retries EINTR (audit P-03) |
| `src/shellout.cyr` | **M3 (0.4.0) + hardened (1.1.6, 1.2.3) + `dir` (1.4.1)** — generic per-call timeout watchdog. `shellout_capture(cmd_path, argv, envp, budget_ms, buf, buflen)` returns bytes / `-1` / `-2`, and `shellout_capture_in` adds a directory the child must reach. A child's stdin is `/dev/null`. `poll(2)` deadline through `fd_wait_ready` (epoll until 1.7.0), `EINTR` retried, `SIGKILL` on every exit, and `_shellout_reap` never blocks. See [architecture 002](../architecture/002-shellout-watchdog.md) |
| `src/probe.cyr` | **1.4.1** — opt-in version probes. `probe_run` runs a tool from `/` with a fixed environment, caches the answer per tool for 60 s, refuses output that is not shaped like a version, and claims the entry first, so a cache that cannot be written stops the probe. ADR 0014 |
| `src/cache.cyr` | **M6 (0.7.0) + agnos degrade (1.1.4) + slots (1.2.3)** — per-segment probe cache in `/tmp/commandress-<uid>/`. 256 slots per segment, with the 64-bit FNV-1a key inside the entry, so it cannot grow without bound ([ADR 0012](../adr/0012-cache-bounded-by-construction.md)). `cache_init()` verifies the directory is ours and 0700 (F-3, A-11). `cache_get` reads everything through one `O_NOFOLLOW` fd. `cache_put` is temp+rename and reports whether the entry landed. Disabled on agnos, and since 1.7.0 not compiled there. Offsets and flags are the stdlib's `STAT_*` and `O_*` |
| `src/pathlookup.cyr` | **agnos cwd (1.6.0)** — the working directory, and since 1.7.0 nothing else: the `$PATH` lookup it was named for is the stdlib's `path_which`. `cmdrs_getcwd` is the stdlib's `sys_getcwd` on Linux and macOS. On agnos it is `getcwd`#113, still called raw (roadmap), else `cwd_from_pwd(getenv("PWD"))` on a kernel before 1.57.18. `cwd_shape_ok` takes only the normalized form from either (ADR 0017) |
| `src/fslookup.cyr` | **M4 (0.5.0) + one walk (1.2.3) + pins (1.5.0) + agnos (1.6.0)** — shared fs helpers used by every language-env segment. `read_pin_file` refuses a symlink that does not end at a file of the same name, and `pin_word` reads the way pyenv and nvm do (ADR 0015). `find_ancestor_with_either(start_dir, marker, marker2, which)` walks upward with one buffer, absolute paths only, up to `ANCESTOR_DEPTH_MAX` (128) levels. `read_regular_file` refuses FIFOs and devices (A-01). `read_trimmed_file_at` and `trimmed_copy` read and trim pin files. **agnos (1.6.0)**: `_fd_is_regular` asks `fd_kind`, and `read_pin_file` walks a link chain with `readlink` (`_pin_link_end`, `pin_link_join`, at most 8 links) and opens its end with `AO_NOFOLLOW` once the name passes (ADR 0017). **macOS (1.7.0)**: `_pin_fd_path` asks `fcntl(F_GETPATH)` where Linux reads `/proc/self/fd` (ADR 0018) |
| `src/color.cyr` | **M5 (0.6.0)** — ANSI SGR helpers. `color_to_sgr_fg(name)` / `color_to_sgr_bg(name)` map the 16 named colours (8 standard + 8 bright) + `"default"` to SGR ints (30..37 / 90..97 fg; bg = fg + 10; 0 for absent/default/unknown). `style_to_sgr_mods(s, codes, max)` parses space-separated tokens (bold / italic / underline / reverse) writing mod codes as i64s. `sgr_open_for(fg, bg, style)` composes the `"\x1b[<mods>;<fg>;<bg>m"` opener, returns 0 when nothing to emit. `SGR_RESET` is `"\x1b[0m"`. Render closes every styled segment with `SGR_RESET` so terminal-defaults aren't leaked between segments. `_sanitize_bytes` (1.2.3) is the one output filter: no C0, no DEL, and a byte in `0x80..0x9F` only inside a well-formed sequence for a code point at or above U+00A0. `_color_spec` (1.3.0) parses a color in any form, and `_emit_color` formats it from integers |
| `src/segments/cwd.cyr` | **M1 + M5 (0.6.0)** — `cmdrs_getcwd` (`getcwd(2)`, or on agnos since 1.6.0 `getcwd`#113, else `$PWD`) + optional `$HOME` → `~` shortening (strict-prefix only) + optional `max_length` truncation at `/` boundaries (`_truncate_cwd` helper: walks left→right for earliest `/` whose suffix fits `max_length - 3`; pathological `< 4` emits a row of `.` dots; no-qualifying-`/` falls back to `...` + raw tail) |
| `src/segments/exit.cyr` | M1 — empty on 0, `[N]` otherwise; `hide_zero = false` paints `[0]` too |
| `src/segments/vcs.cyr` | **M2 (0.3.0) + watchdog (0.4.0) + pathlookup lift (0.5.0) + cache (0.7.0)** — getcwd → `cache_get("vcs", cwd, 1)` short-circuit. On miss: shells out to `sit status` via `shellout_capture` (5 ms budget), parses `On branch <name>` + dirty/clean substring, caches the result (including `""` for no-output cases so the next redraw also skips the fork). 1 s TTL means rapid redraws within a single keystroke burst share one fork+exec. `[[segments.vcs]] budget_ms` overrides the 5 ms budget, whole ms from 1 to 1000 (1.2.2) |
| `src/segments/time.cyr` | **M3 (0.4.0) + local time (1.5.1)** — strftime-subset formatter (`%H %M %S %Y %y %m %d %%`; unsupported specs pass through literally). Shows local time through the stdlib's `chrono_tz` since 1.7.2 (darshini's `tz.cyr` before it), or UTC with `utc = true`. `time_shift` reads an offset past 26 hours, or a result before 1970, as UTC (ADR 0019) |
| `src/segments/hostname.cyr` | **M3 (0.4.0) + `sys_uname` (1.7.0)** — the nodename, from `uname(2)`. On macOS it reads `kern.hostname` itself, because `sys_uname` stops at 64 characters there |
| `src/segments/user.cyr` | **M3 (0.4.0)** — `getuid()` + `lib/pwd.cyr` direct /etc/passwd reader (musl-style; no glibc NSS). Falls back to `$USER`, then empty, and `$USER` is the usual source on macOS. No config knobs |
| `src/segments/cyrius_env.cyr` | **M4 (0.5.0)** — Cyrius project segment. Walks ancestors for `cyrius.cyml`, reads `<root>/VERSION`, falls back to `cyrius --version` shellout (5 ms budget) only when there is no `VERSION` file. Emits raw version string. Per [ADR 0005](../adr/0005-language-env-probe-pattern.md) |
| `src/segments/python_env.cyr` | **M4 (0.5.0)** — Python project/venv segment. `$VIRTUAL_ENV` basename first, else `.python-version` ancestor walk + read+trim. A pin must have the shape of one, and a symlinked pin must keep its name (ADR 0015). `shellout = true` adds `python3 --version`, then `python`, run from `/` (ADR 0014). Per ADR 0005 |
| `src/segments/node_env.cyr` | **M4 (0.5.0) + package.json (1.4.0)** — Node project segment. `.nvmrc` ancestor walk + read+trim, else the nearest `package.json`'s `engines.node` through bayan's flat parser, capped at 16 KB read and 255 B output (ADR 0013). `shellout = true` adds `node --version`, run from `/` (ADR 0014). Empty otherwise |
| `src/segments/rustup_env.cyr` | **M4 (0.5.0) + TOML (1.2.2)** — Rust toolchain segment. Follows rustup's search: the nearest directory holding `rust-toolchain` or `rust-toolchain.toml` wins, and `rust-toolchain` wins a tie. Reads `[toolchain] channel`, or the legacy one-line format, deciding by content under the extensionless name. **Repo-controlled parser input**, so bounded by `RUSTUP_FILE_CAP` (4 KB) and `RUSTUP_CHANNEL_MAX` (255 B), through `read_regular_file`. `shellout = true` adds `rustup show active-toolchain`, run from `/`, and `rustc` is never run (ADR 0014). Per ADR 0005 |

## Binary

- `cmdrs` (output in `build/cmdrs` after `cyrius build`)
- 1.8.0: **172,256 B** on Cyrius 6.7.24, x86_64, up from 172,032 B at 1.7.4 by **+224 B**. `--agnos`: **167,960 B**, up from 163,640 B by +4,320 B, booted.
- Prior: 1.7.4: **172,032 B** on Cyrius 6.7.24, x86_64, the same as 1.7.3. `--agnos`: **163,640 B**, the same.
- Prior: 1.7.3: **172,032 B** on Cyrius 6.7.24, x86_64, up from 163,736 B at 1.7.2 by **+8,296 B (+5.1 %)**: bayan 1.11.7's sublibs (+4,200 B) and the filter's hidden set (+4,096 B). `--agnos`: **163,640 B** (+4,200 B), booted.
- Prior: 1.7.2: **163,736 B** on Cyrius 6.7.24, x86_64, up from 159,592 B at 1.7.1 by **+4,144 B (+2.6 %)**: the stdlib's `chrono_tz` in place of darshini's zone code. `--agnos`: **159,440 B**, booted.
- Prior: 1.7.1 on arm64 macOS: **526,192 B**, the same as 1.7.0. x86_64 and `--agnos` were not measured.
- Prior: 1.7.0 on arm64 macOS: **526,192 B** on Cyrius 6.7.24. 284,988 B of that is unreachable code, which the compiler blanks but does not yet remove on arm64 macOS. The x86_64 and `--agnos` sizes at 1.7.0 have not been measured.
- 1.6.0: **221,104 B** on Cyrius 6.7.18, x86_64, up from 221,096 B at 1.5.3 by **+8 B** (text +112 B): the `_fd_is_regular` split. The rest of 1.6.0 is agnos-only: adding an unreachable function leaves this binary byte-identical.
- Prior: **221,096 B** on Cyrius 6.7.18, x86_64, up from 216,616 B at 1.5.2 by **+4,480 B (+2.1 %)**: cmdit 1.5.1, all of it the pin.
- Prior: **216,616 B** on Cyrius 6.7.18, x86_64, up from 198,872 B at 1.5.0 by **+17,744 B (+8.9 %)**: darshini's zone code.
- Prior: **198,872 B** on Cyrius 6.7.18, x86_64, up from 186,424 B at 1.4.1 by **+12,448 B (+6.7 %)**: the pin reader, the range rule, `cap_output` and nine config fields, plus page rounding.
- Prior: **186,424 B** on Cyrius 6.7.18, x86_64, up from 182,120 B at 1.4.0 by **+4,304 B (+2.4 %)**: `src/probe.cyr`, its call sites and the config fields.
- Prior: **182,120 B** on Cyrius 6.7.18, x86_64, up from 162,168 B at 1.3.1 by **+19,952 B (+12.3 %)**: bayan's flat JSON parser and its helpers. Measured against the alternatives in ADR 0013.
- Prior: **162,168 B** on Cyrius 6.7.18, x86_64 (text 154,153 B; bss 4,200 B), up from 158,016 B at 1.3.0 by **+4,152 B**, of which +1,170 B is text. The rest is page rounding, as the text crossed a segment boundary.
- Prior: **158,016 B** on Cyrius 6.7.18, x86_64, up from 158,000 B at 1.2.3 by **+16 B**: the colour parser, with `color_to_sgr_bg` now dead code.
- Prior: **158,000 B** on Cyrius 6.7.18, x86_64 (text 150,599 B; bss 4,184 B), up from 153,808 B at 1.2.2 by **+4,192 B (+2.7 %)**: the UTF-8 filter, the cache slots and the shellout and walk repairs.
- Prior: **153,808 B** on Cyrius 6.7.18 at 1.2.2, x86_64 (text 145,987 B; bss 4,136 B), down from 313,392 B at 1.2.1 by **−159,584 B (−50.9 %)**: dead-code elimination is on for every build ([ADR 0010](../adr/0010-dead-code-elimination-on-every-build.md)). Live code grew +4,256 B for 1.2.2's features. `--agnos`: **145,928 B** (text 139,488 B; bss 4,560 B), down from 317,808 B.
- Prior: **313,392 B** on Cyrius 6.7.18 at 1.2.1, before DCE, x86_64 (text 308,614 B; bss 4,104 B), up from 309,200 B at 1.2.0 by **+4,192 B (+1.4 %)**. Live code under `CYRIUS_DCE=1`: 149,552 B. Unreachable: 676 fns, 165,267 B. `--agnos`: **317,808 B** (text 311,395 B; bss 4,528 B), up from 309,384 B.
- Prior: **309,200 B** on Cyrius 6.7.9 at 1.2.0, x86_64 (text 301,382 B; bss 4,144 B), up from 287,672 B at 1.1.9 by **+21,528 B (+7.5 %)**, of which +13,336 B is live code. Live code under `CYRIUS_DCE=1`: 145,360 B. Unreachable: 651 fns, 163,500 B. `--agnos`: **309,384 B** (text 301,475 B; bss 4,432 B), up from 287,848 B.
- Prior: **287,672 B** on Cyrius 6.6.20 at 1.1.9, x86_64 (text 279,896 B; bss 3,600 B), up from 211,784 B at 1.1.8 by **+75,888 B (+35.8 %)**. Of that, +43,056 B is the toolchain and stdlib (+39,202 B unreachable) and +32,832 B is bayan (+20,544 B live). Live code under `CYRIUS_DCE=1`: 132,024 B, up from 105,288 B. `--agnos`: **287,848 B** (text 280,125 B; bss 3,880 B), up from 207,608 B.
- Prior: **211,768 B** on Cyrius 6.5.35 at 1.1.5, x86_64 (text 205,540 B; bss 2,848 B). Up from 168,264 B by **+43,504 B (+25.9 %)** at the 1.1.5 cmdit adoption — the cost of the dependency, accepted with the cost measured ([ADR 0008](../adr/0008-cli-parsing-via-cmdit.md)). `--agnos`: **203,464 B** (text 199,939 B; bss 2,800 B).
- Prior: **168,264 B** (text 162,839 B; bss 2,544 B) at 1.1.4, up from 147,600 B by **+20,664 B (+14.0 %)** — attributable to the **vendored stdlib snapshot, not codegen**: the local wrapper was already `cycc 6.5.35` before the bump (that was the drift), so the pre-bump baseline built the same `src/` with the same compiler against the old `lib/` and measured 147,600 B (text 143,049 B; bss 2,464 B). Roughly half the growth is unreached code — the build's dead-code note moves from `318 unreachable fns (58,189 B)` to `384 unreachable fns (69,382 B)`, all eliminable with `CYRIUS_DCE=1`. Net win vs the 0.3.0 baseline (395,115 B) is still **−226,851 B**.
- `--agnos` cross-build stays clean, and **boots**: verified on kernel 1.57.19 with agnsh 2.2.0 (**220,920 B** at 1.6.0, booted, up by +4,112 B (+1.9 %) for the directory reader, the `readlink` walk and the `fd_kind` check; 216,808 B at 1.5.3, built and not booted; 212,336 B at 1.5.1; 195,088 B at 1.5.0; 186,752 B at 1.4.1; 174,248 B at 1.4.0; 154,288 B at 1.3.1; 150,144 B at 1.3.0; 150,128 B at 1.2.3; 145,928 B at 1.2.2 with DCE; 317,808 B at 1.2.1; 309,384 B at 1.2.0; 287,848 B at 1.1.9; 203,464 B at 1.1.5; 164,056 B at 1.1.4). Clean since the 1.1.4 `cache.cyr` fix; Cyrius 6.5.1 made the `sys_stat` arity mismatch a hard error.
- Historical: **147,600 B** on 6.4.66 was the 1.1.3 figure (text 141,329 B; bss 2,464 B), itself down from 210,144 B on 6.2.24. **202,561 B** on Cyrius 5.11.64 (text 143,265 B; bss 59,296 B) was the v1.0.x figure — 200,667 B at the 0.7.0 baseline + **1,894 B** for the M8 audit fixes (F-1 sanitization helper, F-3 cache-dir mode-verify, F-4 O_NOFOLLOW, F-5 atomic temp+rename, F-7 parse_last_exit, F-8 absolute-only PATH walker).

## Benchmarks

Captured 2026-12-21 at 1.8.0 on the dev host (Linux 7.3.9-arch1-1, x86_64), from the repo's own path. Earlier that day alternating runs from a scratch path showed this host's bench bimodal, `render_prompt` at about 12 or 18.5 µs, for 1.7.1 and 1.7.2 alike. The bench harness subtracts a measured timer floor (~1.2 µs per clock read) from every sample. Since 6.6.x it prints the mean as `min` and `max` when a row cannot resolve them, which is why `pin_word` reads `min=max` below. `vcs_render` includes one cold batch here: see *In-flight work*.

| Operation | Avg | Min | Max |
|---|---|---|---|
| **`cli_parse` (cmdit `--side`)** | **769 ns** | **679 ns** | **871 ns** |
| `cwd_render` | 652 ns | 635 ns | 709 ns |
| `exit_render(nonzero)` | 23 ns | 22 ns | 30 ns |
| `config_default` | 1.017 µs | 971 ns | 1.101 µs |
| **`config_load` (largest theme)** | **39.312 µs** | **38.717 µs** | **41.540 µs** |
| `vcs_parse_render` (pure parser) | 100 ns | 98 ns | 116 ns |
| **`vcs_render` (cached, 1s TTL)** | **63.943 µs** | **7.538 µs** | **1.132 ms** |
| `cyrius_env_parse_version` (pure parser) | 42 ns | 41 ns | 52 ns |
| `cyrius_env_render` (file path, no shellout) | 6.474 µs | 6.350 µs | 7.170 µs |
| `python_env_basename` (pure parser) | 60 ns | 50 ns | 69 ns |
| `python_env_render` (empty walk) | 8.079 µs | 7.992 µs | 8.343 µs |
| `node_env_render` (empty walk) | 8.236 µs | 8.100 µs | 8.367 µs |
| `node_env_parse_package` (pure parser) | 5.942 µs | 5.853 µs | 6.270 µs |
| `time_render` (local, zone read each call) | 13.778 µs | 13.398 µs | 14.802 µs |
| `time_render` (`utc = true`) | 452 ns | 452 ns | 452 ns |
| `pin_word` | 216 ns | 216 ns | 216 ns |
| `cap_output` (8 KB to 128) | 1.006 µs | 1.006 µs | 1.006 µs |
| `sanitize_segment_output` (128 B of mixed text) | 453 ns | 453 ns | 453 ns |
| `probe_run` (cached) | 4.162 µs | 4.017 µs | 5.253 µs |
| `rustup_env_render` (empty walk) | 8.098 µs | 7.952 µs | 8.689 µs |
| `rustup_env_parse_toml` (pure parser) | 1.176 µs | 1.095 µs | 1.413 µs |
| `render_prompt (default cwd+vcs+exit)` | 8.996 µs | 8.847 µs | 9.515 µs |

**Real cold start** on this host, THP `always`: **275 µs** with no config and **492 µs** with the largest theme at 1.6.0, medians of 4,000 runs (289, 502 and 323 µs with `time` reading a zone at 1.5.1, by best-of runs), against the 5 ms budget, which `scripts/smoke.sh` enforces. Budget: 5 ms cold start total ([`architecture/001-prompt-render-budget.md`](../architecture/001-prompt-render-budget.md)). **M6 headline**: `vcs_render` **4.6 ms → ~9 µs avg** with the 1 s TTL cache (on harnesses that resolve it, the `max` is the one cold call that warms the entry; the remaining reads in the bench are the average). `render_prompt (default cwd+vcs+exit)` is **11.092 µs** at 1.2.2, with repeat runs from 11.07 to 12.04 µs — even with vcs in the default set, the cold-start budget is **0.2 % consumed**, and the 1.1.4 stdlib refresh moved it by ~0.3 µs (10.553 µs → 10.851 µs), i.e. noise. **1.1.5 note**: `cli_parse` is the cmdit adoption's measured cost — the hand-rolled walk it replaced benched **56 ns**, so this is a ~212× regression in isolation, ~98 % of it `cmdit_new` zeroing a 64-entry flag table for one flag. It sits **outside `render_prompt`** (which takes `side` as a parameter), so the gate below is unaffected, and against the ~940 µs the binary really spends per invocation an interleaved A/B of the 1.1.4 and 1.1.5 binaries measured **−15 / +1 / +11 µs** — below the noise floor. Accepted knowingly; see [ADR 0008](../adr/0008-cli-parsing-via-cmdit.md). **Resolved at 1.2.0**: cmdit 1.3.0 zeroes that table a word at a time, taking `cli_parse` from 11.20 µs to 0.99 µs. The bench-gate CI step is wired to fail above 5 ms; comfortable headroom. Per-release numbers append to [`benchmarks/history.csv`](../benchmarks/history.csv) for trend visibility — note that `bench-history.sh` silently recorded nothing between 0.9.0 and 1.1.4 (decimal-average rows failed its skip-filter; fixed in 1.1.4), so the CSV has no rows for the releases in that span.

**On macOS at 1.7.0** (Apple M5 Pro, macOS 27.2.1): cold start **1,818 µs** with no config and **1,928 µs** with the largest theme, where an empty native program takes 1,766 µs. `render_prompt` 23.71 µs. 1.7.1 is flat against it, by interleaved runs. The table above is the 1.7.2 Linux run, and 1.7.2 is flat against 1.7.1 there by interleaved cold starts.

## Tests

- `tests/commandress.tcyr` — **1,119 assertions across 315 tests** (on macOS, 1 more is skipped), including `render_prompt` byte for byte since 1.3.0: full M1–M7 coverage + the 1.1.9 config-parsing group (12 tests / 23 assertions: the forks' defects, plus the rules `src/config.cyr` keeps across the bayan swap) + the 1.1.5 CLI group (10 tests / 16 assertions over `src/cli.cyr`, driven through cmdit's pure `cmdit_parse_argv` core with synthetic argv — side mapping, the space-separated form, both degrade paths, help/version short-circuits, and a version-drift guard asserting `cmdrs_version()` equals the `VERSION` file) + M8 audit-fix additions for `sanitize_segment_output` (8 cases — F-1), cache hardening (2 cases — F-3/F-4/F-5: mode-0o600 stat-verify, symlink-swap refuses), `parse_last_exit` (6 cases — F-7), and `path_which_in` (3 cases — F-8 relative-rejected / dot-rejected / absolute-resolves-including-mixed). `cyrius test` green.
- `tests/commandress.bcyr` — per-segment + config + parser + full-prompt timings (above).
- `tests/commandress.fcyr` — fuzzes the output filter: 500,000 seeded strings against an oracle of its own, plain and under `--poison`, in CI on both hosts (1.7.3). It was a stub until then.
- `scripts/smoke.sh` — runs the shipped binary on hostile input and takes a real cold start (1.2.3). Checks D-05 and D-06 since 1.5.3, `hostname` and `ulimit -f 0` since 1.7.0, `leader` since 1.7.1, a config with a BOM since 1.7.2, and a bidi override and a joined U+FEFF since 1.7.3, and where the config comes from since 1.8.0. Asks the real `cyrius`, so it needs it on PATH. Runs on Linux and macOS.
- `scripts/adapter-check.sh` — proves both adapters on real zsh and bash, 111 checks (1.2.3), and that a `leader` newline survives both (1.7.1). On bash before 4.4, which macOS ships, it reads the prompt an interactive shell paints.
- `scripts/lock-check.sh` — regenerates `lib/` and the lock from the pins in a throwaway worktree of HEAD (1.2.3).
- `scripts/release-assets.sh` — the release job's check that the binary it publishes is the one CI tested, by a digest passed apart from it. Writes `SHA256SUMS` (1.7.4).
- `scripts/agnos-boot-check.py` — boots `cmdrs --agnos` on the agnos kernel in QEMU under agnsh, types `cd` and `cmdrs`, and reads the prompt off the serial console: 30 checks over ext2 fixtures for every pin reader, a build for each source of the directory (`getcwd`#113, `$PWD`), and two broken builds of this tree as controls that must fail (1.6.0, ADR 0017). Local only: it needs a built agnos, gnoboot and an agnos-target agnsh. Passed on kernel 1.57.19 under agnsh 2.2.0, and at 1.7.2 and 1.7.3 on kernel 1.58.2. It does not exercise the clock.

## Dependencies

Direct (declared in `cyrius.cyml`):

- stdlib — `string`, `fmt`, `alloc`, `io`, `vec`, `str`, `syscalls`, `assert`, `args`, `bench`, `chrono`, `fnptr`, `process`, `pwd`, `tagged`, `result`, `hashseed`, `atomic`, `math`, `slice`, `sys`, `chrono_tz`. `args` + `bench` were declared at 1.1.5, the next five at 1.1.7, `result` at 1.1.9 and `hashseed` at 1.2.1 (`sys` came at 1.7.0, for `sys_uname`, and `chrono_tz` at 1.7.2, for local time, [ADR 0019](../adr/0019-local-time-through-the-stdlib.md)): all were already compiled in via includes, and an undeclared module is one `cyrius deps` never refreshes.
- **cmdit** `1.5.1` — first-party AGNOS CLI / argument-parsing distlib, `[deps.cmdit] modules = ["dist/cmdit.cyr"]`, pinned by git tag (`path = "../cmdit"` stays commented out; since cyrius 6.7.6 only `CYRIUS_LOCAL=1` uses it). commandress's **first non-stdlib dependency**, adopted at 1.1.5 per [ADR 0008](../adr/0008-cli-parsing-via-cmdit.md). Compiled in; the binary stays static, and no runtime dependency is added.
- **bayan** `1.11.7` — first-party AGNOS data-format library, `[deps.bayan] modules = ["dist/bayan-toml.cyr", "dist/bayan-cyml.cyr", "dist/bayan-json.cyr"]`, pinned by git tag per [ADR 0009](../adr/0009-config-parsing-via-bayan.md). The sublibs, not the bundle in the snapshot. Its own pin is 6.7.23, and it is what the 6.7.24 snapshot bundles (1.7.3). From 1.11.5 its JSON parse reads a document whole or not at all ([2026-12-21 audit](../audit/2026-12-21-audit.md), D-01, D-02).

Not a dep: **`sit`** is a tool on `PATH`, so nothing pins it. 1.13.1 or later is asked for, because it refuses a `.sit`, `.git` or HEAD link out of the repository. Checked on 1.13.2, where `sit status` takes 1.12 ms against the 5 ms `vcs` budget.

The declared `[deps]` surface is stable across releases; the **vendored `lib/` snapshot** is re-synced to the pinned toolchain per refresh (`cyrius lib sync --full`). Last resync: **1.7.0 → the 6.7.24 pin** (94 files updated, 11 added). `lib/` is now exactly the snapshot plus `cmdit.cyr`, `bayan-toml.cyr` and `bayan-cyml.cyr`; the ten leftovers no snapshot shipped were removed at 1.1.9. A stale snapshot surfaces at build time as a `./lib/ shadows version-pinned …/lib — N bundled lib(s) differ` warning — the signal to re-sync. Note `cyrius deps` alone does **not** refresh the snapshot; it resolves declared `[deps]` and writes `cyrius.lock`. The order on a pin move matters: see [architecture 003](../architecture/003-cyrius-lock-shape.md).

External (non-AGNOS, third-party): none, and none planned. The 1.1.5 cmdit adoption is a *first-party AGNOS source* dep — vendored, tag-pinned, compiled in — which ADR 0008 admits as a distinct category from the runtime deps that stay forbidden. `cyrius.lock` (130 entries, 4 commit-pinned) is committed as of 1.1.5.

## Consumers

- [agnoshi](https://github.com/MacCracken/agnoshi) — planned (prompt-hook integration via `AGNOSHI_PROMPT_CMD=cmdrs` once M1 lands)

## In-flight work

> **Planned work lives in [`roadmap.md`](roadmap.md)**, sequenced there with
> each item pinned to the source line that defers it. This section is *state* — what is
> true right now — not a second copy of the plan. It was both until the 2026-08-26 doc
> sweep, and the two copies had drifted.

- **agnoshi adoption pending, and nothing here is left to do.** Since 1.6.0 `cmdrs_getcwd` answers on agnos, from the kernel's `getcwd`#113 or agnsh's `$PWD`, so the cwd-based segments render there (ADR 0017). `/home/macro/Repos/agnoshi/src/prompt.cyr` still renders its own prompt at agnoshi 2.2.0. When agnoshi reads `$AGNOSHI_PROMPT_CMD` per redraw (5-point contract in `adapters/agnoshi.sh`, including the F-12 no-re-expand rule), sourcing the adapter yields a commandress-rendered prompt.
- **Upstream gates, with the date each was last checked** — a gate is a claim about the world and it expires:
  - **Cyrius Item 3 (single-bracket TOML) — CLOSED.** Re-tested 2026-08-26 against the 6.5.35 stdlib: `toml_get_sections` finds a single-bracket `[toolchain]`, and the config loader reads `[prompt]` end to end (pinned by `test_config_accepts_single_bracket_sections`). This had been carried as a blocker in two source files and the roadmap; `rust-toolchain.toml` is now scheduled work, not blocked work.
  - **Cyrius Item 8 (no stdlib `which()`) — CLOSED, and used.** cyrius 6.7.20 shipped `path_which`, and 1.7.0 calls it.
  - **Cyrius Item 4 (LSP transitive-include false positives on `src/render.cyr`) — still open.** The editor reports undefined `SGR_RESET` / `sgr_open_for` / `bayan_toml_*` when analysing the file standalone; the build is clean. Noise, not a defect.
- **`vcs` renders empty on this repo at the default budget.** Measured 2026-11-06 on `sit` 1.13.3: `sit status` takes 350 ms here, clean or dirty, and 0.76 ms on a one-file repo, against the 5 ms budget. `budget_ms = 1000` shows `main*`. 1.5.2 behaves the same, and this is why `vcs_render` reads 65.6 µs at 1.5.3 against 8.4 µs at 1.5.2.
- **`cyrius deps --locked` fails on a stale pin since cyrius 6.7.24.** Checked 2026-12-21: with the manifest moved and `lib/` and the lock left behind, it exits 1. `scripts/lock-check.sh` still regenerates and compares, because `--locked` alone missed more than this ([architecture 003](../architecture/003-cyrius-lock-shape.md) § 5).
- **Single-bracket `[section]` config** is supported and documented in the getting-started guide. `[[section]]` stays canonical, because every theme and example uses it. The suite pins both.
- **The macOS CI job passes on a runner.** Its first run, 2026-12-20 at `f4e6bad`, stopped in `smoke.sh` on `hostname`, fixed in 1.7.0, whose run passed. 1.7.1's first release run at `d8188f8` stopped in `smoke.sh` on a race: the `cyrius_env` fallback has a fixed 5 ms budget, and a `/bin/sh` stand-in for `cyrius` missed it on all 20 tries. With the check asking the real toolchain, CI and the release gate at `412bf69` passed on macOS. macOS arm64 runners can queue for hours, which GitHub puts down to capacity.
- **The Linux CI job passes on a runner**, `smoke.sh` and its 5 ms gate included.
- **The release handoff works on GitHub.** 1.7.4 was its first run: the published binary's digest was the one a local build of the same source gave, worked out before the tag.

## Next

See [`roadmap.md`](roadmap.md).
