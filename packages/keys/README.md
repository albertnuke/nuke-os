# Upstream release signing keys

Public keys used by `build/scripts/host/download.sh` for `gpg:<FPR>` entries in
`packages/sources/sources.list`. File name = primary key fingerprint. Exported
with `gpg --export --armor --export-options export-minimal <FPR>` from the
upstream-published key listed below (NUKE-010, 2026-12-02).

| Fingerprint | Owner | Used for | Upstream source of the key |
|---|---|---|---|
| `34FF9526CFEF0E97A340E2E40FDE7BE0E88F5E48` | Simon Ser (emersion) | libscfg, wlr-randr, kanshi, grim | https://gitlab.freedesktop.org/emersion.gpg (identical to https://codeberg.org/emersion.gpg); expires 2027-04-12 |
| `F04DF50737AC1A884C4B3D718380596DA6E59C91` | ALSA Release Team (Package Signing Key v1) | alsa-ucm-conf | fingerprint on https://www.alsa-project.org/wiki/Download, key https://www.alsa-project.org/files/pub/gpg-release-key-v1.txt |
| `51A23D9D7C4DF41AA48FA893E99CF5537790B839` | Alain Knaff (mtools maintainer) | mtools | GNU keyring https://ftp.gnu.org/gnu/gnu-keyring.gpg |
| `19DFDF3A579BD509DBB572D8BE793007AD22DF7E` | Pedram Pourang (tsujan) | FeatherPad | https://github.com/tsujan.gpg (added 2026-12-10, NUKE-020) |
| `48836EB124A1EAAE695EDFEA229CA0A00A17D258` | Stefonarch (LXQt releases) | lximage-qt, lxqt-archiver | https://github.com/stefonarch.gpg (added 2026-12-10, NUKE-020) |
