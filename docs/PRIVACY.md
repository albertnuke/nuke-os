# Nuke OS privacy

Nuke OS collects nothing. There is no telemetry, crash reporting, usage
statistics, advertising, online account or registration, in the live system
or anywhere else. If optional diagnostics are ever added, they will be off by
default and need explicit consent.

## Network requests the system makes on its own

| What | Why | How to turn it off |
|---|---|---|
| DHCP (v4/v6) on wired interfaces | get an address. The hostname is **not** sent. | `systemctl disable --now systemd-networkd` |
| IPv6 router solicitation | IPv6 autoconfiguration, with privacy (temporary) addresses | disable networkd as above |
| NTP to `pool.ntp.org` (systemd-timesyncd) | correct time, needed to validate TLS certificates | `systemctl disable --now systemd-timesyncd` |
| DNS lookups you trigger | name resolution, using only the DNS servers your network provides. There are no built-in fallback resolvers. | — |

Nothing else contacts the network unless you start a program that does.

## Local data

- `/etc/machine-id` is empty in the image, so every live boot gets a new random
  ID.
- Core dumps are discarded (`Storage=none`).
- The journal is capped at 256 MB and kept locally only (not forwarded).
