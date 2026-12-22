#!/usr/bin/env bash
# Run the binary that ships. Usage: scripts/smoke.sh build/cmdrs
#
# The suite compiles src/ into a test binary and never runs src/main.cyr, and the bench
# gate times render_prompt in-process. So a binary that crashed on its first line, or
# stalled for 200 ms at startup, or had lost the sanitizer call in render_prompt, passed
# every gate (audit 2026-11-06, SC-03). This is the check on what users actually run.
#
# Runs on Linux and macOS, so it keeps to what bash 3.2 and both userlands have: no
# `timeout`, no `sed -i`, and tools from /bin where the two disagree.
#
# It needs `cyrius` on PATH, as the build does: the cyrius_env check asks the real one.
#
# SMOKE_BUDGET_US overrides the 5 ms cold-start budget. It takes the best of 21 runs,
# because a stall shows in every run and scheduler noise does not.
set -euo pipefail

bin="$(realpath "$1")"
budget_us="${SMOKE_BUDGET_US:-5000}"
fail() { echo "smoke: $1" >&2; exit 1; }
# within <seconds> <command...>: killed, and so non-zero, past the limit.
within() { perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }

want="cmdrs $(tr -d '[:space:]' < VERSION)"
[[ "$("$bin" --version)" == "$want" ]] || fail "--version is not '$want'"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work"

# Hostile project files, through the real render path. Neither is shaped like a pin, so
# neither renders (ADR 0015).
printf '3.11\033[31mX\033]0;t\007\302\001\233Y\n' > .python-version
printf '{"engines":{"node":">=18\033]0;t\007\302\001\233"}}' > package.json
printf '[[prompt]]\nsegments = ["python_env", "node_env"]\nright_segments = ["python_env"]\ntrailer = "> "\n' > .commandress
export HOME="$work"
# A config of the host's own must not decide a check that has no ~/.commandress.
unset VIRTUAL_ENV XDG_CONFIG_HOME

out="$("$bin")" || fail "non-zero exit"
[[ "$out" == *'> ' ]] || fail "the left prompt lost its trailer"
[[ "$out" != *'3.11'* ]] || fail "a hostile .python-version rendered"
[[ "$out" != *'>=18'* ]] || fail "a hostile package.json rendered"

printf '3.11\n' > .python-version
printf '{"engines":{"node":">=18"}}' > package.json
out="$("$bin")" || fail "non-zero exit"
[[ "$out" == *'3.11'* ]] || fail "python_env did not read .python-version"
[[ "$out" == *'>=18'* ]] || fail "node_env did not read package.json"

# Text with no shape rule goes through the sanitizer, so this is the check that the
# shipped binary calls it. The last part is the C1 pair that a dropped byte used to
# reassemble (audit 2026-11-06, T-03).
export VIRTUAL_ENV=$'/venvs/3.11\033[31mX\033]0;t\007\302\001\233Y'
out="$("$bin")" || fail "non-zero exit"
[[ "$out" == *'3.11'* ]] || fail "python_env lost VIRTUAL_ENV"
[[ "$out" != *$'\033]'* ]] || fail "OSC from VIRTUAL_ENV reached stdout"
[[ "$out" != *$'\a'* ]] || fail "BEL from VIRTUAL_ENV reached stdout"
[[ "$out" != *$'\033[31m'* ]] || fail "SGR from VIRTUAL_ENV reached stdout"
[[ "$out" != *$'\302\233'* ]] || fail "a C1 CSI from VIRTUAL_ENV reached stdout"

right="$("$bin" --side=right)" || fail "--side=right: non-zero exit"
[[ "$right" != *'> '* ]] || fail "--side=right painted the trailer"
[[ "$right" == *'3.11'* ]] || fail "--side=right lost its segment"

