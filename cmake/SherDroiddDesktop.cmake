find_program(SHERDROIDD_CARGO cargo HINTS "$ENV{USERPROFILE}/.cargo/bin" REQUIRED)
find_program(SHERDROIDD_NODE node REQUIRED)
get_filename_component(_node_bin "${SHERDROIDD_NODE}" DIRECTORY)
find_file(SHERDROIDD_NPM_CLI npm-cli.js HINTS "${_node_bin}/node_modules/npm/bin"
  "$ENV{APPDATA}/npm/node_modules/npm/bin" REQUIRED)
set(_desktop "${SHERDROIDD_LAUNCHER_DIR}/desktop")
set(_desktop_dir "${CMAKE_BINARY_DIR}/desktop")
set(_client "${_desktop_dir}/client")
set(_desktop_exe "${_desktop_dir}/publish/SherDroidd.Desktop.exe")
set(SHERDROIDD_TAURI_TARGET_DIR "${_desktop_dir}/target" CACHE PATH "Cargo build directory for SherDroidd Desktop")

set(_desktop_packages "${_desktop}/package.json" "${_desktop}/package-lock.json")
set(_npm_stamp "${_client}/node_modules/.sherdroidd-installed")
add_custom_command(
  OUTPUT "${_npm_stamp}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${_client}"
  COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${_desktop_packages} "${_client}"
  COMMAND "${CMAKE_COMMAND}" -E chdir "${_client}" "${SHERDROIDD_NODE}" "${SHERDROIDD_NPM_CLI}"
    ci --include=dev --no-fund --no-audit
  COMMAND "${CMAKE_COMMAND}" -E touch "${_npm_stamp}"
  DEPENDS ${_desktop_packages}
  VERBATIM)

file(GLOB _desktop_config CONFIGURE_DEPENDS
  "${_desktop}/index.html" "${_desktop}/tsconfig*.json" "${_desktop}/vite.config.*")
file(GLOB_RECURSE _desktop_web CONFIGURE_DEPENDS "${_desktop}/src/*" "${_desktop}/public/*")
add_custom_command(
  OUTPUT "${_client}/dist/index.html"
  COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${_desktop_config} "${_client}"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory "${_desktop}/src" "${_client}/src"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory "${_desktop}/public" "${_client}/public"
  COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${SHERDROIDD_BRANDING_DIR}/sherdroidd-icon-256.png" "${_client}/public/sherdroidd.png"
  COMMAND "${CMAKE_COMMAND}" -E chdir "${_client}" "${SHERDROIDD_NODE}" "${SHERDROIDD_NPM_CLI}" run build
  DEPENDS "${_npm_stamp}" ${_desktop_config} ${_desktop_web} "${SHERDROIDD_BRANDING_DIR}/sherdroidd-icon-256.png"
  VERBATIM)

set(_tauri "${_desktop}/src-tauri")
set(_tauri_config "${_tauri}/Cargo.toml" "${_tauri}/Cargo.lock" "${_tauri}/build.rs" "${_tauri}/tauri.conf.json")
file(GLOB_RECURSE _tauri_sources CONFIGURE_DEPENDS "${_tauri}/src/*" "${_tauri}/capabilities/*.json")
add_custom_command(
  OUTPUT "${_desktop_exe}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${_client}/src-tauri/icons" "${_desktop_dir}/publish"
  COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${_tauri_config} "${_client}/src-tauri"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory "${_tauri}/src" "${_client}/src-tauri/src"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory "${_tauri}/capabilities" "${_client}/src-tauri/capabilities"
  COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${SHERDROIDD_ICON_ICO}" "${_client}/src-tauri/icons/icon.ico"
  COMMAND "${CMAKE_COMMAND}" -E chdir "${_client}/src-tauri" "${SHERDROIDD_CARGO}"
    build --release --locked --target-dir "${SHERDROIDD_TAURI_TARGET_DIR}"
  COMMAND "${CMAKE_COMMAND}" -E copy "${SHERDROIDD_TAURI_TARGET_DIR}/release/sherdroidd-desktop.exe" "${_desktop_exe}"
  DEPENDS "${_client}/dist/index.html" ${_tauri_sources} ${_tauri_config} "${SHERDROIDD_ICON_ICO}"
  VERBATIM)
add_custom_target(sherdroidd_desktop DEPENDS "${_desktop_exe}")
add_dependencies(sherdroidd_desktop sherdroidd_branding)
