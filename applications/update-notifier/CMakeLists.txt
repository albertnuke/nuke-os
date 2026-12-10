# Nuke Update Notifier — says how updates work today; a panel icon on request. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-update-notifier VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_UPDATE_NOTIFIER_TESTS "Build the unit tests (they start dbus-daemon)" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS DBus Qml Quick Widgets)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)

qt_add_executable(nuke-update-notifier src/main.cpp)
qt_add_qml_module(nuke-update-notifier
  URI Nuke.UpdateNotifier VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/UpdateNotifier
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  DEPENDENCIES QtQuick
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/instance.h src/notifier.h src/notifier.cpp
  QML_FILES ${qml})
target_include_directories(nuke-update-notifier PRIVATE src)
target_compile_definitions(nuke-update-notifier PRIVATE NUKE_UPDATE_NOTIFIER_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-update-notifier PRIVATE -Wall -Wextra)
target_link_libraries(nuke-update-notifier PRIVATE Qt6::DBus Qt6::Qml Qt6::Quick Qt6::Widgets)

install(TARGETS nuke-update-notifier RUNTIME DESTINATION bin)
install(FILES nuke-update-notifier.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-update-notifier.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_UPDATE_NOTIFIER_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_instance tests/tst_instance.cpp)
  target_include_directories(tst_instance PRIVATE src)
  target_link_libraries(tst_instance PRIVATE Qt6::DBus Qt6::Test)
  add_test(NAME instance COMMAND tst_instance)
endif()
