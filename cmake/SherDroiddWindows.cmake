# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

if(NOT CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
  message(FATAL_ERROR
    "SherDroidd on Windows must be compiled with clang-cl: guest-facing code uses "
    "__attribute__((sysv_abi)), which MSVC cannot emit. Run tools/build.ps1.")
endif()
if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
  message(FATAL_ERROR "SherDroidd requires an x86-64 (64-bit) Windows target")
endif()

enable_language(C)
if(NOT EXISTS "${CMAKE_SOURCE_DIR}/tests")
  set(BUILD_TESTING OFF CACHE BOOL "Build the tests" FORCE)
endif()
if(DEFINED BUILD_TESTING AND NOT BUILD_TESTING)
  add_compile_options("$<$<COMPILE_LANGUAGE:C,CXX>:/clang:-fmacro-prefix-map=${CMAKE_SOURCE_DIR}=.>")
endif()
set(SHERDROIDD_VERSION "${PROJECT_VERSION}")
set(SHERDROIDD_SOURCE_DIR "${CMAKE_SOURCE_DIR}")

add_library(sherdroidd_compile_options INTERFACE)
target_compile_definitions(sherdroidd_compile_options INTERFACE
  WIN32_LEAN_AND_MEAN NOMINMAX UNICODE _UNICODE
  _CRT_SECURE_NO_WARNINGS _WIN32_WINNT=0x0A00
  SHERDROIDD_VERSION="${SHERDROIDD_VERSION}")
target_compile_options(sherdroidd_compile_options INTERFACE
  /W4 /permissive- /Zc:__cplusplus /Zc:tlsGuards- /EHsc /utf-8
  /clang:-mno-red-zone
  -Wno-unused-parameter -Wno-missing-field-initializers
  -Wno-gnu-zero-variadic-macro-arguments
  /Oy-
  /Brepro
  $<$<CONFIG:Release,RelWithDebInfo>:/O2 /Gw /Gy>
  $<$<CONFIG:Release>:/Zi>)
target_include_directories(sherdroidd_compile_options INTERFACE
  "${CMAKE_SOURCE_DIR}/src")

option(SHERDROIDD_ENABLE_LTO "Enable link-time optimization (ThinLTO) for release builds" OFF)
if(SHERDROIDD_ENABLE_LTO)
  target_compile_options(sherdroidd_compile_options INTERFACE
    $<$<CONFIG:Release,RelWithDebInfo>:-flto=thin>)
endif()

function(sherdroidd_target target_name)
  target_link_libraries(${target_name} PRIVATE sherdroidd_compile_options)
  set_target_properties(${target_name} PROPERTIES
    MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
  get_target_property(_type ${target_name} TYPE)
  if(_type STREQUAL "EXECUTABLE")
    target_sources(${target_name} PRIVATE "${CMAKE_SOURCE_DIR}/cmake/sherdroidd.manifest")
    target_link_options(${target_name} PRIVATE /CETCOMPAT:NO /guard:no /DYNAMICBASE /HIGHENTROPYVA)
  elseif(_type STREQUAL "SHARED_LIBRARY")
    target_link_options(${target_name} PRIVATE /guard:no /DYNAMICBASE /HIGHENTROPYVA)
  endif()
  target_link_options(${target_name} PRIVATE /Brepro $<$<CONFIG:Release,RelWithDebInfo>:/OPT:REF /OPT:ICF /INCREMENTAL:NO>
    $<$<CONFIG:Release>:/DEBUG> $<$<CONFIG:Release>:/PDBALTPATH:%_PDB%>)
endfunction()

add_library(sherdroidd_abi STATIC
  src/abi/long_double.cc
)
sherdroidd_target(sherdroidd_abi)

add_library(sherdroidd_platform_windows STATIC
  src/platform/windows/guest_tls.cc
  src/platform/windows/crash_reporter.cc
  src/platform/windows/guest_unwind_barrier.cc
  src/platform/windows/raw_syscall_scan.cc
  src/platform/windows/raw_syscall_trap.cc
  src/platform/windows/unix_mode.cc
)
sherdroidd_target(sherdroidd_platform_windows)
target_link_libraries(sherdroidd_platform_windows PUBLIC sherdroidd_abi bcrypt dbghelp)

add_executable(sherdroidd_svg_rasterize tools/svg_rasterize/svg_rasterize.cc)
sherdroidd_target(sherdroidd_svg_rasterize)
target_link_libraries(sherdroidd_svg_rasterize PRIVATE d2d1 d3d11 dxgi windowscodecs shlwapi ole32)
target_link_options(sherdroidd_svg_rasterize PRIVATE /ENTRY:wmainCRTStartup)
set(SHERDROIDD_BRANDING_DIR "${CMAKE_BINARY_DIR}/branding")
set(SHERDROIDD_BRANDING_SRC "${CMAKE_SOURCE_DIR}/assets/branding")
set(SHERDROIDD_ICON_ICO "${SHERDROIDD_BRANDING_DIR}/sherdroidd.ico")
# Branding is shipped as prebuilt PNG/ICO files (transparent, dark-theme friendly)
# instead of being rasterized from SVG at build time.
set(_sherdroidd_branding_files
  sherdroidd.ico
  sherdroidd-icon-256.png
  sherdroidd-icon-64.png
  sherdroidd-logo-886x320.png
  sherdroidd-logo-443x160.png)
set(_sherdroidd_branding_outputs "")
set(_sherdroidd_branding_inputs "")
set(_sherdroidd_branding_copy_cmds "")
foreach(_f IN LISTS _sherdroidd_branding_files)
  list(APPEND _sherdroidd_branding_outputs "${SHERDROIDD_BRANDING_DIR}/${_f}")
  list(APPEND _sherdroidd_branding_inputs "${SHERDROIDD_BRANDING_SRC}/${_f}")
  list(APPEND _sherdroidd_branding_copy_cmds
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${SHERDROIDD_BRANDING_SRC}/${_f}" "${SHERDROIDD_BRANDING_DIR}/${_f}")
endforeach()
add_custom_command(
  OUTPUT ${_sherdroidd_branding_outputs}
  COMMAND ${CMAKE_COMMAND} -E make_directory "${SHERDROIDD_BRANDING_DIR}"
  ${_sherdroidd_branding_copy_cmds}
  DEPENDS ${_sherdroidd_branding_inputs}
  COMMENT "Staging SherDroidd branding assets"
  VERBATIM)
add_custom_target(sherdroidd_branding ALL DEPENDS "${SHERDROIDD_ICON_ICO}")

add_library(sherdroidd_posix_host STATIC
  src/platform/windows/posix_compat/posix_compat.cc
)
sherdroidd_target(sherdroidd_posix_host)
target_include_directories(sherdroidd_posix_host PUBLIC
  "${CMAKE_SOURCE_DIR}/src/platform/windows/posix_compat/include")

include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddLinker.cmake)

add_library(sherdroidd_bionic_runtime STATIC
  src/bionic/runtime.cc
  src/bionic/memory.cc
  src/bionic/wake_trace.cc
)
sherdroidd_target(sherdroidd_bionic_runtime)
target_link_libraries(sherdroidd_bionic_runtime PUBLIC sherdroidd_platform_windows ws2_32 synchronization)

include(CTest)
if(BUILD_TESTING)
  include(FetchContent)
  FetchContent_Declare(
    googletest
    URL https://github.com/google/googletest/archive/refs/tags/v1.14.0.zip
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
  )
  set(INSTALL_GTEST OFF CACHE BOOL "" FORCE)
  set(gtest_force_shared_crt OFF CACHE BOOL "" FORCE)
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
  FetchContent_MakeAvailable(googletest)
  include(GoogleTest)
  add_subdirectory(tests/windows)
endif()

option(SHERDROIDD_WITH_JNI "Build the JNI layer (libjnivm on System V tables)" ON)
option(SHERDROIDD_WITH_VULKAN "Build the Vulkan System V thunks" ON)
option(SHERDROIDD_WITH_APK "Build APK validation and installation" ON)
option(SHERDROIDD_WITH_LAUNCHER "Build the SherDroidd.exe launcher" ON)

if(SHERDROIDD_WITH_JNI)
  include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddJni.cmake OPTIONAL)
endif()

if(SHERDROIDD_WITH_VULKAN)
  include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddVulkan.cmake OPTIONAL)
