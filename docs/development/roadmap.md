# commandress — Roadmap

What is left to do, and nothing else. What shipped is in [`CHANGELOG.md`](../../CHANGELOG.md), what is true now is in
[`state.md`](state.md), and what this project will not do is in the [README](../../README.md#what-it-is-not).

If you defer something in the source, an ADR or an audit, add it here in the same change, with a link to the line that
defers it. The public API is frozen ([ADR 0007](../adr/0007-schema-freeze.md)), so anything added has to be additive or
take that ADR's deprecation path.

## Ready to do here

### `cmdrs` shows agnoshi's mode

agnoshi has a mode, `auto`, `assist`, `human` or `strict`, that says how much it may do without asking. Its own prompt always
shows it. When `cmdrs` prints the prompt it has to, from `$AGNOSHI_MODE` (the user's ruling, 2026-12-21; point 2 of the
contract in [`adapters/agnoshi.sh`](../../adapters/agnoshi.sh)). agnoshi's half waits for the release that has this.

To settle when it is built: a new `mode` segment only shows where a config lists it, and no config or theme does yet. So
someone could turn `cmdrs` on and stop seeing the mode. Drawing it first whenever the variable is set and the config does
not place it would close that.

## Waiting on another project

Each needs something this repository cannot do, so none has a release. Check the gate before repeating it: several here
had closed without anyone noticing.

### agnoshi uses `cmdrs` as its prompt

**Waits on**: agnoshi running `$AGNOSHI_PROMPT_CMD` for each prompt, by the contract in
[`adapters/agnoshi.sh`](../../adapters/agnoshi.sh). Filed in agnoshi on 2026-12-21, as
`docs/development/issue/2026-12-21-run-agnoshi-prompt-cmd-for-commandress.md`, which says what 2.2.0 lacks. It waits in turn
for the mode, above.

The rest of this side is done: the cwd-based segments render on agnos since 1.6.0
([ADR 0017](../adr/0017-agnos-working-directory.md)).

### `vcs` shows ahead/behind counts, and the commit of a detached HEAD

**Waits on**: `sit status` printing them. Filed in sit on 2026-12-21, as
`docs/development/issues/2026-12-21-sit-status-ahead-behind-and-detached-commit.md` and under *On request* on its
roadmap. Until then a detached HEAD shows as `(detached)`, which is what `sit` 1.13.5 prints. Deferred by
[ADR 0004](../adr/0004-vcs-probe-via-sit.md).

### A macOS release binary

**Waits on**: a Developer ID certificate and notarization, without which Gatekeeper blocks the download. Building from
source works. Deferred by [ADR 0018](../adr/0018-macos-is-a-host-target.md).
