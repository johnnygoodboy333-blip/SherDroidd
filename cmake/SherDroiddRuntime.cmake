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

add_library(sherdroidd_runtime_mocktail STATIC
  src/runtime/environment.cc
  src/runtime/command_line.cc
  src/runtime/device_profile.cc
  src/runtime/device_memory_profile.cc
  src/runtime/runtime_config.cc
  src/runtime/runtime_config_bootstrap.cc
  src/runtime/runtime_config_file.cc
  src/runtime/runtime_paths.cc
  src/runtime/session_log.cc
  src/runtime/session_log_windows.cc
  src/runtime/performance_policy.cc
  src/runtime/frame_rate_policy.cc
  src/runtime/crash_report_policy.cc
  src/runtime/roblox_desktop_app_policy.cc
  src/runtime/texture_memory_policy.cc
  src/runtime/http_client_policy.cc
  src/runtime/memory_limit.cc
  src/runtime/process_diagnostics.cc
  src/services/client_settings_service.cc
  src/services/auth_service.cc
  src/sherdroidd_runtime/game_mode_policy_windows.cc
)
sherdroidd_target(sherdroidd_runtime_mocktail)
target_include_directories(sherdroidd_runtime_mocktail PUBLIC
  "${CMAKE_SOURCE_DIR}/include"
  "${CMAKE_SOURCE_DIR}/src")
target_compile_definitions(sherdroidd_runtime_mocktail PRIVATE
  "MOCKTAIL_PROJECT_VERSION=\"${PROJECT_VERSION}\""
  "MOCKTAIL_BUILD_GIT_COMMIT=\"${MOCKTAIL_BUILD_GIT_COMMIT}\""
  "MOCKTAIL_BUILD_GIT_DIRTY=\"${MOCKTAIL_BUILD_GIT_DIRTY}\""
  "MOCKTAIL_BUILD_TYPE=\"$<CONFIG>\""
  "MOCKTAIL_DISCORD_APPLICATION_ID=\"${MOCKTAIL_DISCORD_APPLICATION_ID}\"")
target_link_libraries(sherdroidd_runtime_mocktail PUBLIC nlohmann_json::nlohmann_json psapi user32 shell32 ole32)

add_library(sherdroidd_runtime_core STATIC
  src/sherdroidd_runtime/background_window.cc
  src/sherdroidd_runtime/cli.cc
  src/sherdroidd_runtime/elf_dynamic.cc
  src/sherdroidd_runtime/graphics_share.cc
  src/sherdroidd_runtime/guest_environment.cc
  src/sherdroidd_runtime/guest_symbolizer.cc
  src/sherdroidd_runtime/host_log.cc
  src/sherdroidd_runtime/import_check.cc
  src/sherdroidd_runtime/link_joins.cc
  src/sherdroidd_runtime/network_trace.cc
  src/sherdroidd_runtime/payload.cc
  src/sherdroidd_runtime/process_tuning.cc
  src/sherdroidd_runtime/relaunch.cc
  src/sherdroidd_runtime/runtime_flags.cc
  src/sherdroidd_runtime/runtime_main.cc
  src/sherdroidd_runtime/text.cc
  src/sherdroidd_runtime/winhttp_client.cc
)
sherdroidd_target(sherdroidd_runtime_core)
target_link_libraries(sherdroidd_runtime_core PUBLIC
  sherdroidd_runtime_mocktail sherdroidd_bionic sherdroidd_fflags sherdroidd_platform_windows avrt winmm winhttp crypt32)
if(TARGET sherdroidd_vulkan)
  target_sources(sherdroidd_runtime_core PRIVATE src/sherdroidd_runtime/gpu_memory.cc)
  target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_vulkan)
  target_link_libraries(sherdroidd_runtime_core PRIVATE dxgi)
  target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_VULKAN=1)
endif()
if(TARGET sherdroidd_jnivm)
  target_sources(sherdroidd_runtime_core PRIVATE
    src/sherdroidd_runtime/account_book.cc
    src/sherdroidd_runtime/account_use.cc
    src/sherdroidd_runtime/app_restart.cc
    src/sherdroidd_runtime/kept_cookies.cc
    src/sherdroidd_runtime/roblox_startup.cc
    src/sherdroidd_runtime/sign_in_identity.cc
    src/sherdroidd_runtime/roblox_session_store.cc)
  target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_jnivm)
  target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_JNI=1)
endif()
get_target_property(_sherdroidd_bionic_sources sherdroidd_bionic SOURCES)
if(NOT _sherdroidd_bionic_sources MATCHES "guest_ext\\.cc")
  target_sources(sherdroidd_runtime_core PRIVATE src/bionic/guest_ext.cc)
endif()

add_library(sherdroidd_runtime_host STATIC
  src/sherdroidd_core/core_api.cc
  src/sherdroidd_runtime/host_main.cc
)
sherdroidd_target(sherdroidd_runtime_host)
target_include_directories(sherdroidd_runtime_host PUBLIC "${CMAKE_SOURCE_DIR}/include" "${CMAKE_SOURCE_DIR}/src")
target_compile_definitions(sherdroidd_runtime_host PRIVATE
  "SHERDROIDD_CORE_BUILD=\"${MOCKTAIL_BUILD_GIT_COMMIT} $<CONFIG> clang ${CMAKE_CXX_COMPILER_VERSION}\"")
target_link_libraries(sherdroidd_runtime_host PUBLIC sherdroidd_runtime_core shell32)

