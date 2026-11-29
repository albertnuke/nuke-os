# Nuke OS privacy

Nuke OS collects nothing. There is no telemetry, crash reporting, usage
statistics, advertising, online account or registration, in the live system
or anywhere else. If optional diagnostics are ever added, they will be off by
default and need explicit consent.

## Network requests the system makes on its own

| What | Why | How to turn it off |
|---|---|---|
| DHCP (v4/v6) by NetworkManager (systemd-networkd on a system without the desktop) | get an address. The hostname is **not** sent (`ipv4/ipv6.dhcp-send-hostname=false`). | disconnect the connection, or `systemctl disable --now NetworkManager` |
| IPv6 router solicitation | IPv6 autoconfiguration, with privacy (temporary) addresses | as above |
| Wi-Fi scanning (when a Wi-Fi device exists) | list networks. Scans use random MAC addresses; each joined network sees its own random but stable MAC (`wifi.cloned-mac-address=stable`). | turn Wi-Fi off in the tray applet or `nmcli radio wifi off` |
| NTP to `pool.ntp.org` (systemd-timesyncd) | correct time, needed to validate TLS certificates | `systemctl disable --now systemd-timesyncd` |
| DNS lookups you trigger | name resolution, using only the DNS servers your network provides. There are no built-in fallback resolvers. | — |

**Not done:**
- NetworkManager's connectivity check is off. It would contact a web server
  each time the network changes.
- The `make-ca` timer that downloads Mozilla's certificate list is not
  enabled. Certificates are updated with the system.
- `fastfetch`/`neofetch` use no module that looks up your public IP.

Nothing else contacts the network unless you start a program that does.

## Network requests made only when you use them

| What | When | What is sent |
|---|---|---|
| Flathub (`dl.flathub.org`), from **Nuke Software** | each time you open it: the application catalogue is refreshed | an ordinary HTTPS download; Flatpak sends no account or identifier. Flathub counts downloads per application from its server logs. |
| Flathub, from Nuke Software or `nuke install/update` | when you install or update an application | as above |
| Applications you install | when you run them | depends on the application (a browser, for example) |

There is no background update check and no automatic installation: Nuke
Software and `nuke` run only when you start them. Flathub is set up from a
copy of its repository file shipped in the image, so adding it sends nothing.

The installer (Calamares) is configured without its location lookup (GeoIP)
and without its usage-statistics module ("tracking"), so installing sends
nothing either.

## Local data

- `/etc/machine-id` is empty in the image, so every live boot gets a new random
  ID.
- Core dumps are discarded (`Storage=none`).
- The journal is capped at 256 MB and kept locally only (not forwarded).