# A bidi override, and a U+FEFF that a dropped C0 would join from three bytes that each
# survive alone (1.7.3). Octal, because bash 3.2 has no \u.
export VIRTUAL_ENV=$'/venvs/3.11\342\200\256X\357\001\273\277Y'
out="$("$bin")" || fail "non-zero exit"
[[ "$out" == *'3.11X'* ]] || fail "python_env lost VIRTUAL_ENV"
[[ "$out" != *$'\342\200\256'* ]] || fail "a bidi override from VIRTUAL_ENV reached stdout"
[[ "$out" != *$'\357\273\277'* ]] || fail "a U+FEFF joined across a dropped byte reached stdout"
unset VIRTUAL_ENV

# A version probe must never see the repo. The stand-in `node` records where it ran and
# what it was given, in a project with no pin. ADR 0014.
# In a tree of their own, because the walks would find the hostile files above.
probes="$(mktemp -d)"
trap 'rm -rf "$work" "$probes"' EXIT
cd "$probes"
mkdir -p stub project probehome
printf '{}' > project/package.json
printf '#!/bin/sh\npwd > %s/probe-cwd\nenv > %s/probe-env\necho v26.1.0\n' "$probes" "$probes" > stub/node
chmod +x stub/node
printf '[[prompt]]\nsegments = ["node_env"]\ntrailer = ""\n' > probehome/.commandress
(cd project && HOME="$probes/probehome" PATH="$probes/stub:/usr/bin:/bin" "$bin" >/dev/null)
[[ ! -e probe-cwd ]] || fail "a probe ran with shellout off"
printf '[[prompt]]\nsegments = ["node_env"]\ntrailer = ""\n[[segments.node_env]]\nfg = "default"\nshellout = true\nbudget_ms = 1000\n' > probehome/.commandress
probed="$(cd project && HOME="$probes/probehome" PATH="$probes/stub:/usr/bin:/bin" "$bin")"
[[ "$probed" == '26.1.0' ]] || fail "the node probe rendered '$probed'"
[[ "$(cat probe-cwd)" == '/' ]] || fail "a probe ran in the repo, not in /"
if grep -q '^HOME=' probe-env; then fail "a probe was handed HOME"; fi

# The rustup home is the one thing a probe inherits, because rustup would otherwise look
# in the default one and create it. Only an absolute path means anything from `/`.
mkdir -p stub2 stub3
sed 's/^echo v26/echo v27/' stub/node > stub2/node
sed 's/^echo v26/echo v28/' stub/node > stub3/node
chmod +x stub2/node stub3/node
(cd project && RUSTUP_HOME=/custom/rustup HOME="$probes/probehome" PATH="$probes/stub2:/usr/bin:/bin" "$bin" >/dev/null)
grep -q '^RUSTUP_HOME=/custom/rustup$' probe-env || fail "a probe lost RUSTUP_HOME"
(cd project && RUSTUP_HOME=relative HOME="$probes/probehome" PATH="$probes/stub3:/usr/bin:/bin" "$bin" >/dev/null)
if grep -q '^RUSTUP_HOME=' probe-env; then fail "a probe was handed a relative RUSTUP_HOME"; fi

