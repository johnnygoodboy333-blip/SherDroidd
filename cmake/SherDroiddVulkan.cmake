# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0

set(SHERDROIDD_VULKAN_SRC "${CMAKE_SOURCE_DIR}/src/graphics/vulkan")

add_library(sherdroidd_vulkan STATIC
  "${SHERDROIDD_VULKAN_SRC}/generated/vk_sysv_thunks.cc"
  "${SHERDROIDD_VULKAN_SRC}/guest_vulkan.cc"
  "${SHERDROIDD_VULKAN_SRC}/device_order.cc"
  "${SHERDROIDD_VULKAN_SRC}/extension_policy.cc"
  "${SHERDROIDD_VULKAN_SRC}/present_policy.cc"
  "${SHERDROIDD_VULKAN_SRC}/present_scaling.cc"
  "${SHERDROIDD_VULKAN_SRC}/etc2_emulation.cc"
  "${SHERDROIDD_VULKAN_SRC}/texture_override.cc"
  "${SHERDROIDD_VULKAN_SRC}/shader_pack.cc"
  "${SHERDROIDD_VULKAN_SRC}/last_pass.cc"
  "${SHERDROIDD_VULKAN_SRC}/shader_graft.cc"
  "${SHERDROIDD_VULKAN_SRC}/shader_retarget.cc"
  "${SHERDROIDD_VULKAN_SRC}/weather.cc"
  "${SHERDROIDD_VULKAN_SRC}/post_chain.cc"
  "${SHERDROIDD_VULKAN_SRC}/sky_maps.cc"
  "${SHERDROIDD_VULKAN_SRC}/sky_shaders.cc"
  "${SHERDROIDD_VULKAN_SRC}/overlay_blur.cc"
  "${SHERDROIDD_VULKAN_SRC}/overlay_blur_pass.cc"
  "${SHERDROIDD_VULKAN_SRC}/window_size_pass.cc"
)
sherdroidd_target(sherdroidd_vulkan)
add_library(sherdroidd_etc2 STATIC
  "${SHERDROIDD_VULKAN_SRC}/etc2_decoder.cc"
)
sherdroidd_target(sherdroidd_etc2)
set_source_files_properties("${SHERDROIDD_VULKAN_SRC}/etc2_decoder.cc" PROPERTIES
  COMPILE_OPTIONS "$<$<CONFIG:Release,RelWithDebInfo>:/Ob2>")
target_include_directories(sherdroidd_vulkan SYSTEM PUBLIC
  "${CMAKE_SOURCE_DIR}/third_party/Vulkan-Headers/include")
target_link_libraries(sherdroidd_vulkan PUBLIC sherdroidd_etc2 sherdroidd_platform_windows windowscodecs ole32)
target_link_libraries(sherdroidd_vulkan PRIVATE zlibstatic)

find_package(Python3 COMPONENTS Interpreter QUIET)
if(Python3_Interpreter_FOUND)
  add_custom_target(sherdroidd_vulkan_regenerate_thunks
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_SOURCE_DIR}/tools/gen_vulkan_thunks.py"
    WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}"
    COMMENT "Regenerating src/graphics/vulkan/generated from vk.xml"
    VERBATIM)
endif()

if(BUILD_TESTING)
  set(SHERDROIDD_VULKAN_TESTS "${CMAKE_SOURCE_DIR}/tests/windows/vulkan")

  sherdroidd_gtest(sherdroidd_vulkan_unit_test
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_thunk_table_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_extension_policy_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_present_scaling_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_sky_shaders_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_last_pass_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_weather_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_window_size_pass_test.cc")
  target_link_libraries(sherdroidd_vulkan_unit_test PRIVATE sherdroidd_vulkan)

  sherdroidd_gtest(sherdroidd_sky_render_test
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_sky_render_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_post_chain_test.cc")
  target_link_libraries(sherdroidd_sky_render_test PRIVATE sherdroidd_vulkan)

  sherdroidd_gtest(sherdroidd_vulkan_integration_test
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_guest_integration_test.cc")
  target_link_libraries(sherdroidd_vulkan_integration_test PRIVATE
    sherdroidd_vulkan sherdroidd_linker sherdroidd_bionic_runtime user32)
  target_compile_definitions(sherdroidd_vulkan_integration_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")

  sherdroidd_gtest(sherdroidd_vulkan_etc2_unit_test
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_etc2_decoder_test.cc"
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_etc2_emulation_test.cc")
  target_link_libraries(sherdroidd_vulkan_etc2_unit_test PRIVATE sherdroidd_vulkan)

  sherdroidd_gtest(sherdroidd_vulkan_etc2_integration_test
    "${SHERDROIDD_VULKAN_TESTS}/vulkan_etc2_integration_test.cc")
  target_link_libraries(sherdroidd_vulkan_etc2_integration_test PRIVATE
    sherdroidd_vulkan sherdroidd_linker sherdroidd_bionic_runtime)
  target_compile_definitions(sherdroidd_vulkan_etc2_integration_test PRIVATE
    SHERDROIDD_GUEST_TEST_DIR="${SHERDROIDD_GUEST_TEST_DIR}")

  if(Python3_Interpreter_FOUND)
    add_test(NAME sherdroidd_vulkan_thunks_up_to_date
      COMMAND "${Python3_EXECUTABLE}" "${CMAKE_SOURCE_DIR}/tools/gen_vulkan_thunks.py" --check
      WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}")
  endif()

  get_filename_component(_sherdroidd_llvm_bin "${CMAKE_CXX_COMPILER}" DIRECTORY)
  find_program(SHERDROIDD_LLVM_OBJDUMP NAMES llvm-objdump HINTS "${_sherdroidd_llvm_bin}" NO_DEFAULT_PATH)
  if(Python3_Interpreter_FOUND AND SHERDROIDD_LLVM_OBJDUMP)
    add_test(NAME sherdroidd_vulkan_thunk_codegen
      COMMAND "${Python3_EXECUTABLE}" "${CMAKE_SOURCE_DIR}/tools/check_vulkan_thunk_codegen.py"
              "${SHERDROIDD_LLVM_OBJDUMP}" "$<TARGET_FILE:sherdroidd_vulkan>" "$<CONFIG>")
    set_tests_properties(sherdroidd_vulkan_thunk_codegen PROPERTIES SKIP_RETURN_CODE 77)
  endif()
endif()
