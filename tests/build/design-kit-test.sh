#!/bin/bash
# design-kit-test.sh: the Nuke design kit (branding/design-kit.md, NUKE-020).
#   * tokens.json has the brand colours of branding/README.md and the contrast
#     each token asks for, and the files derived from it are current;
#   * Reactor Cyan, the logo's colour, is nowhere in the kit;
#   * apps on the kit have no colour literals of their own;
#   * links are opened by the kit's Links, which lets only https: and mailto: pass.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
KIT=$ROOT/applications/nuke-ui
APPS=()      # every app that uses Nuke.Ui
for app in weather welcome system-monitor settings calendar screenshot clock notes update-notifier; do APPS+=("$ROOT/applications/$app"); done
CYAN='#?22D3EE|34, ?211, ?238'

found() {  # found REGEX PATH... -> prints matches; 0 if any, 1 if none
  local rc=0
  grep -rnIiE -- "$@" || rc=$?
  (( rc <= 1 )) || { echo "design-kit-test: grep failed on: ${*:2}" >&2; exit 1; }
  return $rc
}
fail() { echo "design-kit-test: $*" >&2; exit 1; }

python3 -I "$KIT/make-tokens.py" --check
if found "$CYAN" "$KIT" "$ROOT/branding/design-kit.md"; then fail "Reactor Cyan in the design kit"; fi
LITERAL='#[0-9A-F]{8}\b|#[0-9A-F]{6}\b|"#[0-9A-F]{3,4}"'
for app in "${APPS[@]}"; do
  if found "$LITERAL" "$app"; then fail "colour literals in ${app#"$ROOT"/}: use Theme tokens"; fi
done
OPEN='openUrlExternally'
if found "$OPEN" "$ROOT/applications"; then fail "a link is opened without a check: use Links.open()"; fi

# Negative tests: the searches must find what they look for.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo 'color: "#22d3ee"' > "$tmp/Bad.qml"
found "$CYAN" "$tmp" >/dev/null || fail "negative test: Reactor Cyan not found"
found "$LITERAL" "$tmp" >/dev/null || fail "negative test: colour literal not found"
echo 'onLinkActivated: link => Qt.openUrlExternally(link)' > "$tmp/Link.qml"
found "$OPEN" "$tmp" >/dev/null || fail "negative test: unchecked link not found"
echo "design-kit-test: tokens current, no Reactor Cyan, no colour literals in ${#APPS[@]} app(s), no unchecked links, negative tests fail as intended"
