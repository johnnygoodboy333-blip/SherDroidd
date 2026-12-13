# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

if(NOT SHERDROIDD_LAUNCHER_ROOT)
  set(SHERDROIDD_LAUNCHER_ROOT "${CMAKE_SOURCE_DIR}")
endif()
set(SHERDROIDD_LAUNCHER_DIR "${SHERDROIDD_LAUNCHER_ROOT}/launcher")
set(_sherdroidd_launcher_tests "${SHERDROIDD_LAUNCHER_ROOT}/tests/windows/launcher")

add_library(sherdroidd_launcher_core STATIC
  ${SHERDROIDD_LAUNCHER_DIR}/core/accounts.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/activity.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/apk_component.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/asset_put_back.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/audio_devices.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/bundle.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/cache_cleaner.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/config.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/crash_logs.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/diagnostics.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/fflags_file.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/game_shortcuts.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/global_settings.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/i18n.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/installer.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/instance.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/instances.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/json.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/link_request.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/paths.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/mods.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/notices.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/process.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/releases.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/shortcuts.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/roblox_download.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/roblox_links.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/roblox_update.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/sha256.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/shared_settings.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/sqlite.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/update.cc
  ${SHERDROIDD_LAUNCHER_DIR}/core/util.cc
  ${SHERDROIDD_LAUNCHER_ROOT}/src/platform/windows/unix_mode.cc
)
sherdroidd_target(sherdroidd_launcher_core)
target_include_directories(sherdroidd_launcher_core
  PUBLIC "${SHERDROIDD_LAUNCHER_DIR}"
  PRIVATE "${SHERDROIDD_LAUNCHER_ROOT}/src"
  PRIVATE "${SHERDROIDD_LAUNCHER_ROOT}/third_party/Vulkan-Headers/include")
target_link_libraries(sherdroidd_launcher_core PUBLIC
  bcrypt winhttp dxgi ole32 oleaut32 shell32 shlwapi advapi32 propsys uuid xmllite windowscodecs version)
include(${SHERDROIDD_LAUNCHER_ROOT}/cmake/SherDroiddLaunchLink.cmake)
target_link_libraries(sherdroidd_launcher_core PUBLIC sherdroidd_roblox_launch_link)
if(BUILD_TESTING)
  target_compile_definitions(sherdroidd_launcher_core PRIVATE SHERDROIDD_SOURCE_DIR="${SHERDROIDD_LAUNCHER_ROOT}")
endif()

set(SHERDROIDD_DISCORD_APPLICATION_ID "1575125962696171631" CACHE STRING
  "Discord application ID for SherDroidd's Rich Presence (empty: none)")
if(NOT SHERDROIDD_DISCORD_APPLICATION_ID STREQUAL "" AND
   NOT SHERDROIDD_DISCORD_APPLICATION_ID MATCHES "^[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]([0-9]?[0-9]?[0-9]?)$")
  message(FATAL_ERROR "SHERDROIDD_DISCORD_APPLICATION_ID must be empty or a Discord application ID (17 to 20 digits)")
endif()
target_compile_definitions(sherdroidd_launcher_core PRIVATE
  SHERDROIDD_DISCORD_APPLICATION_ID="${SHERDROIDD_DISCORD_APPLICATION_ID}")

if(TARGET sherdroidd_apk_download)
  target_link_libraries(sherdroidd_launcher_core PUBLIC sherdroidd_apk_download)
  target_compile_definitions(sherdroidd_launcher_core PRIVATE SHERDROIDD_WITH_ROBLOX_DOWNLOAD=1)
endif()

if(TARGET sherdroidd_apk_tool)
  target_compile_definitions(sherdroidd_launcher_core PRIVATE
    SHERDROIDD_APK_TOOL_NAME="$<TARGET_FILE_NAME:sherdroidd_apk_tool>"
    SHERDROIDD_APK_TOOL_BUILD_PATH="$<TARGET_FILE:sherdroidd_apk_tool>")
  add_dependencies(sherdroidd_launcher_core sherdroidd_apk_tool)
  message(STATUS "SherDroidd launcher: APK component sherdroidd_apk_tool found")
else()
  message(STATUS "SherDroidd launcher: APK component (sherdroidd_apk_tool) not available; "
                 "Install APK will report it as not built")
endif()

