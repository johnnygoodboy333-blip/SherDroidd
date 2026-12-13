# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

include(FetchContent)

if(NOT TARGET nlohmann_json::nlohmann_json)
  FetchContent_Declare(
    nlohmann_json
    URL https://github.com/nlohmann/json/releases/download/v3.11.3/json.tar.xz
    URL_HASH SHA256=d6c65aca6b1ed68e7a182f4757257b107ae403032760ed6ef121c9d55e81757d
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
  )
  set(JSON_BuildTests OFF CACHE INTERNAL "")
  set(JSON_Install OFF CACHE INTERNAL "")
  FetchContent_MakeAvailable(nlohmann_json)
endif()

FetchContent_GetProperties(zlib)
if(NOT zlib_SOURCE_DIR OR NOT EXISTS "${zlib_SOURCE_DIR}/contrib/minizip/unzip.c")
  message(FATAL_ERROR "SherDroiddApk.cmake needs zlib's contrib/minizip (fetched by SherDroiddLinker.cmake)")
endif()
set(SHERDROIDD_MINIZIP_DIR "${zlib_SOURCE_DIR}/contrib/minizip")

function(sherdroidd_third_party_c target_name)
  set_target_properties(${target_name} PROPERTIES
    MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
  target_compile_definitions(${target_name} PRIVATE
    _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_WARNINGS WIN32_LEAN_AND_MEAN)
  target_compile_options(${target_name} PRIVATE /W0 /utf-8
    $<$<CONFIG:Release,RelWithDebInfo>:/O2>)
endfunction()

add_library(sherdroidd_minizip STATIC
  "${SHERDROIDD_MINIZIP_DIR}/unzip.c"
  "${SHERDROIDD_MINIZIP_DIR}/ioapi.c"
  "${SHERDROIDD_MINIZIP_DIR}/iowin32.c"
)
sherdroidd_third_party_c(sherdroidd_minizip)
target_include_directories(sherdroidd_minizip PUBLIC "${zlib_SOURCE_DIR}/contrib")
target_link_libraries(sherdroidd_minizip PUBLIC zlibstatic)

add_library(sherdroidd_apk STATIC
  src/update/android_manifest.cc
  src/update/apk_bundle.cc
  src/update/apk_provider.cc
  src/update/apk_signature.cc
  src/update/compatibility_catalog.cc
  src/update/payload_integrity.cc
  src/update/zip_archive.cc
  src/compat/elf_build_id.cc
  src/update/apk_signature_crypto_windows.cc
  src/update/cng_crypto_windows.cc
  src/update/host_file_windows.cc
  src/compat/elf_build_id_windows.cc
  src/compat/elf64_reader.cc
)
sherdroidd_target(sherdroidd_apk)
target_include_directories(sherdroidd_apk PUBLIC
  "${CMAKE_SOURCE_DIR}/include"
  "${CMAKE_SOURCE_DIR}/src")
target_link_libraries(sherdroidd_apk
  PUBLIC nlohmann_json::nlohmann_json bcrypt crypt32
  PRIVATE sherdroidd_minizip)

add_library(sherdroidd_apk_tool_lib STATIC tools/apk_tool/apk_tool.cc)
sherdroidd_target(sherdroidd_apk_tool_lib)
target_include_directories(sherdroidd_apk_tool_lib PUBLIC "${CMAKE_SOURCE_DIR}/tools/apk_tool")
target_link_libraries(sherdroidd_apk_tool_lib PUBLIC sherdroidd_apk)
if(BUILD_TESTING)
  target_compile_definitions(sherdroidd_apk_tool_lib PRIVATE
    "SHERDROIDD_APK_DEFAULT_TRUST_MANIFEST=\"${CMAKE_SOURCE_DIR}/config/roblox_signing_certificates.json\""
    "SHERDROIDD_APK_DEFAULT_COMPATIBILITY_MANIFEST=\"${CMAKE_SOURCE_DIR}/config/roblox_compatibility.json\"")
endif()

if(BUILD_TESTING)
  add_executable(sherdroidd_apk_tool tools/apk_tool/main.cc)
  sherdroidd_target(sherdroidd_apk_tool)
  target_link_libraries(sherdroidd_apk_tool PRIVATE sherdroidd_apk_tool_lib)
  target_link_options(sherdroidd_apk_tool PRIVATE /ENTRY:wmainCRTStartup)
endif()

add_library(sherdroidd_apk_download STATIC
  src/update/http_download_windows.cc
)
sherdroidd_target(sherdroidd_apk_download)
target_link_libraries(sherdroidd_apk_download PUBLIC sherdroidd_apk winhttp)

if(NOT BUILD_TESTING)
  return()
endif()

add_library(sherdroidd_minizip_writer STATIC "${SHERDROIDD_MINIZIP_DIR}/zip.c")
sherdroidd_third_party_c(sherdroidd_minizip_writer)
target_link_libraries(sherdroidd_minizip_writer PUBLIC sherdroidd_minizip)

add_executable(sherdroidd_apk_fixture_zip tests/windows/apk/fixtures/fixture_zip.cc)
sherdroidd_target(sherdroidd_apk_fixture_zip)
target_link_libraries(sherdroidd_apk_fixture_zip PRIVATE sherdroidd_minizip_writer)
target_link_options(sherdroidd_apk_fixture_zip PRIVATE /ENTRY:wmainCRTStartup)

set(SHERDROIDD_APK_TEST_DIR "${CMAKE_SOURCE_DIR}/tests/windows/apk")

function(sherdroidd_apk_test name)
  sherdroidd_gtest(${name} ${ARGN})
  target_link_libraries(${name} PRIVATE sherdroidd_apk sherdroidd_minizip_writer)
  target_include_directories(${name} PRIVATE "${SHERDROIDD_APK_TEST_DIR}")
  target_compile_definitions(${name} PRIVATE
    "SHERDROIDD_SOURCE_DIR=\"${CMAKE_SOURCE_DIR}\""
    "SHERDROIDD_GUEST_TEST_DIR=\"${SHERDROIDD_GUEST_TEST_DIR}\"")
endfunction()

sherdroidd_apk_test(sherdroidd_apk_provider_test tests/apk_provider_test.cc)

sherdroidd_apk_test(sherdroidd_apk_compatibility_catalog_test
  ${SHERDROIDD_APK_TEST_DIR}/compatibility_catalog_test.cc)
sherdroidd_apk_test(sherdroidd_apk_elf_build_id_test
  ${SHERDROIDD_APK_TEST_DIR}/elf_build_id_test.cc)
sherdroidd_apk_test(sherdroidd_apk_zip_archive_test
  ${SHERDROIDD_APK_TEST_DIR}/zip_archive_test.cc)

sherdroidd_apk_test(sherdroidd_apk_android_manifest_test
  ${SHERDROIDD_APK_TEST_DIR}/android_manifest_test.cc)
sherdroidd_apk_test(sherdroidd_apk_payload_integrity_test
  ${SHERDROIDD_APK_TEST_DIR}/payload_integrity_test.cc)
sherdroidd_apk_test(sherdroidd_apk_cng_crypto_test
  ${SHERDROIDD_APK_TEST_DIR}/cng_crypto_test.cc)
target_link_libraries(sherdroidd_apk_cng_crypto_test PRIVATE ncrypt)
sherdroidd_apk_test(sherdroidd_apk_signature_synthetic_test
  ${SHERDROIDD_APK_TEST_DIR}/apk_signature_synthetic_test.cc)
target_link_libraries(sherdroidd_apk_signature_synthetic_test PRIVATE ncrypt)

set(SHERDROIDD_APK_FIXTURE_DIR "${CMAKE_BINARY_DIR}/apk_fixtures")
set(_apk_missing "")

set(_sdk_roots "")
foreach(_variable IN ITEMS ANDROID_HOME ANDROID_SDK_ROOT)
  if(DEFINED ENV{${_variable}})
    file(TO_CMAKE_PATH "$ENV{${_variable}}" _root)
    list(APPEND _sdk_roots "${_root}")
  endif()
endforeach()
if(DEFINED ENV{LOCALAPPDATA})
  file(TO_CMAKE_PATH "$ENV{LOCALAPPDATA}/Android/Sdk" _root)
  list(APPEND _sdk_roots "${_root}")
endif()
set(SHERDROIDD_ANDROID_BUILD_TOOLS "" CACHE PATH "Android SDK build-tools directory (apksigner, zipalign, aapt2)")
set(SHERDROIDD_ANDROID_JAR "" CACHE FILEPATH "android.jar used by aapt2 link")
foreach(_root IN LISTS _sdk_roots)
  if(NOT SHERDROIDD_ANDROID_BUILD_TOOLS)
    file(GLOB _versions LIST_DIRECTORIES true "${_root}/build-tools/*")
    list(SORT _versions COMPARE NATURAL ORDER DESCENDING)
    foreach(_candidate IN LISTS _versions)
      if(EXISTS "${_candidate}/apksigner.bat" AND EXISTS "${_candidate}/zipalign.exe"
         AND EXISTS "${_candidate}/aapt2.exe")
        set(SHERDROIDD_ANDROID_BUILD_TOOLS "${_candidate}" CACHE PATH "" FORCE)
        break()
      endif()
    endforeach()
  endif()
  if(NOT SHERDROIDD_ANDROID_JAR)
    file(GLOB _platforms LIST_DIRECTORIES true "${_root}/platforms/android-*")
    list(SORT _platforms COMPARE NATURAL ORDER DESCENDING)
    foreach(_candidate IN LISTS _platforms)
      if(EXISTS "${_candidate}/android.jar")
        set(SHERDROIDD_ANDROID_JAR "${_candidate}/android.jar" CACHE FILEPATH "" FORCE)
        break()
      endif()
    endforeach()
  endif()
endforeach()
if(NOT SHERDROIDD_ANDROID_BUILD_TOOLS)
  list(APPEND _apk_missing "Android SDK build-tools (apksigner/zipalign/aapt2)")
endif()
if(NOT SHERDROIDD_ANDROID_JAR)
  list(APPEND _apk_missing "Android platform android.jar")
endif()
set(_java_hints "")
if(DEFINED ENV{JAVA_HOME})
  file(TO_CMAKE_PATH "$ENV{JAVA_HOME}/bin" _java_hints)
endif()
find_program(SHERDROIDD_KEYTOOL keytool HINTS ${_java_hints})
if(NOT SHERDROIDD_KEYTOOL)
  list(APPEND _apk_missing "JDK keytool")
endif()
find_program(SHERDROIDD_POWERSHELL powershell)
if(NOT SHERDROIDD_POWERSHELL)
  list(APPEND _apk_missing "powershell")
endif()
get_filename_component(_ndk_bin "${CMAKE_CXX_COMPILER}" DIRECTORY)
if(NOT EXISTS "${_ndk_bin}/clang.exe" OR NOT EXISTS "${_ndk_bin}/llvm-readelf.exe")
  list(APPEND _apk_missing "NDK clang.exe / llvm-readelf.exe next to ${CMAKE_CXX_COMPILER}")
endif()
set(_guest_libraries
  "${SHERDROIDD_GUEST_TEST_DIR}/libsherdroidd_guest_smoke.so"
  "${SHERDROIDD_GUEST_TEST_DIR}/libsherdroidd_guest_basic.so")
foreach(_library IN LISTS _guest_libraries)
  if(NOT EXISTS "${_library}")
    list(APPEND _apk_missing "${_library} (run tools/build.ps1 -Guest)")
  endif()
endforeach()

if(_apk_missing)
  list(JOIN _apk_missing "; " _apk_missing_text)
  message(WARNING "APK end-to-end fixtures disabled, missing: ${_apk_missing_text}")
  return()
endif()

set(_fixture_sources
  "${CMAKE_SOURCE_DIR}/tools/make_test_apks.ps1"
  "${SHERDROIDD_APK_TEST_DIR}/fixtures/AndroidManifest.base.xml"
  "${SHERDROIDD_APK_TEST_DIR}/fixtures/AndroidManifest.split.xml"
  "${SHERDROIDD_APK_TEST_DIR}/fixtures/fixture_libroblox.c")
add_custom_command(
  OUTPUT "${SHERDROIDD_APK_FIXTURE_DIR}/fixtures.json"
  COMMAND "${SHERDROIDD_POWERSHELL}" -NoProfile -ExecutionPolicy Bypass
          -File "${CMAKE_SOURCE_DIR}/tools/make_test_apks.ps1"
          -OutputDir "${SHERDROIDD_APK_FIXTURE_DIR}"
          -FixtureSourceDir "${SHERDROIDD_APK_TEST_DIR}/fixtures"
          -GuestDir "${SHERDROIDD_GUEST_TEST_DIR}"
          -ZipTool "$<TARGET_FILE:sherdroidd_apk_fixture_zip>"
          -BuildTools "${SHERDROIDD_ANDROID_BUILD_TOOLS}"
          -AndroidJar "${SHERDROIDD_ANDROID_JAR}"
          -Keytool "${SHERDROIDD_KEYTOOL}"
          -NdkBin "${_ndk_bin}"
  DEPENDS ${_fixture_sources} ${_guest_libraries} sherdroidd_apk_fixture_zip
  COMMENT "Building and signing APK fixtures (aapt2, zipalign, apksigner v2+v3)"
  VERBATIM)
add_custom_target(sherdroidd_apk_fixtures DEPENDS "${SHERDROIDD_APK_FIXTURE_DIR}/fixtures.json")

sherdroidd_apk_test(sherdroidd_apk_end_to_end_test ${SHERDROIDD_APK_TEST_DIR}/apk_end_to_end_test.cc)
add_dependencies(sherdroidd_apk_end_to_end_test sherdroidd_apk_fixtures)
target_compile_definitions(sherdroidd_apk_end_to_end_test PRIVATE
  "SHERDROIDD_APK_FIXTURE_DIR=\"${SHERDROIDD_APK_FIXTURE_DIR}\"")

sherdroidd_apk_test(sherdroidd_apk_tool_test ${SHERDROIDD_APK_TEST_DIR}/apk_tool_test.cc)
target_link_libraries(sherdroidd_apk_tool_test PRIVATE sherdroidd_apk_tool_lib)
add_dependencies(sherdroidd_apk_tool_test sherdroidd_apk_fixtures sherdroidd_apk_tool)
target_compile_definitions(sherdroidd_apk_tool_test PRIVATE
  "SHERDROIDD_APK_FIXTURE_DIR=\"${SHERDROIDD_APK_FIXTURE_DIR}\""
  "SHERDROIDD_APK_TOOL_EXE=\"$<TARGET_FILE:sherdroidd_apk_tool>\"")
