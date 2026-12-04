#!/bin/bash
# nm-tray-start (configuration/rootfs/usr/lib/nukeos/nm-tray-start) starts the
# network applet at login and restarts it, at most 3 times, only while its tray
# item shows the grey fallback tile (empty IconName; NUKE-016 pass 10/11).
# Static part: the build installs it and points nm-tray's autostart entry at
# it. Behaviour part (when dbus-launch and Python GObject are present): a fake
# panel (StatusNotifierWatcher) and a fake nm-tray on a private session bus.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
W=$root/configuration/rootfs/usr/lib/nukeos/nm-tray-start
die() { echo "FAIL: $*" >&2; exit 1; }
tmp=$(mktemp -d)
cleanup() { pkill -f "^$(command -v python3) -I $tmp/" 2>/dev/null || true; rm -rf "$tmp"; }
trap cleanup EXIT

# --- static ---------------------------------------------------------------
bash -n "$W" || die "nm-tray-start: syntax"
[[ $(git -C "$root" ls-files -s -- "${W#$root/}" | cut -c1-6) == 100755 ]] || die "nm-tray-start is not executable in git"
net=$root/build/scripts/blfs/91-network.sh
sed_line=$(grep -oF "sed -i 's|^Exec=nm-tray\$|Exec=/usr/lib/nukeos/nm-tray-start|' /etc/xdg/autostart/nm-tray-autostart.desktop" "$net") \
  || die "91-network.sh does not point the autostart entry at nm-tray-start"
grep -qF "grep -qx 'Exec=/usr/lib/nukeos/nm-tray-start' /etc/xdg/autostart/nm-tray-autostart.desktop" "$net" \
  || die "91-network.sh has no guard for the Exec= rewrite"
grep -q '/usr/lib/nukeos/nm-tray-start$' "$root/build/scripts/nuke/finalize.sh" || die "finalize.sh does not chmod nm-tray-start"
# The upstream entry (nm-tray 0.5.1 resources/nm-tray-autostart.desktop.in,
# as installed), rewritten by the build's own sed expression.
printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=nm-tray' 'TryExec=nm-tray' 'Exec=nm-tray' \
  'NotShowIn=KDE;GNOME;' 'X-LXQt-Need-Tray=true' > "$tmp/nm-tray-autostart.desktop"
expr=$(sed -n "s/^sed -i '\(.*\)' .*/\1/p" <<< "$sed_line")
sed -i "$expr" "$tmp/nm-tray-autostart.desktop"
grep -qx 'Exec=/usr/lib/nukeos/nm-tray-start' "$tmp/nm-tray-autostart.desktop" || die "sed expression does not rewrite Exec="
grep -qx 'X-LXQt-Need-Tray=true' "$tmp/nm-tray-autostart.desktop" || die "tray-app key lost"
if command -v desktop-file-validate > /dev/null; then
  desktop-file-validate "$tmp/nm-tray-autostart.desktop" || die "rewritten autostart entry does not validate"
fi
echo "static: ok"

# --- behaviour --------------------------------------------------------------
py=$(command -v python3 || true)
if ! command -v dbus-launch > /dev/null || [[ -z $py ]] || ! "$py" -I -c 'from gi.repository import Gio' 2> /dev/null; then
  echo "behaviour: SKIPPED (needs dbus-launch and python3 GObject)"; echo "nm-tray-start-test: PASS"; exit 0
fi
cat > "$tmp/watcher.py" << 'EOF'
from gi.repository import Gio, GLib
XML = '''<node><interface name="org.kde.StatusNotifierWatcher">
<method name="RegisterStatusNotifierItem"><arg type="s" direction="in"/></method>
<property name="RegisteredStatusNotifierItems" type="as" access="read"/>
<property name="IsStatusNotifierHostRegistered" type="b" access="read"/></interface></node>'''
items = []
def call(conn, sender, path, iface, method, params, inv):
    s = params.unpack()[0]
    items.append(sender + (s if s.startswith("/") else "/StatusNotifierItem"))
    inv.return_value(None)
