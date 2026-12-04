#!/bin/bash
# tray-icons-test.sh: every icon name a tray/status program asks for
# (branding/icons/tray-icon-names.txt) is drawn by the Nuke icon theme as a
# status glyph (symbolic/status), not left to Papirus-Dark, and no status
# name is shadowed by an app tile of the same name (NUKE-016 pass 9; the
# grey network tile itself was nm-tray's bundled fallback, see
# branding/icons/README.md).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
T=$ROOT/branding/icons/Nuke
LIST=$ROOT/branding/icons/tray-icon-names.txt

check() {  # check THEME_DIR LIST -> prints problems, returns 1 if any
  local theme=$1 list=$2 bad=0 name
  while IFS=$'\t' read -r name _; do
    [[ -z $name || $name == \#* ]] && continue
    local f=$theme/symbolic/status/$name.svg
    if [[ ! -e $f ]]; then echo "missing: $name"; bad=1; continue; fi
    grep -q '<svg' "$f" || { echo "not an SVG: $name"; bad=1; }
    for d in "$theme"/scalable/*/; do
      [[ -e $d$name.svg ]] && { echo "shadowed by ${d#"$theme"/}$name.svg: $name"; bad=1; }
    done
  done < "$list"
  return $bad
}

[[ -f $LIST && -d $T/symbolic/status ]] || { echo "tray-icons-test: missing $LIST or $T" >&2; exit 1; }
n=$(grep -vc '^#' "$LIST")
check "$T" "$LIST" || { echo "tray-icons-test: FAIL" >&2; exit 1; }

# Negative test: a name the theme does not draw must fail.
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
printf 'nuke-tray-test-no-such-icon\tself-test\n' > "$tmp"
if check "$T" "$tmp" >/dev/null; then echo "tray-icons-test: negative test did not fail" >&2; exit 1; fi
echo "tray-icons-test: $n tray icon names drawn by Nuke (symbolic/status), negative test fails as intended"
