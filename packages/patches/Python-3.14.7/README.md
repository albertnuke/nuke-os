# Python 3.14.7 security patches

Applied by `build/scripts/lfs/ch8-base-system.sh` (b_python) in file-name order,
after `Python-3.14.7-openssl_4-1.patch`. Each file is the verbatim
`https://github.com/python/cpython/commit/<commit>.patch` of the upstream
"[3.14]" backport commit; each commit is listed as a reference of its CVE on
NVD (https://nvd.nist.gov/vuln/detail/<CVE>). Order = upstream commit date.
Checked with `git apply --check` and `patch -Np1` on Python-3.14.7.tar.xz +
openssl_4-1, in this order: clean, no fuzz (NUKE-010, 2026-12-02).

| File | CVE | Upstream 3.14 commit | Subject |
|---|---|---|---|
| 0001 | CVE-2026-15806 | `a0d023fbd23773e24b35d8368789470e22cda5d8` | [3.14] gh-155694: Scope HTTPPasswordMgr credentials by URL scheme (GH-155696) (#155969) |
| 0002 | CVE-2026-15310 | `31980e84b9a708424a0a1dfecde3fc991e313f89` | [3.14] gh-156002: Bound zipfile decompression for bzip2/LZMA/Zstandard (GH-156003) (GH-156362) (GH-156737) |
| 0003 | CVE-2026-17084 | `1e54caa096678a38afcabecabb1ff72400dd6bae` | [3.14] gh-155292: Don't consider Unicode codepoint attributes outside RFC 3454 (GH-155293) (GH-156020) |
| 0004 | CVE-2026-15310 | `9d167992b59cf5e23c66b9ed742b13f5925f7d70` | [3.14] gh-156002: Keep reading through monkey-patched zipfile decompressors (GH-157180) (GH-157557) |
| 0005 | CVE-2026-19445 | `cd7e51e7d4563866fbaa1e2521ae69b45daf3698` | [3.14] gh-156293: Use-after-free for server-side SSLContext with sni_callback (GH-158504) (#158515) |
| 0006 | CVE-2026-87910 | `a4919937a4e1e69a0d178909c6f20557eca5d1d0` | [3.14] gh-157265: tarfile: Honor None result of filter for link fallbacks (GH-157266) (#157307) |
| 0007 | CVE-2026-12345 | `58ed0259cae509a19138795df302fe60b544dc74` | [3.14] gh-157579: Fix race condition in the cleanup of `tempfile.TemporaryDirectory` (GH-157580) (GH-158430) |
| 0008 | CVE-2026-114583 | `0901ad4ffb22605f12b705d1c1197f0a01f0ba0b` | [3.14] gh-160097: Reject links replacing the destination in `tarfile.tar_filter` (GH-160098) (#160340) |
| 0009 | CVE-2026-124249 | `ac1d49f4fbb33941475c5aa3cb663ab39d64cb73` | [3.14] gh-161569: Check cookie policy before deleting expired cookies in `http.cookiejar` (GH-161570) (#161580) |
| 0010 | CVE-2026-12345 | `ac0487e42060a39ce648e40f0a63e37391b2d816` | [3.14] gh-157579: Fix TemporaryDirectory cleanup fallbacks with bytes paths (GH-162116) (GH-162209) |

Not included (verbatim patch does not apply to 3.14.7 + the patches above):
CVE-2026-19553 (`966bf426d0b6`, Lib/test/test_ssl.py hunk) and Critical
CVE-2026-115557 (`e9bf2cf84eeb`, PCbuild/_ssl.vcxproj hunk; its whatsnew-only
companion `c7fd7edf7e0d` is left out too). CVE-2026-19672: NVD lists only PR
gh-156000, no commit. CVE-2024-3220 is Windows-only.
Python 3.14.8, 3.14.9 and 3.14.10 have been released upstream; moving to 3.14.10
would replace these patches (needs approval; not done in NUKE-010).
