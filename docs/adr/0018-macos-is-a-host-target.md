# 0018 — macOS on Apple Silicon is a host target, through the stdlib's wrappers

**Status**: Accepted
**Date**: 2026-12-20

## Context

The roadmap listed every OS but Linux and agnos as not planned. But zsh is the default shell on macOS and the zsh adapter is first-party, so a Mac is a place people run this. At 1.6.0 it did not build there, for two separate reasons:

- **It did not compile.** Seven uses of `SYS_ACCESS`, `SYS_READLINK`, `SYS_MKDIR` and `SYS_UNLINK`. Those constants exist for x86_64 Linux. On an arm64 target the stdlib offers only the wrappers, `sys_access` and so on.
- **Compiling was not enough.** With only those names fixed, `cmdrs` died on its default prompt with SIGSYS, because macOS has no `getcwd` syscall. With that fixed it ran and was quietly wrong. It ignored `~/.commandress`, kept no cache, and never showed `vcs`, because `struct stat` offsets and open flags were written as x86_64 Linux numbers, and the shellout watchdog was epoll.

The second group is the reason this is a decision and not a build fix. The cache directory's owner and mode checks (audit F-3, A-11) and `O_NOFOLLOW` (F-4) are security checks, and a wrong offset does not fail loudly.

## Decision

**macOS on Apple Silicon is a supported host, held to the same suite, scripts and security rules as Linux. Whatever differs between hosts is named through the stdlib, never numbered, and a target guard is used only where the two systems have no common call.**

- **Wrappers, not raw syscalls**, in `src/` and in the tests: `sys_access`, `sys_mkdir`, `sys_unlink`, `sys_rename`, `sys_getcwd`, `sys_nanosleep`, and `sys_uname` on Linux and agnos.
- **`STAT_*` and `O_*`, not literals.** On macOS `st_mode` is 16 bits at offset 4, `st_uid` is at 16, and `O_NOFOLLOW` is 0x100.
- **One watchdog for both.** `shellout_capture` waits with the stdlib's `fd_wait_ready`, one `poll(2)`, on Linux as well. Two event loops would mean the hang fixes in [architecture 002](../architecture/002-shellout-watchdog.md) had to be right twice.
- **The name rule of [ADR 0015](0015-pins-keep-their-name-and-shape.md) asks the kernel on both.** Linux answers through `/proc/self/fd/<n>`. macOS has no `/proc`, and `fcntl(F_GETPATH)` is the same question about the same open file. No answer refuses, on both.
- **Guards remain for five things**: that lookup, the host name, because the stdlib's macOS `sys_uname` cuts it at 64 characters and a Mac's can be longer, so `hostname` reads `kern.hostname` itself, the errno for a refused symlink (`ELOOP` is 62 on macOS and 40 on Linux), the reap nap, because the stdlib's macOS `sys_nanosleep` rounds 100 µs down to nothing, and the cache bodies, which are now not compiled on agnos at all.
- **CI runs a macOS job** with the suite, the smoke test, the adapter check and the bench gate. `release.yml` calls `ci.yml`, so a release needs it to pass.
- **No macOS binary is published.** A downloaded binary that is not signed with a Developer ID and notarized is blocked by Gatekeeper. Building from source is the supported route.

**Not covered**: Intel Macs. Nothing here is known to stop them, and nothing has been run on one.

## Consequences

- **Positive** — `cmdrs` works on macOS, every segment included, and its security checks are the same checks. Broken copies of the tree, each undoing one of the owner offset, the mtime offset, the mode offset, the cache's `O_NOFOLLOW`, the errno, the name rule, the SIGXFSZ guard and the whole host name, all fail the suite or the smoke test on macOS.
- **Positive** — The source no longer assumes x86_64, so arm64 Linux is closer. It has not been tried.
- **Negative** — Linux changed too: epoll became poll, and raw calls became wrappers. The contract of `shellout_capture` is unchanged.
- **Negative** — A change to `src/` cannot be fully checked on a Mac. The macOS `cyrius` emits Mach-O only, so the Linux and agnos builds need a Linux host or CI.
- **Negative** — macOS checks an executable the first time it runs, which took about 90 ms for a new script. The 5 ms `vcs` budget kills that first run, so after `sit` is installed or updated the first three or four prompts show no branch. Raising the default would make every prompt outside a repo slower to fix something that happens once.
- **Negative** — "Static binary" has an exception. A Mach-O program must link `libSystem`, which every Mac has. There is still nothing to install.
- **Neutral** — `user` normally comes from `$USER` on macOS, because login accounts are in Directory Services and `/etc/passwd` holds only system ones.
- **Neutral** — Two tests do less than they did. On macOS the `RLIMIT_FSIZE` one is skipped, because `setrlimit` cannot be reached there, and `scripts/smoke.sh` now checks the same thing with `ulimit -f 0` on both. The stop-and-continue one passes without reaching the `EINTR` retry on either system, because neither interrupts `poll` for that. Linux did interrupt `epoll_wait`.

## Alternatives considered

- **Fix only the compile errors.** The result crashed, and one step further it ran with its config ignored and its cache off. A port judged by whether it builds would have shipped that.
- **A macOS copy of each file.** The differences are a few lines each. Copies of `cache.cyr` would drift, and that file is mostly security checks.
- **Keep epoll on Linux and add kqueue or poll for macOS.** It leaves Linux untouched, and doubles the code where this repo has had three separate hangs.
- **Walk the link chain with `readlink`, as on agnos** ([ADR 0017](0017-agnos-working-directory.md)). It works, but it checks names before the open. `F_GETPATH` asks about the file already open, so there is nothing to race.
- **A longer default `vcs` budget on macOS.** Measured with a native stand-in for `sit`: 60 of 60 renders at 5 ms, 8, 10, 15 and 20 ms alike once it had run before. The budget is not the problem.
