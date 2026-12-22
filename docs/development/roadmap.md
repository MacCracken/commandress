# commandress — Roadmap

> **Post-v1 sequencing.** State lives in [`state.md`](state.md); this file is the
> *order* — what ships in which release, against what gate. Shipped work moves to
> [`../../CHANGELOG.md`](../../CHANGELOG.md); only next-up and future work lives here.
>
> Every item below is **pinned work**: it exists because something in the codebase,
> an audit, or an ADR defers it. Each carries a **source** link back to the line that
> defers it, so the roadmap and the code cannot drift apart. If you add a `TODO`,
> `deferred`, or `follow-up` to the source, add it here too — that is the contract.
>
> Version slots are **planned sequencing, not commitments**. Items move between slots
> as priorities change; what does not move is the pinned list itself.

## Status

Current release is **1.7.2**. The public API is frozen per [ADR 0007](../adr/0007-schema-freeze.md):
everything below is either **additive** on a not-frozen surface, or routed through the documented
3-step deprecation path. No item here breaks a v1 config.

| Slot | Theme |
|---|---|
| **1.7.3** | Untrusted input: its parsers and the sanitizer |
| **1.7.4** | The release ships the binary CI tested |
| **1.8.0** | Additive config |
| **1.x.x** | Unscheduled: gated on something outside this repo |

---

## 1.7.3 — Untrusted input: its parsers and the sanitizer

Each item changes how untrusted input is read or shown: `package.json`, `TZ` and whatever a repo or the
environment puts in front of the sanitizer. A bayan pin bump and a change to `_sanitize_bytes` are
trigger points for the next audit, so an audit pass closes the slot.

| Item | Source |
|---|---|
| **bayan 1.11.1 → 1.11.7.** The cyrius 6.7.24 snapshot bundles 1.11.7, whose pin is cyrius 6.7.23. From 1.11.5 the flat JSON parser refuses a document it cannot read to its closing `}`, where it answered the members before the defect, so `node_env` will show nothing for such a `package.json`. 1.11.5's double-free fix is in the tree parsers, which this repo does not vendor. | `cyrius.cyml`, the comment on `[deps.bayan]` |
| **Drop darshini for the stdlib's `chrono_tz`.** cyrius 6.7.23 added it beside `chrono`, which ADR 0016 named as the zone code's long-term home, and the 6.7.24 pin already carries it. It reads the zone as `date` does, and as darshini's `tz.cyr` does: `TZ` unset is `/etc/localtime`, empty is UTC, a TZif path or name, a POSIX string, and anything else is UTC. It opens only a regular file, so a FIFO cannot hang it. A prototype on 2026-12-21 swapped the include and two calls in `time_render`, and passed the suite and every zone check in `smoke.sh`, the FIFO, junk and impossible-offset ones included. The binary grew 4,144 B. Left: `cyrius deps` and the lock, runs on macOS and agnos, a cold-start A/B, and an ADR that supersedes 0016. | [ADR 0016](../adr/0016-local-time-through-darshini.md), *Alternatives*; `cyrius.cyml`, the comment on `[deps.darshini]` |
| **Invisible and bidi characters pass the sanitizer.** U+202A–202E and U+2066–2069 (bidi overrides and isolates), U+200B–200F, U+2028–2029, U+FEFF and the tag characters U+E0000–E007F are valid UTF-8 and reach the terminal. A bidi override can reorder what a bidi-aware terminal shows. | [2026-11-06 audit](../audit/2026-11-06-audit.md), *Known gaps* |

---

## 1.7.4 — The release ships the binary CI tested

| Item | Source |
|---|---|
| **SC-08: the released binary is a second build.** The build is reproducible and verified, but the release job compiles again instead of shipping the gate job's artifact. Deferred because the two-job split could not be tested without a real runner. Both CI jobs have now run on one, so only a tag push is left to test it. | [2026-11-06 audit](../audit/2026-11-06-audit.md), *Confirmed but deliberately not fixed* |

---

## 1.8.0 — Additive config

| Item | Source |
|---|---|
| **`budget_ms` on `cyrius_env`.** It is the only segment that shells out on a fixed budget, 5 ms. `vcs` and the three version probes take `budget_ms`. | `src/segments/cyrius_env.cyr`, `CYRIUS_ENV_BUDGET_MS`; [ADR 0007](../adr/0007-schema-freeze.md), *Per-segment `budget_ms`* |
| **A config under `$XDG_CONFIG_HOME`.** Deferred since the config format was chosen. The name and its precedence against `~/.commandress` want an ADR first. | [ADR 0006](../adr/0006-config-path-rename.md), *Out of scope*; [ADR 0003](../adr/0003-config-format.md) |

---

## 1.x.x — Unscheduled: gated on something outside this repo

These are **not** in a numbered slot because commandress cannot schedule them. Each is listed with
what would unblock it, so the gate is checkable rather than folkloric.

| Item | Real gate | Checked |
|---|---|---|
| **agnoshi adoption** — flips on when agnoshi reads `$AGNOSHI_PROMPT_CMD` per redraw. The 5-point contract is specified in `adapters/agnoshi.sh`. Nothing is left to do in this repo: since 1.6.0 the cwd-based segments render on agnos ([ADR 0017](../adr/0017-agnos-working-directory.md)). | agnoshi implements the contract | Re-checked 2026-12-21: agnoshi's `main` is `63484f6` of 2026-11-03, its newest tag is 2.2.0, and `src/prompt.cyr` does not read it. `adapters/agnoshi.sh:16` — *"agnoshi has not yet adopted it"* |
| **A macOS release binary** — releases carry the Linux one only. | A Developer ID signature and notarization, without which Gatekeeper blocks the download | [ADR 0018](../adr/0018-macos-is-a-host-target.md) |
| **`vcs`: ahead/behind counts, and a commit on a detached HEAD.** On a detached HEAD `vcs` shows `(detached)`, which is what `sit` prints as the branch. | `sit status` reports a commit and remote divergence | Checked 2026-12-21 against `sit` 1.13.5's source. [ADR 0004](../adr/0004-vcs-probe-via-sit.md), *Out of scope* |

> **Check the gate before repeating it.** Gates in this repo have gone stale without anyone
> noticing: cyrius Item 3 had shipped, and the `[[X]]` workaround it justified was unnecessary.
> The `cyrius deps --locked` item closed the same way: on cyrius 6.7.24 a stale pin exits 1, where
> it used to print a `note:` and exit 0 (checked 2026-12-21). Re-test each gate at a toolchain
> refresh rather than carrying the claim forward.

---

## Explicitly not planned

Restated so nobody re-proposes them:

- **Windows support** — the hosts are Linux and, since 1.7.0, macOS on Apple Silicon ([ADR 0018](../adr/0018-macos-is-a-host-target.md)). agnos is a build target. Other OSes are not.
- **GUI / TUI config editor** — editing a config file is fine.
- **Plugin system / dynamic segment loading** — breaks the static-binary story; segments are first-party.
- **Right-prompt animation, blink, stateful render** — the render is one-shot by design.
- **Multi-line prompts as the default** — configurable with `leader` and `trailer`; not the default.
- **External `git` fallback for `vcs`** — `sit` is the AGNOS-native VCS and the only backend ([ADR 0004](../adr/0004-vcs-probe-via-sit.md)).
- **Changing the canonical `[[X]]` config spelling to `[X]`** — single-bracket now *works* and is documented as accepted, but `[[X]]` stays canonical: every shipped theme and example uses it, and a churn of every user's config buys nothing.
