# Nuke Settings — the hub for appearance, devices and system tools. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-settings VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_SETTINGS_TESTS "Build the unit tests" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Network Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main Sidebar SettingsPage Facts Tools AppearancePage LayoutCard DisplayPage NetworkPage SoundPage
  KeyboardPage PowerPage UsersPage TimePage AppsPage AboutPage)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)

qt_add_executable(nuke-settings src/main.cpp)
qt_add_qml_module(nuke-settings
  URI Nuke.Settings VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Settings
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  DEPENDENCIES QtQuick QtQml.Models
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/inifile.h src/inifile.cpp src/desktop.h src/desktop.cpp src/layoutreset.h src/layoutreset.cpp
    src/systeminfo.h src/systeminfo.cpp src/clock.h src/clock.cpp
  QML_FILES ${qml})
target_include_directories(nuke-settings PRIVATE src)
target_compile_definitions(nuke-settings PRIVATE NUKE_SETTINGS_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-settings PRIVATE -Wall -Wextra)
target_link_libraries(nuke-settings PRIVATE Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick)

install(TARGETS nuke-settings RUNTIME DESTINATION bin)
install(FILES nuke-settings.desktop DESTINATION share/applications)
install(PROGRAMS finish-layout-reset DESTINATION lib/nukeos)   # run by startlxqtwayland
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-settings.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_SETTINGS_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_inifile tests/tst_inifile.cpp src/inifile.cpp)
  target_include_directories(tst_inifile PRIVATE src)
  target_link_libraries(tst_inifile PRIVATE Qt6::Core Qt6::Test)
  add_test(NAME inifile COMMAND tst_inifile)
  qt_add_executable(tst_layoutreset tests/tst_layoutreset.cpp src/layoutreset.h src/layoutreset.cpp)
  target_include_directories(tst_layoutreset PRIVATE src)
  target_compile_definitions(tst_layoutreset PRIVATE FINISH_SCRIPT="${CMAKE_CURRENT_SOURCE_DIR}/finish-layout-reset")
  target_link_libraries(tst_layoutreset PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
  add_test(NAME layoutreset COMMAND tst_layoutreset)
endif()
