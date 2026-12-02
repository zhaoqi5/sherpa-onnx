# Copyright (c)  2022-2025  Xiaomi Corporation
message(STATUS "CMAKE_SYSTEM_NAME: ${CMAKE_SYSTEM_NAME}")
message(STATUS "CMAKE_SYSTEM_PROCESSOR: ${CMAKE_SYSTEM_PROCESSOR}")

if(NOT CMAKE_SYSTEM_NAME STREQUAL Linux)
  message(FATAL_ERROR "This file is for Linux only. Given: ${CMAKE_SYSTEM_NAME}")
endif()

if(NOT CMAKE_SYSTEM_PROCESSOR STREQUAL loongarch64)
  message(FATAL_ERROR "This file is for loongarch64 only. Given: ${CMAKE_SYSTEM_PROCESSOR}")
endif()

if(NOT BUILD_SHARED_LIBS)
  message(FATAL_ERROR "This file is for building shared libraries. BUILD_SHARED_LIBS: ${BUILD_SHARED_LIBS}")
endif()

# Upstream onnxruntime does not publish pre-compiled binaries for loongarch64
# (Loongson 3A5000/3A6000/3C5000, etc.), so unlike the files for the other
# architectures there is no default download URL here.
#
# You have to provide onnxruntime for loongarch64 yourself in ONE of the
# following ways:
#
#   (1) An installed onnxruntime with headers and libraries, e.g., the
#       libonnxruntime-dev package from Loongnix/UOS/openKylin, or the result
#       of `cmake --install` of your own build (Loongson maintains an
#       onnxruntime fork with LSX/LASX optimizations for the CPU execution
#       provider: https://github.com/loongson/onnxruntime).
#
#       Export the following environment variables before running cmake:
#
#         export SHERPA_ONNXRUNTIME_INCLUDE_DIR=/path/to/onnxruntime/include
#         export SHERPA_ONNXRUNTIME_LIB_DIR=/path/to/onnxruntime/lib
#
#       See the SHERPA_ONNX_USE_PRE_INSTALLED_ONNXRUNTIME_IF_AVAILABLE branch
#       in cmake/onnxruntime.cmake. This file is not used at all in that case.
#
#   (2) A zip archive with the same layout as the pre-compiled archives used
#       for the other architectures:
#
#         include/onnxruntime_cxx_api.h
#         ...
#         lib/libonnxruntime.so
#
#       Name it onnxruntime-linux-loongarch64-Release.zip and put it into one
#       of the directories searched below, or point the environment variable
#       SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_ARCHIVE at its full path. If the
#       environment variable SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_SHA256 is
#       set, it is used to verify the archive.
#
#   (3) If you have uploaded such an archive to a web server, replace the
#       lines below that set onnxruntime_URL with your own URL and SHA256 hash
#       (see cmake/onnxruntime-linux-riscv64.cmake for an example).

set(onnxruntime_archive_name "onnxruntime-linux-loongarch64-Release.zip")

set(onnxruntime_URL "")

if(DEFINED ENV{SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_ARCHIVE})
  set(onnxruntime_URL $ENV{SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_ARCHIVE})
  file(TO_CMAKE_PATH "${onnxruntime_URL}" onnxruntime_URL)
endif()

if(NOT EXISTS "${onnxruntime_URL}")
  # If you don't have access to the Internet,
  # please put your onnxruntime archive into one of the following locations.
  # You can add more if you want.
  set(possible_file_locations
    $ENV{HOME}/Downloads/${onnxruntime_archive_name}
    ${CMAKE_SOURCE_DIR}/${onnxruntime_archive_name}
    ${CMAKE_BINARY_DIR}/${onnxruntime_archive_name}
    /tmp/${onnxruntime_archive_name}
    /star-fj/fangjun/download/github/${onnxruntime_archive_name}
  )

  foreach(f IN LISTS possible_file_locations)
    if(EXISTS "${f}")
      set(onnxruntime_URL  "${f}")
      file(TO_CMAKE_PATH "${onnxruntime_URL}" onnxruntime_URL)
      message(STATUS "Found local onnxruntime archive: ${onnxruntime_URL}")
      break()
    endif()
  endforeach()
endif()

if(NOT EXISTS "${onnxruntime_URL}")
  message(FATAL_ERROR "\
Could not find onnxruntime for loongarch64.
Please read the comments at the top of ${CMAKE_CURRENT_LIST_FILE} \
for how to provide it.")
endif()

message(STATUS "onnxruntime archive: ${onnxruntime_URL}")

if(DEFINED ENV{SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_SHA256})
  FetchContent_Declare(onnxruntime
    URL
      ${onnxruntime_URL}
    URL_HASH
      SHA256=$ENV{SHERPA_ONNX_LOONGARCH64_ONNXRUNTIME_SHA256}
  )
else()
  FetchContent_Declare(onnxruntime
    URL
      ${onnxruntime_URL}
  )
endif()

FetchContent_GetProperties(onnxruntime)
if(NOT onnxruntime_POPULATED)
  message(STATUS "Extracting onnxruntime from ${onnxruntime_URL}")
  FetchContent_Populate(onnxruntime)
endif()
message(STATUS "onnxruntime is downloaded to ${onnxruntime_SOURCE_DIR}")

if(NOT EXISTS "${onnxruntime_SOURCE_DIR}/include/onnxruntime_cxx_api.h")
  message(FATAL_ERROR "\
${onnxruntime_SOURCE_DIR}/include/onnxruntime_cxx_api.h does not exist. \
Please check the layout of ${onnxruntime_URL}")
endif()

find_library(location_onnxruntime onnxruntime
  PATHS
  "${onnxruntime_SOURCE_DIR}/lib"
  NO_CMAKE_SYSTEM_PATH
)

if(NOT location_onnxruntime)
  message(FATAL_ERROR "\
libonnxruntime.so is not found under ${onnxruntime_SOURCE_DIR}/lib. \
Please check the layout of ${onnxruntime_URL}. \
Note that this file is for shared libraries; for static libraries, \
onnxruntime-linux-loongarch64-static.cmake is used instead.")
endif()

message(STATUS "location_onnxruntime: ${location_onnxruntime}")

add_library(onnxruntime SHARED IMPORTED)

set_target_properties(onnxruntime PROPERTIES
  IMPORTED_LOCATION ${location_onnxruntime}
  INTERFACE_INCLUDE_DIRECTORIES "${onnxruntime_SOURCE_DIR}/include/"
)

file(GLOB onnxruntime_lib_files "${onnxruntime_SOURCE_DIR}/lib/libonnxruntime*")
message(STATUS "onnxruntime lib files: ${onnxruntime_lib_files}")
install(FILES ${onnxruntime_lib_files} DESTINATION lib)
