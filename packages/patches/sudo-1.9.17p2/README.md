# sudo 1.9.17p2 security patches

Applied by `build/scripts/nuke/base-extras.sh` (b_sudo) in file-name order,
right after unpacking `sudo-1.9.17p2.tar.gz`.

| File | Upstream commit | Role |
|---|---|---|
| 0001 | `3e474c2f201484be83d994ae10a4e20e8c81bb69` exec_mailer: Set group as well as uid when running the mailer | CVE-2026-35535 fix |

0001 is a **hand-port** of https://github.com/sudo-project/sudo/commit/3e474c2f201484be83d994ae10a4e20e8c81bb69
(NUKE-012). Upstream's patch applies to 1.9.17p2 only with offsets and fuzz 2 in
`lib/eventlog/eventlog_conf.c` (the positional `evl_conf` initializer differs). The
ported patch has upstream's added and removed lines unchanged; only context and
line numbers differ. It applies to the pristine tarball with zero offset and zero
fuzz. To review it, compare it with upstream's commit (above): the interdiff
shows only context and line-number changes. Drop this patch when moving to a sudo release that
contains 3e474c2.
