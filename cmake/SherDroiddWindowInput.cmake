# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

include(FetchContent)

if(NOT TARGET sherdroidd_utf8proc)
  FetchContent_Declare(
    sherdroidd_utf8proc_src
    URL https://github.com/JuliaStrings/utf8proc/archive/refs/tags/v2.9.0.tar.gz
    URL_HASH SHA256=18c1626e9fc5a2e192311e36b3010bfc698078f692888940f1fa150547abb0c1
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
    SOURCE_SUBDIR sherdroidd-not-a-cmake-project
  )
  FetchContent_MakeAvailable(sherdroidd_utf8proc_src)
  add_library(sherdroidd_utf8proc STATIC "${sherdroidd_utf8proc_src_SOURCE_DIR}/utf8proc.c")
  set_target_properties(sherdroidd_utf8proc PROPERTIES
    MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
  target_compile_definitions(sherdroidd_utf8proc PUBLIC UTF8PROC_STATIC)
  target_compile_options(sherdroidd_utf8proc PRIVATE /W0 /utf-8
    $<$<CONFIG:Release,RelWithDebInfo>:/O2>)
  target_include_directories(sherdroidd_utf8proc PUBLIC "${sherdroidd_utf8proc_src_SOURCE_DIR}")
endif()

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

add_library(sherdroidd_overlay_settings STATIC src/window/game_overlay_settings.cc)
sherdroidd_target(sherdroidd_overlay_settings)
target_include_directories(sherdroidd_overlay_settings PUBLIC "${CMAKE_SOURCE_DIR}/src")
target_link_libraries(sherdroidd_overlay_settings PRIVATE nlohmann_json::nlohmann_json)
if(TARGET sherdroidd_launcher_ui)
  target_link_libraries(sherdroidd_launcher_ui PUBLIC sherdroidd_overlay_settings)
endif()

add_library(sherdroidd_window STATIC
  src/window/game_overlay.cc
  src/window/game_overlay_ping.cc
  src/window/hud_widget_painter.cc
  src/window/metrics_hud.cc
  src/window/overlay_crosshair_editor.cc
  src/window/overlay_surface.cc
  src/window/crosshair_hud.cc
  src/window/window_pointer_capture_owner.cc
  src/window/window_text_input_owner.cc
  src/window/window_resize_readiness_gate.cc
  src/window/window_surface_lifecycle.cc
  src/window/window_fullscreen_request_gate.cc
  src/window/roblox_fullscreen_menu_request_gate.cc
  src/window/window_state_store.cc
  src/window/win32_keyboard.cc
  src/window/win32_gamepad.cc
  src/window/win32_text_input.cc
  src/window/win32_text_clipboard.cc
  src/window/win32_game_window.cc
  src/window/win32_window_api.cc
)
sherdroidd_target(sherdroidd_window)
target_include_directories(sherdroidd_window PUBLIC
  "${CMAKE_SOURCE_DIR}/src"
  "${CMAKE_SOURCE_DIR}/include"
  "${CMAKE_SOURCE_DIR}/src/window/sdl3_compat")
target_link_libraries(sherdroidd_window
  PUBLIC sherdroidd_fflags nlohmann_json::nlohmann_json
  PRIVATE user32 gdi32 imm32 dwmapi d2d1 dwrite d3d11 dxgi dcomp ole32 windowscodecs comdlg32 iphlpapi sherdroidd_overlay_settings)
include("${CMAKE_CURRENT_LIST_DIR}/SherDroiddSkyThumbnails.cmake")

add_library(sherdroidd_input_runtime STATIC
  src/runtime/roblox_input_router.cc
  src/runtime/roblox_gamepad_input.cc
  src/runtime/roblox_text_editor.cc
  src/runtime/roblox_text_display_state.cc
  src/runtime/roblox_text_font_resolver.cc
  src/runtime/roblox_text_surface_overlay_windows.cc
  src/window/win32_text_overlay_window.cc
)
sherdroidd_target(sherdroidd_input_runtime)
target_link_libraries(sherdroidd_input_runtime
  PUBLIC sherdroidd_window sherdroidd_utf8proc
  PRIVATE d2d1 dwrite user32 gdi32)

if(TARGET sherdroidd_jnivm)
  add_library(sherdroidd_roblox_input STATIC
    src/runtime/owned_pthread.cc
    src/runtime/game_session_coordinator.cc
    src/runtime/roblox_app_lifecycle.cc
    src/runtime/roblox_capability_resolver.cc
    src/runtime/roblox_game_session_native_adapter.cc
    src/runtime/roblox_native_text_box_info_reader.cc
    src/runtime/roblox_input_native_adapter.cc
    src/runtime/roblox_window_input_runtime.cc
    src/runtime/roblox_text_input_jni_bridge.cc
  )
  sherdroidd_target(sherdroidd_roblox_input)
  target_link_libraries(sherdroidd_roblox_input PUBLIC sherdroidd_input_runtime sherdroidd_jnivm sherdroidd_platform_windows)
endif()

if(TARGET sherdroidd_roblox_input)
  add_library(sherdroidd_roblox_experience STATIC
    src/runtime/roblox_experience_launch_bridge.cc
    src/runtime/roblox_fresh_game_launch_controller.cc
    src/window/window_game_surface_bridge.cc
    src/runtime/roblox_message_bus_request_bridge.cc
    src/runtime/roblox_account_protocol.cc
    src/runtime/roblox_permissions_bridge.cc
    src/runtime/roblox_call_protocol_bridge.cc
    src/runtime/roblox_web_view_bridge.cc
    src/runtime/roblox_browser_service_bridge.cc
    src/runtime/jnivm_platform_web_callbacks.cc
    src/runtime/webview_roblox_cookie.cc
    src/runtime/webview_helper_launcher.cc
    src/runtime/external_launch_broker.cc
    src/runtime/auth_runtime_composition.cc
    src/runtime/roblox_experience_composition.cc
  )
  sherdroidd_target(sherdroidd_roblox_experience)
  include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddLaunchLink.cmake)
  target_link_libraries(sherdroidd_roblox_experience PUBLIC
    sherdroidd_roblox_input sherdroidd_runtime_mocktail sherdroidd_utf8proc
    sherdroidd_roblox_launch_link nlohmann_json::nlohmann_json bcrypt)
