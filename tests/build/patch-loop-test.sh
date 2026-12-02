#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../build/scripts/lib/patches.sh"

die() { echo "$*" >&2; exit 1; }
patch() {
  [[ $# == 3 && $1 == -Np1 && $2 == -i && $3 != */bad.patch ]] || return 1
  printf '%s\n' "${3##*/}" >> "$tmp/applied"
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/good patches" "$tmp/empty" "$tmp/bad" "$tmp/invalid"
printf 'patch\n' > "$tmp/good patches/01.patch"
printf 'patch\n' > "$tmp/good patches/02.patch"
printf 'patch\n' > "$tmp/bad/bad.patch"
touch "$tmp/invalid/empty.patch"

expect_failure() {
  local expected=$1 output
  shift
  if output=$(apply_patch_dir "$@" 2>&1); then
    die "unexpected success for $*"
  fi
  [[ $output == *"$expected"* ]] || die "unexpected error for $*: $output"
}

shopt -u nullglob
apply_patch_dir "$tmp/good patches" 2
[[ $(<"$tmp/applied") == $'01.patch\n02.patch' ]] || die "expected both patches in order"
if shopt -q nullglob; then die "nullglob was left enabled"; fi
expect_failure "no patches found in $tmp/missing (expected at least 1)" "$tmp/missing"
shopt -s nullglob
expect_failure "no patches found in $tmp/missing (expected at least 1)" "$tmp/missing"
expect_failure "no patches found in $tmp/empty (expected at least 1)" "$tmp/empty"
expect_failure "no patches found in $tmp/good patches (expected at least 3)" "$tmp/good patches" 3
expect_failure "failed to apply patch: $tmp/bad/bad.patch" "$tmp/bad"
expect_failure "patch is not a regular non-empty file: $tmp/invalid/empty.patch" "$tmp/invalid"

echo "patch loop tests passed"
