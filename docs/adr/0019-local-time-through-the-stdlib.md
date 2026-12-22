# 0019 — The clock's zone code is the stdlib's `chrono_tz`

**Status**: Accepted
**Date**: 2026-12-21

## Context

[ADR 0016](0016-local-time-through-darshini.md) made the `time` segment show local time and took the zone code from
darshini's `src/tz.cyr`, pinned as a source dep. It named the Cyrius stdlib as that code's natural long-term home, and
said moving there "would change only an include".

cyrius 6.7.23 added `lib/chrono_tz.cyr`, opt-in beside `lib/chrono.cyr`, and the 6.7.24 pin already vendors it. It reads
the zone as glibc does: `TZ` unset is `/etc/localtime`, empty is UTC, a leading `:` is dropped, then a TZif file (a path,
or a name under `$TZDIR` or `/usr/share/zoneinfo`), then a POSIX string, and anything else is UTC. It opens only a regular
file of 1 to 65,536 bytes, non-blocking. Its release checked 610 zones on Linux, 947,099 instants, against glibc with no
difference, and ran 120,000 hostile inputs through a fuzzer. Its tests run on the stdlib's cross-OS hosts.

Keeping darshini meant pinning a file from a binary, and vendoring its dep `lib/darshana.cyr`, 109 KB that nothing
includes. The stack would also carry two zone readers where one would do.

## Decision

**The `time` segment keeps ADR 0016's local time, and takes the zone from the stdlib's `chrono_tz`. `[deps.darshini]` is
gone, and so is `lib/darshana.cyr`.**

- `chrono_tz` is declared in `[deps].stdlib`. `src/main.cyr` and the suite include it in place of `lib/darshini_tz.cyr`.
- `time_render` calls `tz_offset_at(tz_load(), t, &o)` and reads the first of its three words, the offset. `tz_load`
  answers 0 for UTC, which `tz_offset_at` takes, so a host with no zone data needs no `#ifdef`.
- ADR 0016's rules stand, unchanged:
  - local by default, chosen as `date` chooses it;
  - `utc = true` skips the read;
  - `time_shift` treats an offset past 26 hours, or a result before 1970, as UTC;
  - with no `%Z`, the abbreviation `tz_offset_at` writes never reaches the prompt.

## Consequences

- **Positive** — One zone reader for the stack, tested where the stdlib is tested. One source dep, one lock pin and 109 KB
  of vendored source that nothing used are gone.
- **Positive** — Nothing users can see changed. Through the shipped binary, all 1,795 zone files on the Linux host match
  `date` and 1.7.1. So do 37 strings: POSIX rules, edge offsets, `/dev/null`, `/etc/passwd`, a directory and a missing
  file. The four that differ from `date` differed the same way under darshini: a rule with trailing text, a rule with no
  end date, `EST5,` and `EST5EDT ` read as UTC. Every zone check in `scripts/smoke.sh` passes, the FIFO, junk-file and
  impossible-offset ones included.
- **Positive** — `time_render` (local) is 14.0 µs where it was 16.4 µs, at equal path depth. Cold starts with a
  `time`-only config are 540 and 546 µs against 559 and 561 µs, by interleaved medians of 1,500 runs.
- **Negative** — The binary grows by 4,144 B on x86_64 (159,592 → 163,736 B) and 4,128 B for agnos. Size is not a
  budgeted metric ([ADR 0010](0010-dead-code-elimination-on-every-build.md)).
- **Neutral** — `$TZDIR` now names the directory a zone name is looked up in, as it does for `date`. It reaches nothing
  that `TZ` could not already name as an absolute path.
- **Neutral** — On agnos `chrono_tz` takes a POSIX string from `TZ`, else UTC. agnos has no zone database, so ADR 0016's
  "agnos shows UTC" still holds, but a `TZ` that names a TZif file there now reads as UTC. The agnos boot check does not
  exercise the clock.
- **Neutral** — A set-id process ignores `TZ` and `TZDIR` in `chrono_tz`. `cmdrs` is not one.
- **Neutral** — Not yet run on macOS. CI's macOS job runs the suite and the smoke test's zone checks there.

## Alternatives considered

- **Keep darshini.** Nothing broke. But it pins a binary's file and vendors an unused dep, and it leaves the stack two
  zone readers once the stdlib has one.
- **bayan's `bayan_tz`.** darshini's file moved into bayan at 1.11.2 as `dist/bayan-tz.cyr`, keeping `tz_init` and
  `tz_offset` for this repo, and commandress already pins bayan. It would need the bayan move to 1.11.7 first, which
  carries its own behaviour change (roadmap 1.7.3). It would also keep a reader the stdlib has since replaced: cyrius's
  notes on `chrono_tz` list what `bayan_tz` lacked, an abbreviation, local-to-epoch and a Windows zone, and that it read
  every zone file as UTC on cx.
- **Wait for a later toolchain.** The module is in the pinned 6.7.24 snapshot already, so there was nothing to wait for.
