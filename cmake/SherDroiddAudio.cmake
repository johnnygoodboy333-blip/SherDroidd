# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

include_guard(GLOBAL)

set(SHERDROIDD_AUDIO_SRC "${CMAKE_SOURCE_DIR}/src/audio")

add_library(sherdroidd_audio STATIC
  "${SHERDROIDD_AUDIO_SRC}/audio_sink.cc"
  "${SHERDROIDD_AUDIO_SRC}/pcm_converter.cc"
  "${SHERDROIDD_AUDIO_SRC}/pcm_render_queue.cc"
  "${SHERDROIDD_AUDIO_SRC}/wasapi_audio_windows.cc"
  "${SHERDROIDD_AUDIO_SRC}/opensl_simple_buffer_queue.cc"
  "${SHERDROIDD_AUDIO_SRC}/opensl_playback_runtime.cc"
  "${SHERDROIDD_AUDIO_SRC}/opensl_recorder.cc"
  "${SHERDROIDD_AUDIO_SRC}/opensl_exports_windows.cc"
  "${SHERDROIDD_AUDIO_SRC}/fmod_java_audio_runtime.cc"
  "${SHERDROIDD_AUDIO_SRC}/audio_device_menu_windows.cc"
  "${SHERDROIDD_AUDIO_SRC}/roblox_output_device_bridge.cc"
)
sherdroidd_target(sherdroidd_audio)
target_include_directories(sherdroidd_audio PUBLIC
  "${CMAKE_SOURCE_DIR}/include"
  "${CMAKE_SOURCE_DIR}/src")
target_link_libraries(sherdroidd_audio PUBLIC sherdroidd_platform_windows ole32 avrt)

if(TARGET sherdroidd_jnivm)
  add_library(sherdroidd_audio_jni STATIC
    "${SHERDROIDD_AUDIO_SRC}/fmod_jni_audio_bridge.cc"
    "${SHERDROIDD_AUDIO_SRC}/webrtc_jni_audio_bridge.cc"
  )
  sherdroidd_target(sherdroidd_audio_jni)
  target_link_libraries(sherdroidd_audio_jni PUBLIC sherdroidd_audio sherdroidd_jnivm)
endif()

if(BUILD_TESTING)
  set(SHERDROIDD_AUDIO_TESTS "${CMAKE_SOURCE_DIR}/tests/windows/audio")

  sherdroidd_gtest(sherdroidd_audio_unit_test
    "${SHERDROIDD_AUDIO_TESTS}/pcm_converter_test.cc"
    "${SHERDROIDD_AUDIO_TESTS}/pcm_render_queue_test.cc"
    "${SHERDROIDD_AUDIO_TESTS}/opensl_queue_adapter_test.cc")
  target_link_libraries(sherdroidd_audio_unit_test PRIVATE sherdroidd_audio sherdroidd_bionic_runtime)

  sherdroidd_gtest(sherdroidd_fmod_java_audio_runtime_test
    "${CMAKE_SOURCE_DIR}/tests/fmod_java_audio_runtime_test.cc")
  target_link_libraries(sherdroidd_fmod_java_audio_runtime_test PRIVATE sherdroidd_audio)

  sherdroidd_gtest(sherdroidd_audio_opensl_test
    "${SHERDROIDD_AUDIO_TESTS}/opensl_export_test.cc")
  target_link_libraries(sherdroidd_audio_opensl_test PRIVATE sherdroidd_audio sherdroidd_bionic_runtime)

  sherdroidd_gtest(sherdroidd_audio_wasapi_test
    "${SHERDROIDD_AUDIO_TESTS}/wasapi_device_test.cc")
  target_link_libraries(sherdroidd_audio_wasapi_test PRIVATE sherdroidd_audio sherdroidd_bionic_runtime)

  sherdroidd_gtest(sherdroidd_audio_lifecycle_test
    "${SHERDROIDD_AUDIO_TESTS}/audio_lifecycle_test.cc")
  target_link_libraries(sherdroidd_audio_lifecycle_test PRIVATE sherdroidd_audio sherdroidd_bionic_runtime psapi)
  target_link_options(sherdroidd_audio_lifecycle_test PRIVATE /STACK:16777216)

  sherdroidd_gtest(sherdroidd_audio_guest_test
    "${SHERDROIDD_AUDIO_TESTS}/opensl_guest_test.cc")
  target_link_libraries(sherdroidd_audio_guest_test PRIVATE sherdroidd_audio sherdroidd_linker sherdroidd_bionic_runtime)
  target_compile_definitions(sherdroidd_audio_guest_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")

  if(TARGET sherdroidd_audio_jni)
    sherdroidd_gtest(sherdroidd_audio_jni_test
      "${SHERDROIDD_AUDIO_TESTS}/jni_audio_bridge_test.cc")
    target_link_libraries(sherdroidd_audio_jni_test PRIVATE sherdroidd_audio_jni sherdroidd_bionic_runtime)
  endif()
endif()

if(TARGET sherdroidd_runtime_core)
  target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_audio)
  target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_OPENSL=1)
  if(TARGET sherdroidd_audio_jni)
    target_link_libraries(sherdroidd_runtime_core PUBLIC sherdroidd_audio_jni)
    target_compile_definitions(sherdroidd_runtime_core PRIVATE SHERDROIDD_RUNTIME_HAS_AUDIO_JNI=1)
  endif()
endif()