if(BUILD_TESTING)
  enable_language(RC)
  file(TO_NATIVE_PATH "${SHERDROIDD_ICON_ICO}" _sherdroidd_runtime_rc_icon)
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_ICON "${_sherdroidd_runtime_rc_icon}")
  set(SHERDROIDD_RC_VERSION_MAJOR ${PROJECT_VERSION_MAJOR})
  set(SHERDROIDD_RC_VERSION_MINOR ${PROJECT_VERSION_MINOR})
  set(SHERDROIDD_RC_VERSION_PATCH ${PROJECT_VERSION_PATCH})
  set(SHERDROIDD_RUNTIME_RC "${CMAKE_BINARY_DIR}/sherdroidd-runtime.rc")
  configure_file("${CMAKE_SOURCE_DIR}/src/sherdroidd_runtime/sherdroidd-runtime.rc.in" "${SHERDROIDD_RUNTIME_RC}" @ONLY)
  set_source_files_properties("${SHERDROIDD_RUNTIME_RC}" PROPERTIES OBJECT_DEPENDS "${SHERDROIDD_ICON_ICO}")
  add_executable(sherdroidd_runtime src/sherdroidd_runtime/host_entry.cc "${SHERDROIDD_RUNTIME_RC}")
  sherdroidd_target(sherdroidd_runtime)
  set_target_properties(sherdroidd_runtime PROPERTIES OUTPUT_NAME sherdroidd-runtime)
  target_link_libraries(sherdroidd_runtime PRIVATE sherdroidd_runtime_host)
  add_dependencies(sherdroidd_runtime sherdroidd_branding)
  target_link_options(sherdroidd_runtime PRIVATE /SUBSYSTEM:WINDOWS /ENTRY:wmainCRTStartup /STACK:16777216)
endif()

if(SHERDROIDD_GUEST_RUNTIME_DIR AND IS_DIRECTORY "${SHERDROIDD_GUEST_RUNTIME_DIR}")
  file(GLOB _sherdroidd_guest_runtime_libraries "${SHERDROIDD_GUEST_RUNTIME_DIR}/*.so")
  if(_sherdroidd_guest_runtime_libraries)
    add_custom_target(sherdroidd_guest_runtime_folder ALL
      COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_BINARY_DIR}/guest-runtime"
      COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${_sherdroidd_guest_runtime_libraries}
              "${CMAKE_BINARY_DIR}/guest-runtime"
      COMMENT "Copying the guest runtime libraries to guest-runtime"
      VERBATIM)
    if(TARGET sherdroidd_runtime)
      add_dependencies(sherdroidd_runtime sherdroidd_guest_runtime_folder)
    endif()
  endif()
endif()

if(NOT BUILD_TESTING)
  return()
endif()

set(SHERDROIDD_RUNTIME_TESTS "${CMAKE_SOURCE_DIR}/tests/windows/runtime")

sherdroidd_gtest(sherdroidd_runtime_mocktail_policy_test
  tests/frame_rate_policy_test.cc
  tests/http_client_policy_test.cc
  tests/texture_memory_policy_test.cc
  tests/crash_report_policy_test.cc
  tests/performance_policy_test.cc)
target_link_libraries(sherdroidd_runtime_mocktail_policy_test PRIVATE sherdroidd_runtime_mocktail)
set_source_files_properties(tests/crash_report_policy_test.cc PROPERTIES
  COMPILE_OPTIONS "/FI${SHERDROIDD_RUNTIME_TESTS}/mocktail_test_compat.h")

sherdroidd_gtest(sherdroidd_runtime_test
  "${SHERDROIDD_RUNTIME_TESTS}/background_window_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/cli_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/config_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/graphics_share_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/network_trace_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/policy_flags_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/process_tuning_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/relaunch_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/session_log_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/guest_runtime_test.cc"
  "${SHERDROIDD_RUNTIME_TESTS}/core_host_test.cc")
target_link_libraries(sherdroidd_runtime_test PRIVATE sherdroidd_runtime_core)
if(TARGET sherdroidd_vulkan)
  target_sources(sherdroidd_runtime_test PRIVATE "${SHERDROIDD_RUNTIME_TESTS}/graphics_cards_test.cc")
endif()
add_dependencies(sherdroidd_runtime_test sherdroidd_runtime)
target_compile_definitions(sherdroidd_runtime_test PRIVATE
  "SHERDROIDD_SOURCE_DIR_DEFINE=\"${CMAKE_SOURCE_DIR}\""
  "SHERDROIDD_GUEST_TEST_DIR=\"${SHERDROIDD_GUEST_TEST_DIR}\""
  "SHERDROIDD_GUEST_RUNTIME_DIR=\"${SHERDROIDD_GUEST_RUNTIME_DIR}\""
  "SHERDROIDD_RUNTIME_EXE=\"$<TARGET_FILE:sherdroidd_runtime>\"")

if(TARGET sherdroidd_jnivm)
  sherdroidd_gtest(sherdroidd_runtime_identity_test
    tests/auth_service_test.cc
    "${SHERDROIDD_RUNTIME_TESTS}/account_book_test.cc"
    "${SHERDROIDD_RUNTIME_TESTS}/account_use_test.cc"
    "${SHERDROIDD_RUNTIME_TESTS}/app_restart_test.cc"
    "${SHERDROIDD_RUNTIME_TESTS}/kept_cookies_test.cc"
    "${SHERDROIDD_RUNTIME_TESTS}/sign_in_identity_test.cc")
  target_link_libraries(sherdroidd_runtime_identity_test PRIVATE sherdroidd_runtime_core)
endif()
