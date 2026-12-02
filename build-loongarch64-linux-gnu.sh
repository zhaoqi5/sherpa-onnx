#!/usr/bin/env bash
set -ex

# Build sherpa-onnx for Linux loongarch64 (Loongson 3A5000/3A6000/3C5000, etc.).
#
# It works both natively and when cross compiling:
#
#   (1) Native builds on a loongarch64 machine. Nothing to prepare.
#
#   (2) Cross builds with a standalone toolchain, e.g., the cross toolchains
#       from https://github.com/loongson/build-tools:
#
#         export LOONGARCH64_ROOT_PATH=$HOME/software/loongarch64-clfs-20240808-cross
#
#       whose bin directory contains loongarch64-unknown-linux-gnu-gcc. If
#       $LOONGARCH64_ROOT_PATH/sysroot exists it is used as the sysroot.
#
#   (3) Cross builds with Debian/Ubuntu cross compiler packages:
#
#         sudo apt-get install gcc-loongarch64-linux-gnu g++-loongarch64-linux-gnu
#
#       whose binaries are named loongarch64-linux-gnu-gcc, etc.
#
# onnxruntime has no official loongarch64 binaries. Please read the comments
# at the top of cmake/onnxruntime-linux-loongarch64.cmake (shared libraries)
# or cmake/onnxruntime-linux-loongarch64-static.cmake (static libraries) for
# how to provide it. The simplest way is to use an installed onnxruntime:
#
#   export SHERPA_ONNXRUNTIME_INCLUDE_DIR=/path/to/onnxruntime/include
#   export SHERPA_ONNXRUNTIME_LIB_DIR=/path/to/onnxruntime/lib

if [[ $(uname -m) == loongarch64 ]]; then
  # native build
  LOONGARCH64_GNU_TRIPLE=""
  echo "Build natively on $(uname -m)"
else
  if [[ -n "$LOONGARCH64_ROOT_PATH" ]]; then
    export PATH=$LOONGARCH64_ROOT_PATH/bin:$PATH
    LOONGARCH64_GNU_TRIPLE=loongarch64-unknown-linux-gnu
  elif command -v loongarch64-unknown-linux-gnu-g++ &> /dev/null; then
    LOONGARCH64_GNU_TRIPLE=loongarch64-unknown-linux-gnu
  elif command -v loongarch64-linux-gnu-g++ &> /dev/null; then
    LOONGARCH64_GNU_TRIPLE=loongarch64-linux-gnu
  else
    echo "Please install a loongarch64 toolchain first."
    echo
    echo "You can use either of the following:"
    echo
    echo "  (1) Debian/Ubuntu cross compiler packages:"
    echo
    echo "    sudo apt-get install gcc-loongarch64-linux-gnu g++-loongarch64-linux-gnu"
    echo
    echo "  (2) A standalone cross toolchain, e.g., from https://github.com/loongson/build-tools:"
    echo
    echo "    mkdir -p \$HOME/software"
    echo "    cd \$HOME/software"
    echo "    wget https://github.com/loongson/build-tools/releases/download/<version>/loongarch64-clfs-<date>-cross.tar.gz"
    echo "    tar xf loongarch64-clfs-<date>-cross.tar.gz"
    echo "    export LOONGARCH64_ROOT_PATH=\$HOME/software/<extracted-dir>"
    echo
    exit 1
  fi
  echo "Cross compile with $LOONGARCH64_GNU_TRIPLE-g++"
fi

if [ x$dir = x"" ]; then
  dir=build-loongarch64-linux-gnu
fi
mkdir -p $dir
cd $dir

if [[ -n "$LOONGARCH64_GNU_TRIPLE" ]]; then
  # When cross compiling, alsa-lib of the target is usually not available, so
  # we build it from source. Otherwise sherpa-onnx-alsa is not built (it is
  # only a warning). We don't need it when building natively since the system
  # alsa-lib is used.
  if [ ! -f alsa-lib/src/.libs/libasound.so ]; then
    echo "Start to cross-compile alsa-lib"
    if [ ! -d alsa-lib ]; then
      git clone --depth 1 --branch v1.2.12 https://github.com/alsa-project/alsa-lib
    fi
    # If it shows:
    #  ./gitcompile: line 79: libtoolize: command not found
    # Please use:
    #  sudo apt-get install libtool m4 automake
    #
    alsa_cross_flags=""
    if [[ -n "$LOONGARCH64_ROOT_PATH" && -d "$LOONGARCH64_ROOT_PATH/sysroot" ]]; then
      alsa_cross_flags="--sysroot=$LOONGARCH64_ROOT_PATH/sysroot"
    fi
    pushd alsa-lib
    CC=$LOONGARCH64_GNU_TRIPLE-gcc \
      CFLAGS="$alsa_cross_flags" \
      CXXFLAGS="$alsa_cross_flags" \
      LDFLAGS="$alsa_cross_flags" \
      ./gitcompile --host=$LOONGARCH64_GNU_TRIPLE
    popd
    echo "Finish cross-compiling alsa-lib"
  fi

  export CPLUS_INCLUDE_PATH=$PWD/alsa-lib/include:$CPLUS_INCLUDE_PATH
  export SHERPA_ONNX_ALSA_LIB_DIR=$PWD/alsa-lib/src/.libs
fi

if [[ x"$BUILD_SHARED_LIBS" == x"" ]]; then
  # By default, use shared libraries
  BUILD_SHARED_LIBS=ON
fi

cmake \
  -DCMAKE_INSTALL_PREFIX=./install \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=$BUILD_SHARED_LIBS \
  -DSHERPA_ONNX_ENABLE_TESTS=OFF \
  -DSHERPA_ONNX_ENABLE_PYTHON=OFF \
  -DSHERPA_ONNX_ENABLE_CHECK=OFF \
  -DSHERPA_ONNX_ENABLE_PORTAUDIO=OFF \
  -DSHERPA_ONNX_ENABLE_JNI=OFF \
  -DSHERPA_ONNX_ENABLE_C_API=OFF \
  -DSHERPA_ONNX_ENABLE_WEBSOCKET=ON \
  -DCMAKE_TOOLCHAIN_FILE=../toolchains/loongarch64-linux-gnu.toolchain.cmake \
  ..

make VERBOSE=1 -j$(nproc)
make install/strip

# Enable it if only needed
# cp -v $SHERPA_ONNX_ALSA_LIB_DIR/libasound.so* ./install/lib/