endif()

if(SHERDROIDD_WITH_APK)
  include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddApk.cmake OPTIONAL)
endif()

include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddFflags.cmake)

if(SHERDROIDD_WITH_LAUNCHER)
  include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddLauncher.cmake OPTIONAL)
endif()

include(${CMAKE_SOURCE_DIR}/cmake/bionic/SherDroiddBionicDomain.cmake)
sherdroidd_bionic_domain(text)
sherdroidd_bionic_domain(core DEPENDS sherdroidd_bionic_text sherdroidd_bionic_threads)
sherdroidd_bionic_domain(format DEPENDS sherdroidd_bionic_text sherdroidd_bionic_threads)
sherdroidd_bionic_domain(threads DEPENDS sherdroidd_bionic_text sherdroidd_bionic_core)
sherdroidd_bionic_domain(files DEPENDS sherdroidd_bionic_text sherdroidd_bionic_format sherdroidd_bionic_threads sherdroidd_bionic_core)
sherdroidd_bionic_domain(net DEPENDS sherdroidd_bionic_text sherdroidd_bionic_threads sherdroidd_bionic_files sherdroidd_bionic_core)
if(TARGET sherdroidd_bionic_files_test AND TARGET sherdroidd_bionic_net)
  target_link_libraries(sherdroidd_bionic_files_test PRIVATE sherdroidd_bionic_net)