if(EXISTS "${SHERDROIDD_LAUNCHER_DIR}/ui/app.cc")
  add_library(sherdroidd_launcher_ui STATIC
    ${SHERDROIDD_LAUNCHER_DIR}/home.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop_flags.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop_global.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop_about.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop_install.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop_shortcuts.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/accessibility.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/account_list.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/account_picker.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/app.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/app_extras.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/app_links.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/app_roblox.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/installer_pages.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/launch_menu.cc
  ${SHERDROIDD_LAUNCHER_DIR}/ui/launch_progress.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/pages.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/pages_extras.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/pages_activity.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/pages_roblox.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/lucide.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/renderer.cc
    ${SHERDROIDD_LAUNCHER_DIR}/ui/ui.cc
  )
  sherdroidd_target(sherdroidd_launcher_ui)
  target_link_libraries(sherdroidd_launcher_ui PUBLIC
    sherdroidd_launcher_core sherdroidd_fflags d2d1 dwrite windowscodecs dwmapi uxtheme oleacc comctl32 comdlg32 gdi32 user32)
  if(BUILD_TESTING)
    target_compile_definitions(sherdroidd_launcher_ui PRIVATE
      SHERDROIDD_SOURCE_DIR="${SHERDROIDD_LAUNCHER_ROOT}")
  endif()

  set(_sherdroidd_download_package_svg "${SHERDROIDD_LAUNCHER_DIR}/assets/roblox-download-package.svg")
  set(_sherdroidd_download_package_png "${CMAKE_BINARY_DIR}/launcher/roblox-download-package.png")
  add_custom_command(
    OUTPUT "${_sherdroidd_download_package_png}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/launcher"
    COMMAND sherdroidd_svg_rasterize png "${_sherdroidd_download_package_svg}" "${_sherdroidd_download_package_png}" 128
    DEPENDS sherdroidd_svg_rasterize "${_sherdroidd_download_package_svg}"
    COMMENT "Rendering the Roblox download package icon"
    VERBATIM)
  add_custom_target(sherdroidd_launcher_artwork DEPENDS "${_sherdroidd_download_package_png}")

  include("${SHERDROIDD_LAUNCHER_ROOT}/cmake/SherDroiddDesktop.cmake")
  enable_language(RC)
  file(TO_NATIVE_PATH "${SHERDROIDD_ICON_ICO}" _sherdroidd_rc_icon)
  file(TO_NATIVE_PATH "${SHERDROIDD_BRANDING_DIR}/sherdroidd-logo-886x320.png" _sherdroidd_rc_logo)
  file(TO_NATIVE_PATH "${SHERDROIDD_BRANDING_DIR}/sherdroidd-icon-256.png" _sherdroidd_rc_icon_png)
  file(TO_NATIVE_PATH "${_sherdroidd_download_package_png}" _sherdroidd_rc_download_package)
  file(TO_NATIVE_PATH "${SHERDROIDD_LAUNCHER_ROOT}/THIRD_PARTY_NOTICES.txt" _sherdroidd_rc_notices)
  file(TO_NATIVE_PATH "${SHERDROIDD_LAUNCHER_ROOT}/LICENSE" _sherdroidd_rc_license)
  set(SHERDROIDD_RC_BUNDLE "")
  set(_sherdroidd_rc_bundle_files "")
  set(_sherdroidd_bundle_entries
    "140|${_desktop_exe}"
    "130|${SHERDROIDD_LAUNCHER_ROOT}/config/roblox_signing_certificates.json"
    "131|${SHERDROIDD_LAUNCHER_ROOT}/config/roblox_compatibility.json"
    "132|${SHERDROIDD_LAUNCHER_ROOT}/config/roblox_download_sources.json")
  if(SHERDROIDD_GUEST_RUNTIME_DIR AND EXISTS "${SHERDROIDD_GUEST_RUNTIME_DIR}/libsherdroidd-extension.so"
     AND EXISTS "${SHERDROIDD_GUEST_RUNTIME_DIR}/libz.so")
    list(APPEND _sherdroidd_bundle_entries
      "120|${SHERDROIDD_GUEST_RUNTIME_DIR}/libsherdroidd-extension.so"
      "121|${SHERDROIDD_GUEST_RUNTIME_DIR}/libz.so")
  else()
    message(WARNING "SherDroidd.exe is built without the guest runtime libraries and cannot start Roblox: "
                    "build them with tools/build_guest_runtime.ps1 and set SHERDROIDD_GUEST_RUNTIME_DIR")
  endif()
  set(_sherdroidd_locale_id 200)
  foreach(_code IN ITEMS en-US pt-BR es-ES ru-RU id-ID fr-FR de-DE tr-TR pl-PL vi-VN th-TH ja-JP ko-KR zh-CN zh-TW ar-SA)
    list(APPEND _sherdroidd_bundle_entries "${_sherdroidd_locale_id}|${SHERDROIDD_LAUNCHER_ROOT}/locales/${_code}.json")
    math(EXPR _sherdroidd_locale_id "${_sherdroidd_locale_id} + 1")
  endforeach()
  foreach(_entry IN LISTS _sherdroidd_bundle_entries)
    string(REPLACE "|" ";" _parts "${_entry}")
    list(GET _parts 0 _id)
    list(GET _parts 1 _file)
    file(TO_NATIVE_PATH "${_file}" _native)
    string(REPLACE "\\" "\\\\" _native "${_native}")
    string(APPEND SHERDROIDD_RC_BUNDLE "${_id} RCDATA \"${_native}\"\n")
    list(APPEND _sherdroidd_rc_bundle_files "${_file}")
  endforeach()
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_ICON "${_sherdroidd_rc_icon}")
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_LOGO "${_sherdroidd_rc_logo}")
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_ICON_PNG "${_sherdroidd_rc_icon_png}")
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_DOWNLOAD_PACKAGE "${_sherdroidd_rc_download_package}")
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_NOTICES "${_sherdroidd_rc_notices}")
  string(REPLACE "\\" "\\\\" SHERDROIDD_RC_LICENSE "${_sherdroidd_rc_license}")
  set(SHERDROIDD_RC_VERSION_MAJOR ${PROJECT_VERSION_MAJOR})
  set(SHERDROIDD_RC_VERSION_MINOR ${PROJECT_VERSION_MINOR})
  set(SHERDROIDD_RC_VERSION_PATCH ${PROJECT_VERSION_PATCH})
  set(SHERDROIDD_LAUNCHER_RC "${CMAKE_BINARY_DIR}/launcher/SherDroidd.rc")
  configure_file("${SHERDROIDD_LAUNCHER_DIR}/SherDroidd.rc.in" "${SHERDROIDD_LAUNCHER_RC}" @ONLY)
  set_source_files_properties("${SHERDROIDD_LAUNCHER_RC}" PROPERTIES
    OBJECT_DEPENDS "${SHERDROIDD_ICON_ICO};${SHERDROIDD_BRANDING_DIR}/sherdroidd-logo-886x320.png;${SHERDROIDD_BRANDING_DIR}/sherdroidd-icon-256.png;${_sherdroidd_download_package_png};${SHERDROIDD_LAUNCHER_ROOT}/THIRD_PARTY_NOTICES.txt;${SHERDROIDD_LAUNCHER_ROOT}/LICENSE;${_sherdroidd_rc_bundle_files}")

  add_executable(sherdroidd_launcher WIN32
    ${SHERDROIDD_LAUNCHER_DIR}/main.cc
    ${SHERDROIDD_LAUNCHER_DIR}/desktop.cc
    "${SHERDROIDD_LAUNCHER_RC}"
    ${SHERDROIDD_LAUNCHER_DIR}/SherDroidd.manifest)
  sherdroidd_target(sherdroidd_launcher)
  set_target_properties(sherdroidd_launcher PROPERTIES OUTPUT_NAME SherDroidd)
  target_include_directories(sherdroidd_launcher PRIVATE "${SHERDROIDD_LAUNCHER_ROOT}/src")
  target_link_libraries(sherdroidd_launcher PRIVATE sherdroidd_launcher_ui sherdroidd_runtime_host sherdroidd_apk_tool_lib shell32)
  add_dependencies(sherdroidd_launcher sherdroidd_desktop)
  target_link_options(sherdroidd_launcher PRIVATE /STACK:16777216)
  add_dependencies(sherdroidd_launcher sherdroidd_branding sherdroidd_launcher_artwork)
