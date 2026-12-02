# GLib 2.88.3 security patches

Applied by `build/scripts/blfs/10-foundation.sh` (b_glib2) in file-name order,
after `glib-skip_warnings-1.patch`. Verbatim upstream commits from GNOME/glib
merge request !5156 (https://gitlab.gnome.org/GNOME/glib/-/merge_requests/5156,
merged into main), which fixes issue #3932 = CVE-2026-58016 (NVD reference
https://gitlab.gnome.org/GNOME/glib/-/issues/3932). There is no backport on the
glib-2-88 branch (checked 2026-12-02); upstream's fixed release is 2.89.0.
Downloaded from `https://gitlab.gnome.org/GNOME/glib/-/commit/<commit>.patch`.

| File | Upstream commit | Role |
|---|---|---|
| 0001 | `656ad4582cb1d7a7fa8bafe3ce8aec6aa3c17da0` gdbusintrospection: Add some assertions before array dereferences | hardening from the same MR |
| 0002 | `7b276f05f66cc0df609ba68f76b8a8f4cd5297cb` tests: Improve D-Bus introspection test paths | test-only; needed for 0003's test hunk to apply |
| 0003 | `c9da977c178fbfc0e4caf99f9fdf5dc433d6fcc2` gdbusintrospection: Fix XML parser state handling for `<node>` element nesting | the CVE-2026-58016 fix |

The MR's fourth commit (`4b3e3b6b69dd`, a fuzz test) is left out: it only adds
a fuzzing harness and needs fuzz to apply.