endif()
sherdroidd_bionic_domain(mm DEPENDS sherdroidd_bionic_text sherdroidd_bionic_core sherdroidd_bionic_files)
if(TARGET sherdroidd_bionic_net)
  target_link_libraries(sherdroidd_bionic_net PUBLIC ws2_32 iphlpapi)
endif()

add_library(sherdroidd_bionic STATIC src/bionic/export_table.cc src/bionic/guest_ext.cc
  src/bionic/dns_config_windows.cc src/bionic/raw_syscalls.cc src/bionic/guest_program.cc)
target_compile_definitions(sherdroidd_bionic PUBLIC SHERDROIDD_BIONIC_GUEST_EXT_LINKED=1)
sherdroidd_target(sherdroidd_bionic)
target_link_libraries(sherdroidd_bionic PUBLIC
  sherdroidd_bionic_runtime sherdroidd_linker iphlpapi ws2_32
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_text>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_core>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_format>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_threads>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_files>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_net>"
  "$<TARGET_NAME_IF_EXISTS:sherdroidd_bionic_mm>")

if(BUILD_TESTING)
  add_executable(sherdroidd_guest_suite_test tests/windows/guest_suite_test.cc tests/windows/guest_resolver_test.cc)
  sherdroidd_target(sherdroidd_guest_suite_test)
  target_link_libraries(sherdroidd_guest_suite_test PRIVATE sherdroidd_bionic GTest::gtest)
  target_compile_definitions(sherdroidd_guest_suite_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}"
    SHERDROIDD_GUEST_RUNTIME_DIR="${SHERDROIDD_GUEST_RUNTIME_DIR}")
  add_test(NAME sherdroidd_guest_suite COMMAND sherdroidd_guest_suite_test)

  add_executable(sherdroidd_guest_run tests/windows/guest_run.cc)
  sherdroidd_target(sherdroidd_guest_run)
  target_link_libraries(sherdroidd_guest_run PRIVATE sherdroidd_bionic)
  target_compile_definitions(sherdroidd_guest_run PRIVATE
    SHERDROIDD_GUEST_RUNTIME_DIR="${SHERDROIDD_GUEST_RUNTIME_DIR}")

  sherdroidd_gtest(sherdroidd_dns_config_test tests/windows/dns_config_test.cc)
  target_link_libraries(sherdroidd_dns_config_test PRIVATE sherdroidd_bionic)

  sherdroidd_gtest(sherdroidd_raw_syscalls_libc_test tests/windows/raw_syscalls_libc_test.cc)
  target_link_libraries(sherdroidd_raw_syscalls_libc_test PRIVATE sherdroidd_bionic)
endif()

if(EXISTS "${CMAKE_SOURCE_DIR}/benchmarks/abi_overhead_bench.cc")
  add_executable(sherdroidd_abi_overhead_bench benchmarks/abi_overhead_bench.cc)
  sherdroidd_target(sherdroidd_abi_overhead_bench)
  target_link_libraries(sherdroidd_abi_overhead_bench PRIVATE sherdroidd_linker sherdroidd_bionic_runtime)
  target_compile_definitions(sherdroidd_abi_overhead_bench PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")
endif()

include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddRuntime.cmake)
include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddWindowInput.cmake)
include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddWebView.cmake)
include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddAudio.cmake)
include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddAndroid.cmake)