endif()

if(TARGET sherdroidd_runtime_core)
  target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_input_runtime)
  if(TARGET sherdroidd_roblox_input)
    target_sources(sherdroidd_runtime_core PRIVATE
      src/sherdroidd_runtime/game_session.cc
      src/sherdroidd_runtime/stall_profiler.cc)
    target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_roblox_input)
    target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_WINDOW=1)
    if(TARGET sherdroidd_runtime_test)
      target_sources(sherdroidd_runtime_test PRIVATE tests/windows/runtime/frame_rate_cap_test.cc)
    endif()
  endif()
  if(TARGET sherdroidd_roblox_experience)
    include(${CMAKE_SOURCE_DIR}/cmake/SherDroiddDiscordRpc.cmake)
    target_sources(sherdroidd_runtime_core PRIVATE
      src/runtime/roblox_platform_web_symbols.cc
      src/sherdroidd_runtime/experience_session.cc
      src/sherdroidd_runtime/activity_journal.cc
      src/sherdroidd_runtime/server_region.cc
      src/sherdroidd_runtime/frame_times.cc
      src/sherdroidd_runtime/discord_presence.cc)
    target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_roblox_experience sherdroidd_discord_rpc)
    target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_EXPERIENCE=1)
  endif()
endif()

if(BUILD_TESTING)
  sherdroidd_gtest(sherdroidd_window_mocktail_test
    tests/input_pump_pacer_test.cc
    tests/roblox_fullscreen_menu_request_gate_test.cc
    tests/window_fullscreen_request_gate_test.cc
    tests/window_pointer_capture_owner_test.cc
    tests/window_resize_readiness_gate_test.cc
    tests/window_surface_lifecycle_test.cc
    tests/window_text_input_owner_test.cc
    tests/vulkan_surface_recovery_gate_test.cc
    tests/vulkan_present_observer_test.cc
    tests/vulkan_present_progress_gate_test.cc
    tests/roblox_gamepad_input_test.cc
    tests/roblox_text_editor_test.cc
    tests/roblox_text_display_state_test.cc)
  target_link_libraries(sherdroidd_window_mocktail_test PRIVATE sherdroidd_input_runtime)

  sherdroidd_gtest(sherdroidd_window_input_test
    tests/windows/window/game_overlay_test.cc
    tests/windows/window/game_overlay_ping_test.cc
    tests/windows/window/metrics_hud_test.cc
    tests/windows/window/crosshair_hud_test.cc
    tests/windows/window/keyboard_mapping_test.cc
    tests/windows/window/gamepad_mapping_test.cc
    tests/windows/window/game_window_test.cc
    tests/windows/window/window_state_store_windows_test.cc
    tests/windows/window/window_lifetime_test.cc
    tests/windows/window/text_overlay_window_test.cc)
  target_link_libraries(sherdroidd_window_input_test PRIVATE sherdroidd_input_runtime)

  if(TARGET sherdroidd_roblox_experience)
    sherdroidd_gtest(sherdroidd_roblox_experience_mocktail_test
      tests/game_session_coordinator_test.cc
      tests/roblox_game_session_native_adapter_test.cc
      tests/roblox_experience_launch_bridge_test.cc
      tests/roblox_fresh_game_launch_controller_test.cc
      tests/window_game_surface_bridge_test.cc
      tests/roblox_text_input_jni_bridge_test.cc)
    target_link_libraries(sherdroidd_roblox_experience_mocktail_test PRIVATE sherdroidd_roblox_experience)

    sherdroidd_gtest(sherdroidd_roblox_platform_test
      tests/roblox_experience_composition_test.cc
      tests/roblox_permissions_bridge_test.cc
      tests/roblox_web_view_bridge_test.cc
      tests/roblox_browser_service_bridge_test.cc
      tests/webview_roblox_cookie_test.cc
      tests/roblox_launch_uri_test.cc
      tests/windows/runtime/platform_protocols_test.cc)
    target_link_libraries(sherdroidd_roblox_platform_test PRIVATE sherdroidd_roblox_experience)

    if(TARGET sherdroidd_runtime_test)
      target_sources(sherdroidd_runtime_test PRIVATE
        tests/windows/runtime/link_joins_test.cc
        tests/windows/runtime/activity_journal_test.cc
        tests/windows/runtime/frame_times_test.cc
        tests/windows/runtime/discord_presence_test.cc
        tests/windows/runtime/stall_profiler_test.cc)
    endif()
  endif()
endif()
