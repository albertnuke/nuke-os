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
| `3176EF7DB2367F1FCA4F306B1F9B0E909AF37285` | Sebastian Pipping (expat maintainer) | expat | https://github.com/hartwork.gpg (the release author's GitHub key; same key on keys.openpgp.org); signing subkey CB8DE70A90CFBF6C3BF5CC5696262ACFFBD3AEC6 expires 2026-12-28 (download.sh accepts a signature made while the key was valid) |
| `A95536204A3BB489715231282A98E77EB6F24CA8` | Nicholas Wilson (PCRE2 release signer from 10.45) | pcre2 | fingerprint in https://github.com/PCRE2Project/pcre2/blob/master/SECURITY.md, key from keys.openpgp.org |
| `C0E1054505704F757D925AB26A64E8AA2EFBCF5D` | Zen Dodd (rsync release signer from 3.5.1) | rsync | fingerprint on https://rsync.samba.org/download.html, key from keys.openpgp.org |
| `19DFDF3A579BD509DBB572D8BE793007AD22DF7E` | Pedram Pourang (tsujan) | FeatherPad | https://github.com/tsujan.gpg (added 2026-12-10, NUKE-020) |
| `48836EB124A1EAAE695EDFEA229CA0A00A17D258` | Stefonarch (LXQt releases) | lximage-qt, lxqt-archiver | https://github.com/stefonarch.gpg (added 2026-12-10, NUKE-020) |

NUKE-018 (2026-12-08): the expat, PCRE2 and rsync keys were added the same way; each verified the
upstream detached signature of the 0.3.1 tarball (VALIDSIG with that primary fingerprint).
