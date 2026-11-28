#!/bin/bash
# Compiler and linker flags for every desktop-stage (BLFS) package: the hardening
# set used by major distributions. Frame pointers are kept for profiling.
# (The LFS base does not use these yet: NUKE-005.)
export CFLAGS="-O2 -pipe -fstack-clash-protection -fcf-protection -Wp,-D_FORTIFY_SOURCE=3 \
-Wformat -Werror=format-security -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer"
export CXXFLAGS="$CFLAGS -Wp,-D_GLIBCXX_ASSERTIONS"
export LDFLAGS="-Wl,-O1 -Wl,--sort-common -Wl,--as-needed -Wl,-z,relro -Wl,-z,now \
-Wl,-z,pack-relative-relocs"
