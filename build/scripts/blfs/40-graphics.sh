#!/bin/bash
# Desktop stage, batch 40 — 3D graphics: CMake, LLVM/Clang, SPIR-V, Vulkan, Mesa
# (BLFS 13.1). Runs in the chroot. Each b_* function follows the BLFS 13.1 page
# of that package; deviations are commented.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_cmake() {
  unpack cmake-4.4.2.tar.gz
  sed -i '/"lib64"/s/64//' Modules/GNUInstallDirs.cmake
  # Deviation: libarchive, libuv and nghttp2 are not packaged yet, so CMake uses
  # its bundled copies of those three (system curl, expat, zlib, xz, zstd, bzip2).
  ./bootstrap --prefix=/usr --system-libs --mandir=/share/man --no-system-jsoncpp \
    --no-system-cppdap --no-system-librhash --no-system-libarchive --no-system-libuv \
    --no-system-nghttp2 --docdir=/share/doc/cmake-4.4.2 --parallel="$NUKE_JOBS"
  make
  make install
}

b_libyaml() { unpack yaml-0.2.5.tar.gz; autobuild; make install; }
b_mako()    { unpack mako-1.4.1.tar.gz; pip_install; }
b_pyyaml()  { unpack pyyaml-6.0.3.tar.gz; pip_install; }

b_llvm() {
  unpack llvm-project-22.1.8.src.tar.xz
  patch -Np1 -i "$(src llvm-22.1.8-upstream_fix-1.patch)"
  grep -rl '#!.*python$' | xargs sed -i '1s/python$/python3/'
  sed 's/utility/tool/' -i llvm/utils/FileCheck/CMakeLists.txt
  mkdir -pv /etc/clang
  for i in clang clang++; do echo -fstack-protector-strong > /etc/clang/$i.cfg; done
  mkdir -v llvm/build && cd llvm/build
  # Deviation: no compiler-rt runtimes (they would be compiled by the new clang,
  # i.e. under emulation, and nothing in 0.2 needs them). Compile and link jobs
  # are limited so the build fits in the VM's 16 GB: clang's Sema files need up
  # to ~2 GB each at -O3 (14 at once were OOM-killed on 2026-11-28).
  CC=gcc CXX=g++ cmake -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_SKIP_INSTALL_RPATH=ON \
    -D LLVM_ENABLE_FFI=ON -D CMAKE_BUILD_TYPE=Release -D LLVM_BUILD_LLVM_DYLIB=ON \
    -D LLVM_LINK_LLVM_DYLIB=ON -D LLVM_ENABLE_RTTI=ON -D LLVM_TARGETS_TO_BUILD="host;AMDGPU" \
    -D LLVM_ENABLE_PROJECTS=clang -D LLVM_BINUTILS_INCDIR=/usr/include \
    -D LLVM_INCLUDE_BENCHMARKS=OFF -D CLANG_DEFAULT_PIE_ON_LINUX=ON \
    -D CLANG_CONFIG_FILE_SYSTEM_DIR=/etc/clang -D LLVM_PARALLEL_LINK_JOBS=4 \
    -D LLVM_PARALLEL_COMPILE_JOBS=10 \
    -W no-author -G Ninja ..
  ninja
  ninja install
}

b_spirv-headers() {
  unpack SPIRV-Headers-vulkan-sdk-1.4.357.0.tar.gz
  cmake_build
  ninja install
}

b_spirv-tools() {
  unpack SPIRV-Tools-vulkan-sdk-1.4.357.0.tar.gz
  cmake_build -D SPIRV_WERROR=OFF -D BUILD_SHARED_LIBS=ON -D SPIRV_TOOLS_BUILD_STATIC=OFF \
    -D SPIRV-Headers_SOURCE_DIR=/usr
  ninja install
}

b_glslang() {
  unpack glslang-16.5.0.tar.gz
  cmake_build -D ALLOW_EXTERNAL_SPIRV_TOOLS=ON -D BUILD_SHARED_LIBS=ON -D GLSLANG_TESTS=OFF
  ninja install
}

b_spirv-llvm-translator() {
  unpack SPIRV-LLVM-Translator-22.1.5.tar.gz
  cmake_build -D BUILD_SHARED_LIBS=ON -D LLVM_EXTERNAL_SPIRV_HEADERS_SOURCE_DIR=/usr
  ninja install
}

b_libclc() {
  unpack llvm-project-22.1.8.src.tar.xz
  cd libclc
  cmake_build
  ninja install
}

b_vulkan-headers() {
  unpack Vulkan-Headers-vulkan-sdk-1.4.357.0.tar.gz
  cmake_build
  ninja install
}

b_vulkan-loader() {
  unpack Vulkan-Loader-vulkan-sdk-1.4.357.0.tar.gz
  cmake_build     # (the book's tests clone extra repositories: not run)
  ninja install
}

b_libva() {
  unpack libva-2.24.1.tar.gz
  # Without the legacy GLX interface (Mesa is built after libva, and nothing
  # uses it); pinned instead of depending on build order.
  meson_build -D with_glx=no
  ninja install
}

b_mesa() {
  unpack mesa-26.1.7.tar.xz
  patch -Np1 -i "$(src mesa-add_xdemos-5.patch)"      # glxinfo, eglinfo, glxgears
  # Deviations: Vulkan drivers listed explicitly, without NVK (nouveau Vulkan
  # needs network access at build time); video codecs left at Mesa's default
  # (royalty-free only, as Fedora and openSUSE ship). VA-API (hardware video
  # decoding/encoding for AMD, NVIDIA nouveau and virtio GPUs) is required, so
  # a missing libva fails the build instead of silently dropping it.
  meson_build -D platforms=x11,wayland -D gallium-drivers=auto \
    -D vulkan-drivers=amd,intel,intel_hasvk,swrast,virtio -D valgrind=disabled \
    -D libunwind=disabled -D gallium-va=enabled
  ninja install
}

b_libepoxy() {
  unpack libepoxy-1.5.10.tar.xz
  meson_build -D docs=false
  ninja install
}

step blfs.cmake                 b_cmake                 /usr/bin/cmake
step blfs.libyaml               b_libyaml               /usr/lib/libyaml.so
step blfs.mako                  b_mako                  /usr/bin/mako-render
step blfs.pyyaml                b_pyyaml
step blfs.llvm                  b_llvm                  /usr/bin/clang /usr/lib/libLLVM.so
step blfs.spirv-headers         b_spirv-headers         /usr/include/spirv/unified1/spirv.h
step blfs.spirv-tools           b_spirv-tools           /usr/lib/libSPIRV-Tools.so
step blfs.glslang               b_glslang               /usr/bin/glslang
step blfs.spirv-llvm-translator b_spirv-llvm-translator /usr/bin/llvm-spirv
step blfs.libclc                b_libclc                /usr/share/pkgconfig/libclc.pc
step blfs.vulkan-headers        b_vulkan-headers        /usr/include/vulkan/vulkan.h
step blfs.vulkan-loader         b_vulkan-loader         /usr/lib/libvulkan.so
step blfs.libva                 b_libva                 /usr/lib/libva.so
step blfs.mesa                  b_mesa                  /usr/lib/libEGL.so /usr/lib/libgbm.so /usr/lib/libGL.so
step blfs.libepoxy              b_libepoxy              /usr/lib/libepoxy.so
log "batch 40 (graphics) complete"
