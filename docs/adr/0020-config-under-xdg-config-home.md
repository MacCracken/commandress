# 0020 — With no `~/.commandress`, the config is read from `$XDG_CONFIG_HOME`

**Status**: Accepted
**Date**: 2026-12-21

## Context

[ADR 0003](0003-config-format.md) planned `$XDG_CONFIG_HOME` as a second place to look, and
[ADR 0006](0006-config-path-rename.md) put it off when it settled on `~/.commandress`. It has been open since. People
who keep their dotfiles under `~/.config` have had to add one more file to their home directory for this program.

[ADR 0007](0007-schema-freeze.md) froze `$HOME/.commandress` as the config's path. So anything added has to leave
every setup that has that file exactly as it is.

Three things were open: what the file is called, which one wins, and what an unset or odd `$XDG_CONFIG_HOME` means.

## Decision

**`cmdrs` reads one config file, the first of these that applies:**

1. `$HOME/.commandress`, if it exists.
2. `$XDG_CONFIG_HOME/commandress/config.cyml`, if that variable is an absolute path.
3. `$HOME/.config/commandress/config.cyml`, if it is unset, empty or relative.

`config_path` in `src/config.cyr` decides, and `main` passes it both variables. The user chose the precedence,
2026-12-21.

- **`~/.commandress` wins outright.** If it exists, the other file is not looked at, whatever is in it: an empty one
  means the defaults, and an unreadable one gives the defaults as it did before. Nothing is merged. A link counts as
  what it leads to, so a dangling `~/.commandress` is not one.
- **A relative `$XDG_CONFIG_HOME` is ignored.** The specification says so, and here it is a security rule. It would
  resolve against the working directory, so a repository the user only `cd`s into could supply the config: the
  segments, the text of the prompt, and which tools are asked. A relative `$HOME` gets no `.config` path either.
- **`~/.config` is used when the variable is unset**, which is the specification's default. Most people never set it,
  so without this the feature would do nothing for them.
- **The name is `commandress/config.cyml`.** ADR 0006 dropped the extension because dotfiles in a home directory do
  not carry one. Files under `~/.config` do, and a directory leaves room beside the config.

## Consequences

- **Positive** — A config can live under `~/.config` with the rest of a user's dotfiles.
- **Positive** — Nobody with a `~/.commandress` sees any change. That is most of what ADR 0007's freeze is for.
- **Neutral** — `cmdrs` reads one more environment variable. Like `$HOME`, it is the user's own, and it only names a
  file that then goes through the same reader: a regular file, 64 KB at most.
- **Neutral** — One more `access(2)` on each redraw, to see whether `~/.commandress` is there. Cold starts are flat: 504
  and 545 µs with no config against 513 and 553 µs, by interleaved medians of 1,500 runs.
- **Negative** — Two places to look when a prompt is not what was expected. Someone who has both files and edits the
  XDG one sees nothing change, and nothing says why. A warning would repeat on every redraw for a setup that is
  allowed, so it is documented instead, and `cmdrs --help` names both.

## Alternatives considered

- **`$XDG_CONFIG_HOME` first.** What many programs do. Someone with a `~/.commandress` and a stray file under
  `~/.config` would find their prompt changed by an upgrade, on a path that was promised not to move.
- **Merge the two.** Then every field needs a rule for which file it came from, and a prompt cannot be explained by
  reading one file.
- **`$XDG_CONFIG_HOME/commandress`, a plain file**, after `~/.commandress`. It takes the name a directory would need.
- **`$XDG_CONFIG_HOME/commandress.cyml`**, as ADR 0003 first had it. It works, and leaves nowhere to put a second file.
- **Read it only when the variable is set.** Simpler, and useless to most people, for whom it is unset.
- **A `--config=<path>` flag**, which ADR 0007 reserves. A different feature: the adapters would have to pass it.
