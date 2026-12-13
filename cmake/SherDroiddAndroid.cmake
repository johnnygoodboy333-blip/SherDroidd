# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

if(NOT TARGET sherdroidd_bionic)
  message(FATAL_ERROR "SherDroiddAndroid.cmake must be included after sherdroidd_bionic is defined")
endif()

set(SHERDROIDD_ANDROID_SRC "${CMAKE_SOURCE_DIR}/src/android")

add_library(sherdroidd_android STATIC
  "${SHERDROIDD_ANDROID_SRC}/register.cc"
  "${SHERDROIDD_ANDROID_SRC}/native_window.cc"
  "${SHERDROIDD_ANDROID_SRC}/looper.cc"
  "${SHERDROIDD_ANDROID_SRC}/input.cc"
  "${SHERDROIDD_ANDROID_SRC}/assets.cc"
  "${SHERDROIDD_ANDROID_SRC}/configuration.cc"
  "${SHERDROIDD_ANDROID_SRC}/choreographer.cc"
  "${SHERDROIDD_ANDROID_SRC}/sensors.cc"
  "${SHERDROIDD_ANDROID_SRC}/system.cc"
  "${SHERDROIDD_ANDROID_SRC}/egl.cc"
  "${SHERDROIDD_ANDROID_SRC}/gles.cc"
  "${SHERDROIDD_ANDROID_SRC}/mediandk.cc"
  "${SHERDROIDD_ANDROID_SRC}/media_decoder.cc"
  "${CMAKE_SOURCE_DIR}/src/libc_shim/vulkan_etc1_sky_transcoder.cc"
)
sherdroidd_target(sherdroidd_android)
target_include_directories(sherdroidd_android PRIVATE "${CMAKE_SOURCE_DIR}/include")
target_link_libraries(sherdroidd_android PUBLIC
  sherdroidd_bionic sherdroidd_linker sherdroidd_platform_windows zlibstatic
  user32 gdi32 dxgi dwmapi advapi32 mfplat mfuuid wmcodecdspuuid ole32 delayimp)
target_link_options(sherdroidd_android INTERFACE "/DELAYLOAD:mfplat.dll")
if(TARGET sherdroidd_vulkan)
  target_link_libraries(sherdroidd_android PUBLIC sherdroidd_vulkan)
  target_compile_definitions(sherdroidd_android PUBLIC SHERDROIDD_ANDROID_WITH_VULKAN=1)
endif()

if(BUILD_TESTING)
  add_executable(sherdroidd_android_test "${CMAKE_SOURCE_DIR}/tests/windows/android/android_test.cc")
  sherdroidd_target(sherdroidd_android_test)
  target_link_libraries(sherdroidd_android_test PRIVATE sherdroidd_android GTest::gtest)
  target_compile_definitions(sherdroidd_android_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")
  add_test(NAME sherdroidd_android COMMAND sherdroidd_android_test)
  set_tests_properties(sherdroidd_android PROPERTIES TIMEOUT 300)
  if(TARGET sherdroidd_runtime_test AND TARGET sherdroidd_jnivm)
    target_sources(sherdroidd_runtime_test PRIVATE "${CMAKE_SOURCE_DIR}/tests/windows/runtime/video_codec_discovery_test.cc")
  endif()
endif()

if(TARGET sherdroidd_runtime_core)
  target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_android)
  target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_ANDROID=1)
endif()
