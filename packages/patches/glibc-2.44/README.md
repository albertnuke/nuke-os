# glibc 2.44 security patches

Applied by `build/scripts/lfs/ch8-base-system.sh` (b_glibc) in file-name order,
after `glibc-fhs-1.patch` and `glibc-2.44-upstream_fixes-1.patch`. Each file is
the verbatim `git format-patch` of a commit on upstream's `release/2.44/master`
branch, downloaded from
`https://sourceware.org/git/?p=glibc.git;a=patch;h=<commit>` (NUKE-010,
2026-12-02). Not applied to the chapter-5 cross glibc, which chapter 8 replaces.

| File | Upstream commit (release/2.44/master) | Fixes | Evidence for the mapping |
|---|---|---|---|
| 0001 | `d6ff274313d79feb864cc10eb775b91c817a67e9` (2.44-26), tdelete OOB write | CVE-2026-19542 | advisories/GLIBC-SA-2026-0018 Fix-Commit |
| 0002 | `63b53df549451a5d69fcba6d7612ea99f517e8e3` (2.44-29), strfmon | CVE-2026-19499 | GLIBC-SA-2026-0017 Fix-Commit |
| 0003 | `6f9b2bfa500bf5d1cff5d990adfff4b71298dadd` (2.44-30), SHIFT_JISX0213 | CVE-2026-77117 | GLIBC-SA-2026-0019 Fix-Commit |
| 0004 | `cb61572ea3f773e1e1978f6c412cc36a30acdb0c` (2.44-31), EUC_JISX0213 | CVE-2026-80489 | GLIBC-SA-2026-0020 Fix-Commit |
| 0005 | `1f5026241027260e9280039698bca031484c82ad` (2.44-48), resolver search list | CVE-2026-8674 | GLIBC-SA-2026-0021 Fix-Commit |
| 0006 | `6b48c0b29c359dfa84c09c32373a48c8f663c304` (2.44-49), AT_SECURE $ORIGIN | CVE-2026-86805, CVE-2026-95818 | GLIBC-SA-2026-0022 and -0023 Fix-Commit |
| 0007 | `fcfb867c58ab5dc402a072fe23534fa3b8ff2616`, regcomp/regexec double free | CVE-2026-100290 | CVE named in the commit subject; GLIBC-SA-2026-0028 has no Fix-Commit line yet |
| 0008 | `063fdd4c7e034dfc1a0f14dbf3a9718a502033cf`, wide scanf %s/%[ | CVE-2026-115819 | CVE named in the commit subject; GLIBC-SA-2026-0027 has no Fix-Commit line yet |
| 0009 | `809fd7179d4391debd553459e58c414ef59a32c8`, glob double free (BZ 34993) | CVE-2026-126765 | Assumption: title and description match GLIBC-SA-2026-0032, which has no Fix-Commit line yet |

Re-included in NUKE-013 as 0010: CVE-2026-121758 (ISO-2022-CN-EXT, `625054f30f0e7a961519f045f2364aa3ca6c1c6b`,
sourceware commit `iconv: ISO-2022-CN-EXT: fix SO handling without a designation`). The
`NEWS` hunk is dropped (documentation only; its context does not match the 2.44 tarball).
The code and test hunks are byte-identical to upstream. Not included: CVE-2026-5435 and
CVE-2026-6238 have no Fix-Commit in GLIBC-SA-2026-0011/0012.
Advisories: https://sourceware.org/git/?p=glibc.git;a=tree;f=advisories
