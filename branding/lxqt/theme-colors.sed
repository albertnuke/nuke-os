# Map LXQt's "dark" theme colours onto the Nuke OS "Ion" palette (used by
# 95-branding.sh to derive /usr/share/lxqt/themes/nuke from
# /usr/share/lxqt/themes/dark): its dark-red accents become Ion Blue, its
# greys Graphite/Slate/Seam.
s/#640b0c/#1F6BFF/gI
s/#500709/#1A56D6/gI
s/#880c10/#3D82FF/gI
s/#870e10/#3D82FF/gI
s/#1e1e1e/#1C1F26/gI
s/#3c3c3c/#343A46/gI
s/rgba(0, 0, 0, 50%)/rgba(22, 25, 31, 84%)/g
s/rgba(0, 0, 0, 80%)/rgba(22, 25, 31, 92%)/g
s/rgba(50, 50, 50, 80%)/rgba(37, 42, 51, 92%)/g
