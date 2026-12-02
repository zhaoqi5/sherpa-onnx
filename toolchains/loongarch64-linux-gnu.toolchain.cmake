# Toolchain file for building sherpa-onnx for Linux loongarch64
# (Loongson 3A5000/3A6000/3C5000, etc.).
#
# Usage:
#   ./build-loongarch64-linux-gnu.sh
#
# It supports the following setups:
#
#   (1) Native builds on a loongarch64 machine. The host compilers are used
#       as-is and no toolchain file is actually required; a plain
#       `mkdir build && cd build && cmake ..` works too.
#
#   (2) Cross builds on an x86_64 host with a standalone toolchain installed
#       under $LOONGARCH64_ROOT_PATH, e.g., the cross toolchains from
#       https://github.com/loongson/build-tools, whose bin directory contains
#
#         $LOONGARCH64_ROOT_PATH/bin/loongarch64-unknown-linux-gnu-gcc
#
#       If $LOONGARCH64_ROOT_PATH/sysroot exists it is used as the sysroot.
#
#   (3) Cross builds on a Debian/Ubuntu host with the cross compiler packages
#
#         sudo apt-get install gcc-loongarch64-linux-gnu g++-loongarch64-linux-gnu
#
#       whose binaries are named loongarch64-linux-gnu-gcc, etc.
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR loongarch64)
set(CMAKE_SYSTEM_VERSION 1)

if(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(loongarch)")
  message(STATUS "HOST SYSTEM ${CMAKE_HOST_SYSTEM_PROCESSOR}")
else()
  if(DEFINED ENV{LOONGARCH64_ROOT_PATH} AND NOT "$ENV{LOONGARCH64_ROOT_PATH}" STREQUAL "")
    file(TO_CMAKE_PATH $ENV{LOONGARCH64_ROOT_PATH} LOONGARCH64_ROOT_PATH)
    set(LOONGARCH64_ROOT_PATH ${LOONGARCH64_ROOT_PATH} CACHE STRING "root path to the loongarch64 toolchain")

    set(LOONGARCH64_GNU_TRIPLE loongarch64-unknown-linux-gnu CACHE STRING "GNU compiler triple")

    set(CMAKE_C_COMPILER ${LOONGARCH64_ROOT_PATH}/bin/${LOONGARCH64_GNU_TRIPLE}-gcc)
    set(CMAKE_CXX_COMPILER ${LOONGARCH64_ROOT_PATH}/bin/${LOONGARCH64_GNU_TRIPLE}-g++)
    set(CMAKE_STRIP ${LOONGARCH64_ROOT_PATH}/bin/${LOONGARCH64_GNU_TRIPLE}-strip)

    if(EXISTS ${LOONGARCH64_ROOT_PATH}/sysroot)
      set(CMAKE_SYSROOT ${LOONGARCH64_ROOT_PATH}/sysroot)
      set(CMAKE_FIND_ROOT_PATH ${LOONGARCH64_ROOT_PATH}/sysroot)
    endif()
  else()
    # e.g., Debian: apt-get install gcc-loongarch64-linux-gnu g++-loongarch64-linux-gnu
    set(LOONGARCH64_GNU_TRIPLE loongarch64-linux-gnu CACHE STRING "GNU compiler triple")

    set(CMAKE_C_COMPILER ${LOONGARCH64_GNU_TRIPLE}-gcc)
    set(CMAKE_CXX_COMPILER ${LOONGARCH64_GNU_TRIPLE}-g++)
    set(CMAKE_STRIP ${LOONGARCH64_GNU_TRIPLE}-strip)

    # Debian's cross packages install target libraries and headers into
    # /usr/<triple>/{lib,include}
    if(EXISTS /usr/${LOONGARCH64_GNU_TRIPLE})
      set(CMAKE_FIND_ROOT_PATH /usr/${LOONGARCH64_GNU_TRIPLE})
    endif()
  endif()
endif()

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)

if(CMAKE_FIND_ROOT_PATH)
  # Search only within the sysroot so that host libraries are never picked up
  set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
  set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
  set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
endif()

# LA64 baseline, which is supported by Loongson 3A5000 and later.
# -march=loongarch64 requires GCC >= 12. If you have a newer GCC, you may use
# -march=la464 (3A5000) or -march=la664 (3A6000) by setting
#   LOONGARCH64_MARCH=la664 ./build-loongarch64-linux-gnu.sh
# or by passing your own -DCMAKE_C_FLAGS/-DCMAKE_CXX_FLAGS, which then take
# precedence. Please delete the build directory after changing the flags.
if(DEFINED ENV{LOONGARCH64_MARCH})
  set(LOONGARCH64_MARCH $ENV{LOONGARCH64_MARCH})
else()
  set(LOONGARCH64_MARCH loongarch64)
endif()

if(DEFINED ENV{LOONGARCH64_MTUNE})
  set(LOONGARCH64_MTUNE $ENV{LOONGARCH64_MTUNE})
else()
  set(LOONGARCH64_MTUNE la464)
endif()

# The guard makes it idempotent: the flags are not appended again on
# re-configure (CMAKE_C_FLAGS already contains them) and are skipped when the
# user passes -DCMAKE_C_FLAGS with its own -march.
if(NOT CMAKE_C_FLAGS MATCHES "-march=")
  string(STRIP "-march=${LOONGARCH64_MARCH} -mtune=${LOONGARCH64_MTUNE} -mabi=lp64d ${CMAKE_C_FLAGS}" CMAKE_C_FLAGS)
endif()

if(NOT CMAKE_CXX_FLAGS MATCHES "-march=")
  string(STRIP "-march=${LOONGARCH64_MARCH} -mtune=${LOONGARCH64_MTUNE} -mabi=lp64d ${CMAKE_CXX_FLAGS}" CMAKE_CXX_FLAGS)
endif()

# cache flags
set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS}" CACHE STRING "c flags" FORCE)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}" CACHE STRING "c++ flags" FORCE)
