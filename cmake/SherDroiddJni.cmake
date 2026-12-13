# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

add_library(sherdroidd_jnivm STATIC
  src/jnivm/jnivm.cc
  src/jnivm/jni_references.cc
  src/jnivm/jni_fields.cc
  src/jnivm/jni_strings.cc
)
sherdroidd_target(sherdroidd_jnivm)
target_include_directories(sherdroidd_jnivm PUBLIC
  "${CMAKE_SOURCE_DIR}/include"
  "${CMAKE_SOURCE_DIR}/src"
  "${CMAKE_SOURCE_DIR}/third_party/jni/include")
target_link_libraries(sherdroidd_jnivm PUBLIC sherdroidd_abi sherdroidd_bionic_runtime)

if(BUILD_TESTING)
  set(_jni_test_support "${CMAKE_SOURCE_DIR}/tests/windows/jni/jni_test_support.cc")

  foreach(_mocktail_jni_test IN ITEMS
      jnivm_test
      jnivm_fields_test
      jnivm_message_bus_test
      jnivm_experience_lifecycle_test
      jnivm_native_text_box_info_test
      jnivm_webrtc_audio_manager_test)
    sherdroidd_gtest(sherdroidd_${_mocktail_jni_test} tests/${_mocktail_jni_test}.cc
      ${_jni_test_support})
    target_link_libraries(sherdroidd_${_mocktail_jni_test} PRIVATE sherdroidd_jnivm)
    target_include_directories(sherdroidd_${_mocktail_jni_test} PRIVATE
      "${CMAKE_SOURCE_DIR}/tests/windows/jni")
  endforeach()

  sherdroidd_gtest(sherdroidd_jni_sysv_test tests/windows/jni/jni_sysv_test.cc
    ${_jni_test_support})
  target_link_libraries(sherdroidd_jni_sysv_test PRIVATE sherdroidd_jnivm)
  target_include_directories(sherdroidd_jni_sysv_test PRIVATE
    "${CMAKE_SOURCE_DIR}/src/jnivm"
    "${CMAKE_SOURCE_DIR}/tests/windows/jni")

  sherdroidd_gtest(sherdroidd_jni_guest_test tests/windows/jni/jni_guest_test.cc)
  target_link_libraries(sherdroidd_jni_guest_test PRIVATE sherdroidd_jnivm sherdroidd_linker)
  target_include_directories(sherdroidd_jni_guest_test PRIVATE
    "${CMAKE_SOURCE_DIR}/tests/windows/jni")
  target_compile_definitions(sherdroidd_jni_guest_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")
endif()
