#!/usr/bin/env bash
# Fail unless `<dir>/cmdrs` is the binary CI tested, then write its SHA256SUMS beside it.
# Usage: scripts/release-assets.sh <dir> <sha256>
#
# The release publishes the CI job's binary, not a second build (audit 2026-11-06, SC-08).
# <sha256> must come from the CI job's output, never from inside the artifact. The job
# records it right after it compiles, before any gate runs. A checksum that travelled with
# the binary would only compare the artifact with itself, which is how two guards here
# failed before (audit 2026-08-26, A-03; audit 2026-11-06, SC-02).
#
# It does not run the binary: this job holds the write token. smoke.sh already checked that
# `--version` is VERSION, and the step before this one that VERSION is the tag.
#
# Exit: 0 when SHA256SUMS is written and holds, 1 anything else.
set -euo pipefail

fail() { echo "release-assets: $1" >&2; exit 1; }

[[ $# -eq 2 ]] || fail "usage: scripts/release-assets.sh <dir> <sha256>"
dir="$1"
digest="$2"

# An output that was never set arrives as an empty string.
[[ "$digest" =~ ^[0-9a-f]{64}$ ]] || fail "not a sha256 from the CI job: '$digest'"
[[ -d "$dir" ]] || fail "no such directory: $dir"

# Only the binary, so that nothing else can ride along.
found="$(cd "$dir" && find . -mindepth 1 | LC_ALL=C sort | tr '\n' ' ')"
[[ "$found" == "./cmdrs " ]] || fail "expected only cmdrs in the artifact, found: $found"
[[ -f "$dir/cmdrs" && ! -L "$dir/cmdrs" ]] || fail "cmdrs is not a regular file"

# Checked first and written after, so a SHA256SUMS that does not hold never exists.
cd "$dir"
line="$digest  cmdrs"
echo "$line" | sha256sum --check --strict || fail "this is not the binary CI tested"
echo "$line" > SHA256SUMS
echo "release-assets: OK, cmdrs is the binary CI tested ($digest)"