def getp(conn, sender, path, iface, prop):
    if prop == "IsStatusNotifierHostRegistered":
        return GLib.Variant("b", True)
    items[:] = [i for i in items if conn.call_sync("org.freedesktop.DBus", "/", "org.freedesktop.DBus", "NameHasOwner",
                GLib.Variant("(s)", (i.split("/")[0],)), None, 0, -1, None).unpack()[0]]
    return GLib.Variant("as", items)
info = Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0]
Gio.bus_own_name(Gio.BusType.SESSION, "org.kde.StatusNotifierWatcher", 0,
                 lambda c, n: c.register_object("/StatusNotifierWatcher", info, call, getp, None), None, None)
GLib.MainLoop().run()
EOF
# The fake nm-tray: IconName per start from FAKE_NAMES ("-" = empty, the
# fallback tile; "die" = exits at once); starts are counted in FAKE_COUNT.
mkdir -p "$tmp/bin"
{ echo "#!$py -I"; cat << 'EOF'; } > "$tmp/bin/nm-tray"
import os
from gi.repository import Gio, GLib
cf = os.environ["FAKE_COUNT"]
n = int(open(cf).read() or 0) if os.path.exists(cf) else 0
open(cf, "w").write(str(n + 1))
names = os.environ["FAKE_NAMES"].split()
name = names[min(n, len(names) - 1)]
if name == "die":
    raise SystemExit(0)
name = "" if name == "-" else name
info = Gio.DBusNodeInfo.new_for_xml('<node><interface name="org.kde.StatusNotifierItem">'
                                    '<property name="IconName" type="s" access="read"/></interface></node>').interfaces[0]
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
bus.register_object("/StatusNotifierItem", info, None, lambda *a: GLib.Variant("s", name), None)
bus.call_sync("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher",
              "RegisterStatusNotifierItem", GLib.Variant("(s)", ("/StatusNotifierItem",)), None, 0, -1, None)
GLib.MainLoop().run()
EOF
chmod 755 "$tmp/bin/nm-tray"

# scenario NAMES WANT_RC WANT_STARTS WANT_LOG
scenario() {
  local names=$1 want_rc=$2 want_starts=$3 want_log=$4 rc starts h=$tmp/h.$RANDOM
  mkdir -p "$h"
  (
    eval "$(dbus-launch --sh-syntax)"
    trap 'kill "$DBUS_SESSION_BUS_PID" 2> /dev/null' EXIT
    "$py" -I "$tmp/watcher.py" & wp=$!
    rc=0
    HOME=$h XDG_CACHE_HOME=$h/cache FAKE_COUNT=$h/count FAKE_NAMES=$names NUKE_NMTRAY_BIN=$tmp/bin/nm-tray \
      NUKE_NMTRAY_BACKOFF="0.2 0.3 0.5" NUKE_NMTRAY_HOST_WAIT=5 NUKE_NMTRAY_ITEM_WAIT=5 timeout 60 bash "$W" || rc=$?
    echo "$rc" > "$h/rc"
    pkill -f "^$py -I $tmp/bin/nm-tray" 2> /dev/null || true
    kill "$wp" 2> /dev/null || true
  )
  rc=$(cat "$h/rc"); starts=$(cat "$h/count" 2> /dev/null || echo 0)
  [[ $rc == "$want_rc" && $starts == "$want_starts" ]] && grep -q "$want_log" "$h/cache/nukeos/nm-tray-start.log" \
    || { cat "$h/cache/nukeos/nm-tray-start.log" >&2; die "[$names]: rc $rc starts $starts (want $want_rc, $want_starts, '$want_log')"; }
  echo "behaviour [$names]: rc $rc, $starts start(s), '$want_log'"
}
scenario "network-offline"   0 1 'IconName "network-offline"'
scenario "- network-wired"   0 2 'OK: named icon after 1 restart'
scenario "- -"               1 4 'GAVE UP: still the fallback tile after 3 restart'
scenario "die"               0 1 'exited by itself; not restarted'
echo "nm-tray-start-test: PASS"
