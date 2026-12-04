#!/bin/bash
# nuke-ion-extras.sh BRANDING_DIR — the "Ion" details (NUKE-016) that sit on
# top of the themes 95-branding.sh has just installed. Runs in the chroot
# from b_nuke-branding, after the labwc theme, the LXQt theme "nuke" and the
# Kvantum theme KvNuke are in place. Original work, MIT.
#   * labwc "Nuke": 10 px line glyphs for minimize/maximize/restore/close
#     (XBM, coloured by the themerc's *.image.color keys), and the red
#     close-button hover (close_hover-*.png from close_hover.svg);
#   * LXQt "nuke": the dock's running/active marks (nuke-panel.qss);
#   * Kvantum "KvNuke": Ion radii and colours for buttons, fields, lists,
#     tabs, progress bars, sliders, scroll bars (kvantum/kvnuke-ion.py).
set -euo pipefail
B=${1:?usage: nuke-ion-extras.sh BRANDING_DIR}

O=/usr/share/themes/Nuke/openbox-3
[[ -f $O/themerc ]] || { echo "nuke-ion-extras: $O/themerc missing" >&2; exit 1; }
install -v -m644 "$B"/labwc/Nuke/openbox-3/{iconify,max,max_toggled,close}.xbm $O/
# Close turns Flare Red under the pointer: labwc 0.20.3 takes a hover colour
# from no key, only from a close_hover image (PNG: our labwc has no SVG
# buttons). 30x26 = window.button.width/height in the themerc.
R=/usr/lib/nukeos/nuke-svg2png
for a in active inactive; do
  $R "$B/labwc/Nuke/openbox-3/close_hover.svg" "$O/close_hover-$a.png" 30 26
done

L=/usr/share/lxqt/themes/nuke
[[ -f $L/lxqt-panel.qss ]] || { echo "nuke-ion-extras: $L missing" >&2; exit 1; }
install -v -m644 "$B"/lxqt/nuke-dock-{running,active,rail,core}.svg $L/

K=/usr/share/Kvantum/KvNuke
python3 -I "$B/kvantum/kvnuke-ion.py" $K
grep -q '^frame.element=ion-button' $K/KvNuke.kvconfig
grep -q 'id="ion-button-normal-topleft"' $K/KvNuke.svg
grep -q 'id="expand-ion-button-normal-topleft"' $K/KvNuke.svg
grep -q 'id="ion-focus-topleft"' $K/KvNuke.svg
grep -q '^indicator.element=ion-grip$' $K/KvNuke.kvconfig   # no dotted size grip
[[ -s $O/close_hover-active.png && -s $O/close_hover-inactive.png ]]
