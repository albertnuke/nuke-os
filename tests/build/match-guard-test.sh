#!/bin/bash
# The build's grep guards (lib/guards.sh require_matches, used by finalize.sh
# for panel.conf launchers and 97-installer.sh for the Calamares slides) must
# fail loudly when their pattern finds nothing (SENTINEL S2, NUKE-016).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$here/../..
die() { echo "$*" >&2; exit 1; }
source "$root/build/scripts/lib/guards.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The two patterns exactly as the build scripts pass them.
panel_re=$(grep -o "require_matches /etc/xdg/lxqt/panel.conf '[^']*'" "$root/build/scripts/nuke/finalize.sh" | cut -d"'" -f2)
slide_re=$(grep -o "require_matches /etc/calamares/branding/nuke/branding.desc '[^']*'" "$root/build/scripts/blfs/97-installer.sh" | cut -d"'" -f2)
[[ -n $panel_re && -n $slide_re ]] || die "guard calls not found in finalize.sh / 97-installer.sh"

# Run the guard the way a build step does: a fresh shell with errexit on and
# the assignment form. (A new process, because a caller's `if`/`||` would
# switch errexit off in every subshell under it.)
run_guard() {
  bash -c 'set -euo pipefail; die() { echo "$*" >&2; exit 1; }; source "$1"
           out=$(require_matches "$2" "$3"); printf "%s\n" "$out"' _ "$root/build/scripts/lib/guards.sh" "$1" "$2"
}
expect_failure() {
  local expected=$1 output
  shift
  if output=$(run_guard "$@" 2>&1); then die "unexpected success for $*"; fi
  [[ $output == *"$expected"* ]] || die "unexpected error for $*: $output"
}

# Zero matches: fails, and the message names the pattern and the file.
printf '[quicklaunch]\napps\\size=0\n' > "$tmp/panel.conf"
expect_failure "no match for '$panel_re' in $tmp/panel.conf" "$tmp/panel.conf" "$panel_re"
printf '[slideshow]\n' > "$tmp/branding.desc"
expect_failure "no match for '$slide_re' in $tmp/branding.desc" "$tmp/branding.desc" "$slide_re"
# Missing file: fails too (grep exit 2).
expect_failure "cannot search $tmp/missing" "$tmp/missing" "$slide_re"
# The old form passed silently here; document why the guard exists.
( set -e; n=0; for l in $(grep -E "$panel_re" "$tmp/panel.conf" | cut -d= -f2-); do n=1; done; (( n == 0 )) ) ||
  die "expected the old for-loop form to pass silently on zero matches"

# Today's inputs pass, with the expected number of entries.
for want in panel.conf:13 panel-new-accounts.conf:15; do
  launchers=$(run_guard "$root/branding/lxqt/${want%:*}" "$panel_re")
  n=$(wc -l <<< "$launchers")
  (( n == ${want#*:} )) || die "expected ${want#*:} launchers in ${want%:*}, got $n"
  for l in $launchers; do [[ ${l#*=} == /usr/share/applications/*.desktop ]] || die "bad launcher line $l"; done
done
slides=$(run_guard "$root/branding/installer/branding/branding.desc" "$slide_re")
(( $(sort -u <<< "$slides" | wc -l) >= 1 )) || die "expected slides in branding.desc"

echo "match guard tests passed ($n launchers, $(sort -u <<< "$slides" | wc -l) slides)"
