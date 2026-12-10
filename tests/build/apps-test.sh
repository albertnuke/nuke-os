#!/bin/bash
# apps-test.sh — the Nuke apps fit together without building anything: every app
# on the kit has a build step and the other way round; its desktop file is valid,
# runs the installed program and names an icon of the Nuke theme; the shortcuts
# Nuke Settings lists are in labwc's rc.xml; QTerminal's desktop file becomes
# Nuke Terminal; the spelling dictionaries are installed before FeatherPad.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
H=$ROOT/build/scripts/blfs/98-apps.sh
die() { echo "apps-test: $*" >&2; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

for s in "$H" "$ROOT/build/scripts/blfs/95-branding.sh"; do bash -n "$s"; done

# Apps on the kit: a CMakeLists.txt with a QML module Nuke.<Name>.
n=0
for c in "$ROOT"/applications/*/CMakeLists.txt; do
  d=$(basename "$(dirname "$c")")
  [[ $d != nuke-ui ]] && grep -q 'URI Nuke\.' "$c" || continue
  n=$((n+1)); f=$ROOT/applications/$d/nuke-$d.desktop
  grep -Eq "^  ?nuke_app $d\$|\{ nuke_app $d; \}" "$H" || die "98-apps.sh does not build applications/$d"
  grep -Eq "^step blfs\.nuke-$d +b_nuke-$d +/usr/bin/nuke-$d( |\$)" "$H" || die "98-apps.sh has no step for nuke-$d"
  [[ -f $f ]] || die "$f is missing"
  grep -Eqx "Exec=nuke-$d( %[fFuU])?" "$f" || die "$f does not run nuke-$d"
  icon=$(sed -n 's/^Icon=//p' "$f" | head -1)
  [[ $icon == nukeos || -e $ROOT/branding/icons/Nuke/scalable/apps/$icon.svg ]] || die "icon $icon of $d is not in the Nuke theme"
  [[ -f $ROOT/applications/$d/README.md ]] || die "applications/$d has no README.md"
done
(( n >= 4 )) || die "only $n apps found"
for d in $(grep -oE 'nuke_app [a-z-]+' "$H" | cut -d' ' -f2 | sort -u); do
  [[ -f $ROOT/applications/$d/CMakeLists.txt ]] || die "98-apps.sh builds applications/$d, which does not exist"
done
# nuke-ui comes before every app that needs it.
ui=$(grep -n '^step blfs.nuke-ui ' "$H" | cut -d: -f1)
while IFS=: read -r line step; do
  s=${step#step blfs.nuke-}; s=${s%% *}
  ! grep -Eq "nuke_app $s(;|\$)" "$H" || (( line > ui )) || die "nuke-$s is built before nuke-ui"
done < <(grep -n '^step blfs.nuke-' "$H")

# Desktop files, where the validator is installed.
if command -v desktop-file-validate >/dev/null; then
  desktop-file-validate --no-hints "$ROOT"/applications/*/*.desktop "$ROOT"/configuration/rootfs/usr/share/applications/*.desktop
else
  echo "apps-test: desktop-file-validate not found, desktop files not validated" >&2
fi

# Shortcuts: "Super+E" in Settings is key="W-e" in rc.xml.
k=0
for key in $(grep -oE 'keys: "[^"]+"' "$ROOT/applications/settings/qml/KeyboardPage.qml" | cut -d'"' -f2); do
  case $key in Super) lab=Super_L ;; *) lab=$(sed -e 's/Super+/W-/; s/Ctrl+/C-/; s/Alt+/A-/; s/Shift+/S-/' <<< "$key") ;; esac
  grep -qi "<keybind key=\"$lab\"" "$ROOT/branding/labwc/rc.xml" || die "Settings lists $key, rc.xml has no $lab"
  k=$((k+1))
done
(( k >= 10 )) || die "only $k shortcuts found"

# Nuke Terminal: the main group is renamed, the action is not.
printf '%s\n' '[Desktop Entry]' 'Icon=utilities-terminal' 'Name=QTerminal' 'Name[de]=QTerminal' \
  '[Desktop Action Dropdown]' 'Icon=utilities-terminal' 'Name=Drop-down terminal' 'Name[de]=Aufklapp-Terminal' > "$tmp/q.desktop"
sed -i -f "$ROOT/branding/qterminal/nuke-terminal.sed" "$tmp/q.desktop"
[[ $(cat "$tmp/q.desktop") == "$(printf '%s\n' '[Desktop Entry]' 'Icon=nuke-terminal' 'Name=Nuke Terminal' \
  '[Desktop Action Dropdown]' 'Icon=utilities-terminal' 'Name=Drop-down terminal' 'Name[de]=Aufklapp-Terminal')" ]] ||
  die "nuke-terminal.sed: unexpected result"

# Layouts: the dock that existing accounts fall back to (/etc/xdg) is that of 0.3.0;
# the one for new accounts differs only in its width, favourites and launchers.
X=$ROOT/branding/lxqt
[[ $(grep -c '^apps' "$X/panel.conf") == 6 ]] && grep -qx 'width=760' "$X/panel.conf" ||
  die "panel.conf changed: a new layout belongs in panel-new-accounts.conf (applications/settings/README.md)"
cmp -s <(grep -Ev '^(width=|favorites|apps)' "$X/panel.conf") <(grep -Ev '^(width=|favorites|apps)' "$X/panel-new-accounts.conf") ||
  die "panel.conf and panel-new-accounts.conf differ in more than the layout"
! grep -q 'BigIconSize\|SplitterPos' "$ROOT/build/scripts/blfs/95-branding.sh" || die "95-branding.sh changes the Files layout of existing accounts"
printf '%s\n' '    exec $COMPOSITOR -C $XDG_CONFIG_HOME/labwc -S lxqt-session' '    exec $COMPOSITOR -C x' | sed -f "$X/startlxqtwayland.sed" > "$tmp/start"
[[ $(wc -l < "$tmp/start") == 3 && $(head -1 "$tmp/start") == *'/usr/lib/nukeos/finish-layout-reset || true'* ]] || die "startlxqtwayland.sed: unexpected result"
sh -n "$ROOT/applications/settings/finish-layout-reset"

# Dictionaries: each has a step that checks for its files, before FeatherPad's,
# and the one FeatherPad starts with is among them.
fp=$(grep -n '^step blfs.featherpad ' "$H" | cut -d: -f1)
for l in en_CA en_US fr_CA; do
  line=$(grep -nE "^step blfs\.hunspell-${l%_*} .* /usr/share/hunspell/$l\.aff /usr/share/hunspell/$l\.dic( |\$)" "$H" | cut -d: -f1)
  [[ -n $line ]] || die "98-apps.sh has no step for the dictionary $l"
  (( line < fp )) || die "the dictionary $l is installed after FeatherPad"
done
dic=$(sed -n 's/^dictionaryPath=//p' "$ROOT/branding/featherpad/fp.conf")
grep -Eq "^step blfs\.hunspell-.* $dic( |\$)" "$H" || die "fp.conf names $dic, which no step installs"

# The notice that nuke-screenshot installs is the one in the protocol file.
S=$ROOT/applications/screenshot/protocol
want=$(sed -n '/<copyright>/,/<\/copyright>/{/copyright>/!p}' "$S/ext-foreign-toplevel-list-v1.xml" | sed 's/^ *//')
[[ $want == Copyright* && $(sed '1,/^$/d' "$S/LICENSE.ext-foreign-toplevel-list-v1") == "$want" ]] || die "screenshot: the licence text differs from the protocol file's"

echo "apps-test: $n apps with step, desktop file and icon; $k shortcuts match rc.xml; Nuke Terminal renamed; 3 dictionaries"
