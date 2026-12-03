#!/bin/bash
# Build-time guards. Sourced by lib/common.sh.

# require_matches FILE ERE: print every match of grep -oE ERE in FILE; die,
# naming the file and the pattern, when there is none or FILE is unreadable.
# Use it as an assignment, x=$(require_matches ...), so the failure stops the
# step; a bare `for x in $(grep ...)` loops zero times and passes silently.
require_matches() {
  local file=$1 pattern=$2 out rc=0
  out=$(grep -oE -- "$pattern" "$file") || rc=$?
  (( rc != 1 )) || die "no match for '$pattern' in $file"
  (( rc == 0 )) || die "cannot search $file for '$pattern' (grep exit $rc)"
  printf '%s\n' "$out"
}
