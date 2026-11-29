# Nuke Displays

The monitor settings of Nuke OS ("Displays" in the menu). LXQt's own monitor
settings use libkscreen, which cannot drive labwc (a wlroots compositor), so
Nuke OS ships this instead.

- Reads and changes the layout through the wlr-output-management protocol
  with `wlr-randr`: one call for all displays, applied by the compositor as one
  change.
- Drag screens into place (they snap edge to edge), choose resolution,
  refresh rate, scale and rotation, turn displays on and off.
- After **Apply** it asks whether to keep the settings and reverts after 15
  seconds without an answer.
- A kept layout is saved as a kanshi profile for exactly that set of
  displays in `~/.config/kanshi/config`. `nuke-kanshi` starts kanshi at login
  (`/etc/xdg/autostart/nuke-kanshi.desktop`), which restores the layout then
  and whenever the same displays are connected again.

Scripting and tests use the same code:

```bash
nuke-displays --list
```

```bash
nuke-displays --set HDMI-A-1:on,pos=1920,0,scale=1 --set eDP-1:pos=0,0 --save
```

Not supported yet: mirroring one screen onto another (wlroots compositors
have no mirror mode).
