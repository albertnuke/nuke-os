# Nuke Screenshot — the screen, one window or a part of the screen. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-screenshot VERSION 0.1 LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_SCREENSHOT_TESTS "Build the unit tests" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Qml Quick)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WAYLAND REQUIRED IMPORTED_TARGET wayland-client)
pkg_get_variable(WAYLAND_SCANNER wayland-scanner wayland_scanner)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main ChooserView PreviewView RegionWindow)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

# The compositor's list of windows (a copy of wayland-protocols' file; its licence is in it).
set(proto ext-foreign-toplevel-list-v1)
set(xml ${CMAKE_CURRENT_SOURCE_DIR}/protocol/${proto}.xml)
add_custom_command(OUTPUT ${proto}-client.h ${proto}.c
  COMMAND ${WAYLAND_SCANNER} client-header ${xml} ${proto}-client.h
  COMMAND ${WAYLAND_SCANNER} private-code ${xml} ${proto}.c
  DEPENDS ${xml} VERBATIM)

qt_add_executable(nuke-screenshot src/main.cpp ${CMAKE_CURRENT_BINARY_DIR}/${proto}.c
  ${CMAKE_CURRENT_BINARY_DIR}/${proto}-client.h)
qt_add_qml_module(nuke-screenshot
  URI Nuke.Screenshot VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Screenshot
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/capture.h src/capture.cpp src/output.h src/output.cpp src/toplevels.h src/toplevels.cpp
  QML_FILES ${qml})
target_include_directories(nuke-screenshot PRIVATE src ${CMAKE_CURRENT_BINARY_DIR})
target_compile_definitions(nuke-screenshot PRIVATE NUKE_SCREENSHOT_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-screenshot PRIVATE -Wall -Wextra)
target_link_libraries(nuke-screenshot PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick PkgConfig::WAYLAND)

install(TARGETS nuke-screenshot RUNTIME DESTINATION bin)
install(FILES nuke-screenshot.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable/apps/nuke-screenshot.svg
  DESTINATION share/icons/hicolor/scalable/apps)
# The licence of protocol/ asks for its text in the documentation.
install(FILES protocol/LICENSE.${proto} DESTINATION share/licenses/nuke-screenshot)

if(NUKE_SCREENSHOT_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_capture tests/tst_capture.cpp src/capture.h src/capture.cpp src/output.cpp src/toplevels.cpp
    ${CMAKE_CURRENT_BINARY_DIR}/${proto}.c ${CMAKE_CURRENT_BINARY_DIR}/${proto}-client.h)
  target_include_directories(tst_capture PRIVATE src ${CMAKE_CURRENT_BINARY_DIR})
  target_link_libraries(tst_capture PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Test PkgConfig::WAYLAND)
  add_test(NAME capture COMMAND tst_capture)
endif()
