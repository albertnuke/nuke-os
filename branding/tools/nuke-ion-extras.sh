#!/bin/bash
# nuke-ion-extras.sh BRANDING_DIR — the "Ion" details (NUKE-016) that sit on
# top of the themes 95-branding.sh has just installed. Runs in the chroot
# from b_nuke-branding, after the labwc theme, the LXQt theme "nuke" and the
# Kvantum theme KvNuke are in place. Original work, MIT.
#   * labwc "Nuke": 10 px line glyphs for minimize/maximize/restore/close
#     (XBM, coloured by the themerc's *.image.color keys);
#   * LXQt "nuke": the dock's running/active marks (nuke-panel.qss);
#   * Kvantum "KvNuke": Ion radii and colours for buttons, fields, lists,
#     tabs, progress bars, sliders, scroll bars (kvantum/kvnuke-ion.py).
set -euo pipefail
B=${1:?usage: nuke-ion-extras.sh BRANDING_DIR}

O=/usr/share/themes/Nuke/openbox-3
[[ -f $O/themerc ]] || { echo "nuke-ion-extras: $O/themerc missing" >&2; exit 1; }
install -v -m644 "$B"/labwc/Nuke/openbox-3/{iconify,max,max_toggled,close}.xbm $O/

L=/usr/share/lxqt/themes/nuke
[[ -f $L/lxqt-panel.qss ]] || { echo "nuke-ion-extras: $L missing" >&2; exit 1; }
install -v -m644 "$B"/lxqt/nuke-dock-{running,active}.svg $L/

K=/usr/share/Kvantum/KvNuke
python3 -I "$B/kvantum/kvnuke-ion.py" $K
grep -q '^frame.element=ion-button' $K/KvNuke.kvconfig
grep -q 'id="ion-button-normal-topleft"' $K/KvNuke.svg