endif()

if(BUILD_TESTING)
  sherdroidd_gtest(sherdroidd_launcher_core_test
    ${_sherdroidd_launcher_tests}/accounts_test.cc
    ${_sherdroidd_launcher_tests}/activity_test.cc
    ${_sherdroidd_launcher_tests}/asset_put_back_test.cc
    ${_sherdroidd_launcher_tests}/core_test.cc
    ${_sherdroidd_launcher_tests}/update_test.cc
    ${_sherdroidd_launcher_tests}/diagnostics_test.cc
    ${_sherdroidd_launcher_tests}/roblox_features_test.cc
    ${_sherdroidd_launcher_tests}/roblox_update_test.cc
    ${_sherdroidd_launcher_tests}/roblox_links_test.cc
    ${_sherdroidd_launcher_tests}/instance_test.cc
    ${_sherdroidd_launcher_tests}/link_request_test.cc
    ${_sherdroidd_launcher_tests}/instances_test.cc
    ${_sherdroidd_launcher_tests}/shared_settings_test.cc
    ${_sherdroidd_launcher_tests}/i18n_test.cc
    ${_sherdroidd_launcher_tests}/installer_test.cc
    ${_sherdroidd_launcher_tests}/releases_test.cc
    ${_sherdroidd_launcher_tests}/mods_shortcuts_test.cc
    ${_sherdroidd_launcher_tests}/notices_test.cc)
  target_link_libraries(sherdroidd_launcher_core_test PRIVATE sherdroidd_launcher_core)
  if(TARGET sherdroidd_minizip_writer)
    target_link_libraries(sherdroidd_launcher_core_test PRIVATE sherdroidd_minizip_writer)
    target_include_directories(sherdroidd_launcher_core_test PRIVATE
      "${SHERDROIDD_LAUNCHER_ROOT}/tests/windows/apk" "${SHERDROIDD_LAUNCHER_ROOT}/src")
  endif()
  target_compile_definitions(sherdroidd_launcher_core_test PRIVATE SHERDROIDD_SOURCE_DIR="${SHERDROIDD_LAUNCHER_ROOT}")
  if(TARGET sherdroidd_apk_download)
    target_compile_definitions(sherdroidd_launcher_core_test PRIVATE SHERDROIDD_WITH_ROBLOX_DOWNLOAD=1)
  endif()
  find_package(Python3 COMPONENTS Interpreter QUIET)
  if(Python3_Interpreter_FOUND)
    add_test(NAME sherdroidd_locales_up_to_date
      COMMAND "${Python3_EXECUTABLE}" "${SHERDROIDD_LAUNCHER_ROOT}/tools/gen_locales.py" --check --complete
      WORKING_DIRECTORY "${SHERDROIDD_LAUNCHER_ROOT}")
  endif()
  if(TARGET sherdroidd_apk_fixtures)
    add_dependencies(sherdroidd_launcher_core_test sherdroidd_apk_fixtures)
    target_compile_definitions(sherdroidd_launcher_core_test PRIVATE
      SHERDROIDD_APK_FIXTURE_DIR="${SHERDROIDD_APK_FIXTURE_DIR}")
  endif()

  if(TARGET sherdroidd_launcher_ui)
    set(SHERDROIDD_GTEST_RESOURCE_LOCK sherdroidd_launcher_windows)
    sherdroidd_gtest(sherdroidd_launcher_ui_test
      ${_sherdroidd_launcher_tests}/ui_smoke_test.cc
      ${_sherdroidd_launcher_tests}/desktop_flags_test.cc
      ${_sherdroidd_launcher_tests}/desktop_global_test.cc
      ${_sherdroidd_launcher_tests}/desktop_about_test.cc
      ${_sherdroidd_launcher_tests}/desktop_install_test.cc
      ${_sherdroidd_launcher_tests}/launch_menu_test.cc
      ${_sherdroidd_launcher_tests}/motion_test.cc
      ${_sherdroidd_launcher_tests}/lucide_test.cc
      "${SHERDROIDD_LAUNCHER_RC}"
      ${SHERDROIDD_LAUNCHER_DIR}/SherDroidd.manifest)
    unset(SHERDROIDD_GTEST_RESOURCE_LOCK)
    target_link_libraries(sherdroidd_launcher_ui_test PRIVATE sherdroidd_launcher_ui)
    add_dependencies(sherdroidd_launcher_ui_test sherdroidd_branding sherdroidd_launcher_artwork sherdroidd_launcher)
    target_compile_definitions(sherdroidd_launcher_ui_test PRIVATE
      SHERDROIDD_LAUNCHER_SCREENSHOT_DIR="${CMAKE_BINARY_DIR}/launcher-screenshots")
  endif()
endif()
