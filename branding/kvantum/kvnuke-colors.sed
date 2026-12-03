# KvNuke: Kvantum's KvAdaptaDark (Tsu Jan, GPL-3.0-or-later) recoloured to the
# Nuke OS "Ion" palette (branding/README.md): neutral Graphite surfaces, Ion
# Blue accent. Applied to the theme's SVG and kvconfig by
# build/scripts/blfs/95-branding.sh; kvnuke-ion.sed then sets the kvconfig colours.
s/#00bcd4/#1f6bff/gI
s/#4db6ac/#3d82ff/gI
s/#2d4c4f/#1a3a7a/gI
s/#275f59/#1f4fb0/gI
s/#263238/#1c1f26/gI
s/#29353b/#15181f/gI
s/#2d3a41/#20242c/gI
s/#2d393f/#252a33/gI
s/#314047/#2c313b/gI
s/#1e282d/#121419/gI
s/#212c31/#17191f/gI
s/#212b30/#16191e/gI
s/#222d32/#181b21/gI
s/#28343a/#1f232a/gI
s/#3e4a50/#343a46/gI
s/#3d494f/#333945/gI
s/#47535a/#3a404c/gI
s/#7f898f/#8a93a3/gI
s/#717b81/#7a8394/gI
s/#6c787d/#737c8c/gI
s/#60727c/#636c7c/gI
s/#556165/#555c69/gI
s/#565b5e/#565c68/gI
s/#cfd8dc/#c9cfda/gI
s/#a6afb4/#9aa3b2/gI
s/#acb1bc/#a3abb8/gI
s/#eefcff/#e8ecf4/gI
# KvAdaptaDark's remaining cyan/teal shades (NUKE-016 pass 6; kvnuke-ion.py
# fails the build if any cyan survives):
#   tbutton-toggled-bottom: the toggled tool-button underline (pcmanfm-qt's
#   path bar) is an accent line, Ion Blue
s/#00c3dc/#1f6bff/gI
#   mdi-restore-focused (MDI sub-window restore button under the pointer)
s/#008dd4/#3d82ff/gI
#   blue-grey surfaces: dock-focused frame, menuitem-normal frame,
#   header-pressed, titlebar-normal gradient; neutral Graphite of about the
#   same lightness as their neighbours above (#314047, #3d494f, #28343a, #263238)
s/#304048/#2c313b/gI
s/#39444a/#303641/gI
s/#293439/#1f232a/gI
s/#252f35/#1b1e25/gI
