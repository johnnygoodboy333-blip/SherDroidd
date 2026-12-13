# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0
add_library(sherdroidd_fflags STATIC
  src/fflags/fflags.cc
  src/fflags/presets.cc
  src/fflags/editor.cc
)
sherdroidd_target(sherdroidd_fflags)
target_include_directories(sherdroidd_fflags PUBLIC "${CMAKE_SOURCE_DIR}/src")

if(BUILD_TESTING)
  sherdroidd_gtest(sherdroidd_fflags_test
    tests/windows/fflags/fflags_test.cc
    tests/windows/fflags/editor_test.cc)
  target_link_libraries(sherdroidd_fflags_test PRIVATE sherdroidd_fflags)
  target_compile_definitions(sherdroidd_fflags_test PRIVATE
    SHERDROIDD_SOURCE_DIR_DEFINE="${CMAKE_SOURCE_DIR}")
endif()