# What each segment asks, what stops it, and which budget it gets. A stand-in logs its
# name and arguments. A new directory is a new cache key, so each case runs for real.
tools() {
    mkdir -p "$1"
    printf '#!/bin/sh\n/bin/sleep %s\necho "python3 $*" >> %s/tools.log\necho "Python 3.12.1"\n' "$2" "$probes" > "$1/python3"
    printf '#!/bin/sh\n/bin/sleep %s\necho "node $*" >> %s/tools.log\necho v26.1.0\n' "$2" "$probes" > "$1/node"
    printf '#!/bin/sh\n/bin/sleep %s\necho "rustup $*" >> %s/tools.log\necho "stable-x86_64-unknown-linux-gnu (default)"\n' "$2" "$probes" > "$1/rustup"
    printf '#!/bin/sh\necho "rustc $*" >> %s/tools.log\necho "rustc 9.9.9"\n' "$probes" > "$1/rustc"
    chmod +x "$1"/*
}
budgets() {
    printf '[[prompt]]\nsegments = ["python_env", "node_env", "rustup_env"]\nseparator = " "\ntrailer = ""\n' > probehome/.commandress
    printf '[[segments.python_env]]\nfg = "default"\nshellout = true\nbudget_ms = %s\n' "$1" >> probehome/.commandress
    printf '[[segments.node_env]]\nfg = "default"\nshellout = true\nbudget_ms = %s\n' "$2" >> probehome/.commandress
    printf '[[segments.rustup_env]]\nfg = "default"\nshellout = true\nbudget_ms = %s\n' "$3" >> probehome/.commandress
}
render_in() { (cd "$1" && HOME="$probes/probehome" PATH="$2:/usr/bin:/bin" "$bin"); }

mkdir -p allthree pinned blankpins
touch allthree/pyproject.toml allthree/package.json allthree/Cargo.toml
cp allthree/* pinned/
cp allthree/* blankpins/
printf '3.9\n' > pinned/.python-version
printf '18\n' > pinned/.nvmrc
printf '1.80\n' > pinned/rust-toolchain
touch blankpins/.python-version blankpins/.nvmrc blankpins/rust-toolchain

budgets 1000 1000 1000
tools t1 0
rm -f tools.log
[[ "$(render_in allthree "$probes/t1")" == '3.12.1 26.1.0 stable' ]] || fail "the three probes rendered '$(render_in allthree "$probes/t1")'"
[[ "$(sort tools.log | tr '\n' ';')" == 'node --version;python3 --version;rustup show active-toolchain;' ]] \
    || fail "the probes ran: $(tr '\n' ';' < tools.log)"

# A directory named like the tool, in an earlier PATH entry, is not the tool.
mkdir -p shadow/python3 shadow/node shadow/rustup shadow/sit shadowed
tools t8 0
[[ "$(render_in allthree "$probes/shadow:$probes/t8")" == '3.12.1 26.1.0 stable' ]] || fail "a directory on PATH hid a tool"

tools t2 0
rm -f tools.log
[[ "$(render_in pinned "$probes/t2")" == '3.9 18 1.80' ]] || fail "a pin file lost to a probe"
[[ ! -e tools.log ]] || fail "a probe ran with a pin file there: $(tr '\n' ';' < tools.log)"

tools t3 0
rm -f tools.log
[[ -z "$(render_in blankpins "$probes/t3")" ]] || fail "an empty pin file let a probe answer"
[[ ! -e tools.log ]] || fail "a probe ran past an empty pin file: $(tr '\n' ';' < tools.log)"

# A tool slower than the small budgets and quicker than the large one: only the segment
# holding the large one can answer.
tools t4 0.2; budgets 1000 1 1
[[ "$(render_in allthree "$probes/t4")" == '3.12.1' ]] || fail "python_env did not get its own budget_ms"
tools t5 0.2; budgets 1 1000 1
[[ "$(render_in allthree "$probes/t5")" == '26.1.0' ]] || fail "node_env did not get its own budget_ms"
tools t6 0.2; budgets 1 1 1000
[[ "$(render_in allthree "$probes/t6")" == 'stable' ]] || fail "rustup_env did not get its own budget_ms"

# A bad budget_ms is reported whether or not the probe is on.
printf '[[prompt]]\nsegments = ["node_env"]\n[[segments.node_env]]\nbudget_ms = 5000\n' > probehome/.commandress
[[ "$(render_in allthree "$probes/t1" 2>&1 >/dev/null)" == *'budget_ms in [[segments.node_env]]'* ]] \
    || fail "a bad budget_ms was not reported with shellout off"

# A pin that is a symlink must keep its name, whatever the file holds. ADR 0015.
mkdir -p links/shared
touch links/package.json
printf 'hunter2\n' > token
printf '20\n' > links/shared/.nvmrc
printf '[[prompt]]\nsegments = ["node_env"]\ntrailer = ""\n[[segments.node_env]]\nfg = "default"\n' > probehome/.commandress
ln -s shared/.nvmrc links/.nvmrc
[[ "$(render_in links "$probes/t1")" == '20' ]] || fail "a pin linked under its own name was lost"
rm links/.nvmrc
ln -s ../token links/.nvmrc
[[ -z "$(render_in links "$probes/t1")" ]] || fail "a pin linked to another name was shown"
rm links/.nvmrc
# A one-word file, so the shape rule cannot be what stops it. On macOS it is only a
# dangling link, and `token` above is the check.
ln -s /proc/self/comm links/.nvmrc
[[ -z "$(render_in links "$probes/t1")" ]] || fail "a proc file reached the prompt"
rm links/.nvmrc

# ~/.commandress is the user's own, so a dotfile manager may link it from any name.
mv probehome/.commandress probehome/dotfile.cyml
ln -s dotfile.cyml probehome/.commandress
printf '20\n' > links/.nvmrc
[[ "$(render_in links "$probes/t1")" == '20' ]] || fail "a linked ~/.commandress was refused"
rm links/.nvmrc probehome/.commandress probehome/dotfile.cyml

# Every segment takes max_length, from its own slot. A long enough value for each.
mkdir -p capped
printf '3.12.1\n' > capped/.python-version
printf '20.11.1\n' > capped/.nvmrc
printf '1.79.0\n' > capped/rust-toolchain
printf '[package]\n' > capped/cyrius.cyml
printf '1.2.3\n' > capped/VERSION
printf '#!/bin/sh\nprintf "On branch feature\\nChanges not staged\\n"\n' > t1/sit
chmod +x t1/sit
for seg in exit vcs time hostname user cyrius_env python_env node_env rustup_env; do
    printf '[[prompt]]\nsegments = ["%s"]\ntrailer = ""\n[[segments.%s]]\nfg = "default"\nmax_length = 2\n' "$seg" "$seg" > probehome/.commandress
    # The stand-in is a new file, and macOS checks one on its first exec, which can take
    # longer than the 5 ms default. The budget is not what is being checked.
    if [[ "$seg" == vcs ]]; then printf 'budget_ms = 1000\n' >> probehome/.commandress; fi
    capped_out="$(cd capped && HOME="$probes/probehome" PATH="$probes/t1:/usr/bin:/bin" AGNOSHI_LAST_EXIT=127 "$bin")"
    [[ "$capped_out" == '..' ]] || fail "$seg did not take its own max_length: '$capped_out'"
done
printf '[[prompt]]\nsegments = ["vcs"]\ntrailer = ""\n[[segments.vcs]]\nfg = "default"\nmax_length = 6\nbudget_ms = 1000\n' > probehome/.commandress
[[ "$(render_in capped "$probes/t1")" == 'fe...*' ]] || fail "a cut lost the dirty marker"
[[ "$(render_in shadowed "$probes/shadow:$probes/t1")" == 'fe...*' ]] || fail "a directory on PATH hid sit"

# The default, on what a repo can reach: a branch name that would flood the screen.
mkdir -p t7 flood
printf '#!/bin/sh\nprintf "On branch %%08000d\\nnothing to commit, working tree clean\\n" 0\n' > t7/sit
chmod +x t7/sit
printf '[[prompt]]\nsegments = ["vcs"]\ntrailer = ""\n[[segments.vcs]]\nfg = "default"\nbudget_ms = 1000\n' > probehome/.commandress
flooded="$(render_in flood "$probes/t7")"
[[ "${#flooded}" == 128 ]] || fail "a long branch rendered ${#flooded} bytes, not the default 128"
[[ "$flooded" == *... ]] || fail "a cut branch did not end in dots"

# A VERSION the rule refuses stops the segment, as any pin does. Showing the toolchain
# there would present it as the project's version.
mkdir -p badversion
printf '[package]\n' > badversion/cyrius.cyml
printf '1:2.3\n' > badversion/VERSION
printf '#!/bin/sh\necho "cyrius $*" >> %s/tools.log\necho "cyrius 9.9.9"\n' "$probes" > t1/cyrius
chmod +x t1/cyrius
printf '[[prompt]]\nsegments = ["cyrius_env"]\ntrailer = ""\n[[segments.cyrius_env]]\nfg = "default"\n' > probehome/.commandress
rm -f tools.log
[[ -z "$(render_in badversion "$probes/t1")" ]] || fail "a refused VERSION fell through to the toolchain"
[[ ! -e tools.log ]] || fail "cyrius ran past a refused VERSION"
rm badversion/VERSION
# The real toolchain, so this also checks the parser on what `cyrius` really prints. The 5 ms
# default can be too short on a loaded runner, and 1.7.1's release gate failed that way, so
# the budget is raised: this is not the check on it. The next one is.
real_cyrius="$(command -v cyrius)" || fail "cyrius is not on PATH, and the cyrius_env check asks it"
toolchain="$(cd badversion && env -i "$real_cyrius" --version | sed -n '1s/^cyrius //p')" \
    || fail "cyrius --version failed"
[[ -n "$toolchain" ]] || fail "cyrius --version did not start with 'cyrius '"
printf 'budget_ms = 1000\n' >> probehome/.commandress
asked="$(render_in badversion "$(dirname "$real_cyrius")")"
[[ "$asked" == "$toolchain" ]] || fail "no VERSION at all must still ask the toolchain: '$asked', not '$toolchain'"

# A toolchain slower than the default budget, and quicker than the one set above.
mkdir -p slowcyrius
printf '#!/bin/sh\n/bin/sleep 0.2\necho "cyrius 9.9.9"\n' > slowcyrius/cyrius
chmod +x slowcyrius/cyrius
[[ "$(render_in badversion "$probes/slowcyrius")" == '9.9.9' ]] || fail "cyrius_env did not get its budget_ms"
sed '$d' probehome/.commandress > probehome/trimmed
mv probehome/trimmed probehome/.commandress
[[ -z "$(render_in badversion "$probes/slowcyrius")" ]] || fail "cyrius_env waited past its default budget"

# The clock must agree with `date`, through the binary, for each way of naming a zone. Run
# both twice so a minute ticking over between them is not a failure. ADR 0019.
printf '[[prompt]]\nsegments = ["time"]\ntrailer = ""\n[[segments.time]]\nfg = "default"\nformat = "%%Y-%%m-%%d %%H:%%M"\n' > probehome/.commandress
clock() { (cd capped && HOME="$probes/probehome" PATH="/usr/bin:/bin" TZ="$1" "$bin"); }
same_as_date() {
    local n
    for n in 1 2; do
        [[ "$(clock "$1")" == "$(TZ="$1" date '+%Y-%m-%d %H:%M')" ]] && return 0
    done
    return 1
}
# One zone from each hemisphere, for a zone file and for a string, so one of each pair is
# in DST whatever the date.
for zone in UTC Asia/Tokyo Asia/Kathmandu America/New_York Australia/Adelaide ':Europe/Paris' \
            'EST5EDT,M3.2.0,M11.1.0' 'AEST-10AEDT,M10.1.0,M4.1.0/3' \
            '<+0530>-5:30' 'UTC0' '' 'No/SuchZone'; do
    same_as_date "$zone" || fail "the clock disagrees with date for TZ='$zone'"
done
for n in 1 2; do
    unzoned="$(cd capped && env -u TZ HOME="$probes/probehome" PATH="/usr/bin:/bin" "$bin")"
    [[ "$unzoned" == "$(env -u TZ date '+%Y-%m-%d %H:%M')" ]] && break
    [[ "$n" == 1 ]] || fail "the clock disagrees with date with no TZ set"
done

# utc = true keeps the old clock, whatever the zone.
printf 'utc = true\n' >> probehome/.commandress
for n in 1 2; do
    [[ "$(clock Asia/Tokyo)" == "$(date -u '+%Y-%m-%d %H:%M')" ]] && break
    [[ "$n" == 1 ]] || fail "utc = true did not paint UTC"
done
sed '$d' probehome/.commandress > probehome/trimmed
mv probehome/trimmed probehome/.commandress

# TZ can name anything. A FIFO must not hang the prompt, and junk reads as UTC, as for date.
mkfifo tzfifo
printf 'TZif garbage' > tzjunk
hung=0
within 2 env HOME="$probes/probehome" PATH="/usr/bin:/bin" TZ="$probes/tzfifo" "$bin" >/dev/null || hung=1
[[ "$hung" == 0 ]] || fail "a FIFO in TZ hung the prompt"
same_as_date "$probes/tzjunk" || fail "a junk zone file did not read as date reads it"

# A well-formed zone file whose one type claims an offset no zone could have, 68 years
# east. It must read as UTC.
printf 'TZif\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\0\0\0\4' > tzhuge
printf '\177\377\377\377\0\0AAA\0' >> tzhuge
for n in 1 2; do
    [[ "$(clock "$probes/tzhuge")" == "$(date -u '+%Y-%m-%d %H:%M')" ]] && break
    [[ "$n" == 1 ]] || fail "an impossible offset moved the clock: '$(clock "$probes/tzhuge")'"
done

# The name must be the one the system gives, by a route that shares no code with ours.
printf '[[prompt]]\nsegments = ["hostname"]\ntrailer = ""\n[[segments.hostname]]\nfg = "default"\n' > probehome/.commandress
named="$(render_in capped "$probes/t1")"
[[ "$named" == "$(uname -n)" ]] || fail "hostname is '$named', but uname -n says '$(uname -n)'"

# `ulimit -f 0` raises SIGXFSZ on the first cache write, which used to kill the process
# (audit 2026-11-06, R-04). A new directory, so there is an entry to write.
mkdir -p limited
printf '[[prompt]]\nsegments = ["vcs"]\ntrailer = "> "\n' > probehome/.commandress
limited="$(ulimit -f 0; cd limited && HOME="$probes/probehome" PATH="/usr/bin:/bin" "$bin")" || fail "a file size limit of 0 killed the prompt"
[[ "$limited" == *'> ' ]] || fail "a file size limit of 0 cut the prompt short: '$limited'"

cd "$work"

[[ -z "$("$bin" --help 2>/dev/null)" ]] || fail "--help wrote to stdout"
"$bin" --no-such-flag >/dev/null 2>&1 || fail "a bad flag must not exit non-zero"

# `leader` opens the left prompt as written. The right prompt has none, and the field is
# known, so nothing reaches stderr.
printf '[[prompt]]\nsegments = ["exit"]\nright_segments = ["exit"]\nleader = "\\n"\ntrailer = "\\n> "\n[[segments.exit]]\nfg = "default"\nhide_zero = false\n' > .commandress
got="$(AGNOSHI_LAST_EXIT=3 "$bin" 2>&1)"
[[ "$got" == $'\n[3]\n> ' ]] || fail "leader and trailer around one segment gave: $(printf '%q' "$got")"
got="$(AGNOSHI_LAST_EXIT=3 "$bin" --side=right 2>&1)"
[[ "$got" == '[3]' ]] || fail "the right prompt with a leader set gave: $(printf '%q' "$got")"

# A config saved with a UTF-8 BOM keeps its first table. It used to fall back to the
# defaults (audit 2026-11-06, known gaps).
printf '\357\273\277[[prompt]]\nsegments = ["exit"]\ntrailer = "B> "\n[[segments.exit]]\nfg = "default"\nhide_zero = false\n' > .commandress
got="$(AGNOSHI_LAST_EXIT=0 "$bin" 2>&1)"
[[ "$got" == '[0]B> ' ]] || fail "a config with a BOM gave: $(printf '%q' "$got")"

# Where the config comes from (ADR 0020). Each file names itself in its trailer. The repo
# holds one too, where a relative $XDG_CONFIG_HOME would find it.
mkdir -p where/home/.config/commandress where/xdg/commandress where/repo/cfg/commandress
says() { printf '[[prompt]]\nsegments = ["exit"]\ntrailer = "%s"\n' "$1"; }
says DEFAULT > where/home/.config/commandress/config.cyml
says XDG > where/xdg/commandress/config.cyml
says REPO > where/repo/cfg/commandress/config.cyml
from() { (cd where/repo && env -u XDG_CONFIG_HOME HOME="$work/where/home" "$@" "$bin" 2>&1); }
[[ "$(from)" == DEFAULT ]] || fail "~/.config is not the XDG default: '$(from)'"
[[ "$(from XDG_CONFIG_HOME="$work/where/xdg")" == XDG ]] || fail "XDG_CONFIG_HOME was not read"
[[ "$(from XDG_CONFIG_HOME=)" == DEFAULT ]] || fail "an empty XDG_CONFIG_HOME did not mean unset"
for rel in cfg ./cfg ../repo/cfg; do
    [[ "$(from XDG_CONFIG_HOME="$rel")" == DEFAULT ]] || fail "XDG_CONFIG_HOME=$rel let a repo supply the config"
done
[[ "$(cd where/repo && env -u HOME XDG_CONFIG_HOME="$work/where/xdg" "$bin" 2>&1)" == XDG ]] || fail "XDG_CONFIG_HOME needed a HOME"
says OWN > where/home/.commandress
[[ "$(from XDG_CONFIG_HOME="$work/where/xdg")" == OWN ]] || fail "~/.commandress did not win"
: > where/home/.commandress
got="$(from XDG_CONFIG_HOME="$work/where/xdg")"
[[ "$got" != *XDG* && "$got" != *DEFAULT* ]] || fail "an empty ~/.commandress did not win: '$got'"

# A good flag after a bad one still counts, and the error stays on stderr (audit
# 2026-11-06, D-05). The left prompt has a trailer here and the right prompt does not.
printf '[[prompt]]\nsegments = ["exit"]\nright_segments = ["exit"]\ntrailer = "> "\nseparator = ""\n[[segments.exit]]\nhide_zero = false\n' > .commandress
[[ "$("$bin" --no-such-flag --side=right 2>/dev/null)" != *'> '* ]] || fail "--side=right after a bad flag was lost"
[[ "$("$bin" --no-such-flag --side=left 2>/dev/null)" == *'> ' ]] || fail "--side=left after a bad flag lost the trailer"
err="$("$bin" --no-such-flag --side=bogus 2>&1 >/dev/null)"
[[ "$err" == *'--no-such-flag'* ]] || fail "stderr does not name the first bad token: '$err'"

# argv reaches stderr through cmdit's escaper, which must stop a C1 control and keep a
# real name, whose last byte can be the same 0x9B (audit 2026-11-06, D-06).
err="$("$bin" $'--\302\23331m' 2>&1 >/dev/null)"
[[ "$err" != *$'\302\233'* ]] || fail "a C1 CSI in argv reached stderr"
[[ "$err" == *'--?31m'* ]] || fail "a C1 CSI in argv was not shown as one '?': '$err'"
err="$("$bin" $'--\304\233' 2>&1 >/dev/null)"
[[ "$err" == *$'\304\233'* ]] || fail "a real name lost a byte on stderr"

if [[ -n "${EPOCHREALTIME:-}" ]]; then
  best=999999999
  for _ in {1..21}; do
    start=$EPOCHREALTIME
    "$bin" >/dev/null
    end=$EPOCHREALTIME
    us=$(( ${end/./} - ${start/./} ))
    if (( us < best )); then best=$us; fi
  done
else
  # bash 3.2, which is what macOS ships, has no clock finer than a second.
  best="$(perl -MTime::HiRes=time -e '
    open(STDOUT, ">&", \*STDOUT); open(my $out, ">&", \*STDOUT); open(STDOUT, ">", "/dev/null");
    my $best = 999999999;
    for (1 .. 21) {
      my $start = time; system { $ARGV[0] } $ARGV[0]; my $us = int((time() - $start) * 1e6);
      die "the binary failed\n" if $?;
      $best = $us if $us < $best;
    }
    print $out $best;' "$bin")" || fail "could not time a cold start"
fi
(( best <= budget_us )) || fail "cold start ${best} us exceeds ${budget_us} us"

echo "smoke: OK (best cold start ${best} us of ${budget_us} us)"
