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
- The image viewer (LXImage-Qt) is built without its "Upload" menu entry, which
  would send the picture to imgbb.com.
- `fastfetch`/`neofetch` use no module that looks up your public IP.

Nothing else contacts the network unless you start a program that does.

## Network requests made only when you use them

| What | When | What is sent |
|---|---|---|
| Flathub (`dl.flathub.org`), from **Nuke Software** | each time you open it: the application catalogue is refreshed | an ordinary HTTPS download; Flatpak sends no account or identifier. Flathub counts downloads per application from its server logs. |
| Flathub, from Nuke Software or `nuke install/update` | when you install or update an application | as above |
| Open-Meteo (`geocoding-api.open-meteo.com`), from **Nuke Weather** | when you search for a city, after a short pause in typing | the text you typed, over HTTPS. No account, key, cookie or identifier; the language sent is always English. |
| Open-Meteo (`api.open-meteo.com`), from Nuke Weather | when you open it with a city chosen, pick a city or press Refresh, and every 30 minutes while it is open | the chosen city's coordinates (from the search, not your own position). As with any web request, the server sees your IP address. |
| Exchange rate sources (the European Central Bank and others), from **Calculator** | only if you convert currencies, its rates are over a week old, and you answer Yes to "Update exchange rates?"; or from its menu | an ordinary HTTPS download, nothing about you or your calculation |
| Applications you install | when you run them | depends on the application (a browser, for example) |

Nuke Weather never looks up your location, and nothing runs after its window
is closed. Its data is Open-Meteo's, licensed CC BY 4.0; the free service is
for non-commercial use (<https://open-meteo.com/en/terms>), which Nuke OS is.
For development, the environment variable `NUKE_WEATHER_API_BASE` sends these
requests to a test server instead; only a server on the same computer is
accepted. Nuke OS does not set it.

There is no background update check and no automatic installation: Nuke
Software and `nuke` run only when you start them. Flathub is set up from a
copy of its repository file shipped in the image, so adding it sends nothing.

The installer (Calamares) is configured without its location lookup (GeoIP)
and without its usage-statistics module ("tracking"), so installing sends
nothing either.

## Local data

- `/etc/machine-id` is empty in the image, so every live boot gets a new random
  ID.
- Nuke Weather keeps the cities you chose in `~/.config/nukeos/weather.conf`
  and their last forecasts in `~/.cache/nukeos/nuke-weather/`. Removing a city
  in the app deletes both. If the forecast file cannot be deleted (a read-only
  or damaged disk, for example), the app does not say so and the file stays
  until you delete it.
- Nuke Screenshot saves pictures to `Pictures/Screenshots`; only your account
  can read them.
- Core dumps are discarded (`Storage=none`).
- The journal is capped at 256 MB and kept locally only (not forwarded).
