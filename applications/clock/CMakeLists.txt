# Nuke Clock — world clocks, a timer and a stopwatch. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-clock VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_CLOCK_TESTS "Build the time keeping unit test" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS DBus Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main WorldView CityCard CitySheet TimerView StopwatchView TimeText)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)

qt_add_executable(nuke-clock src/main.cpp)
qt_add_qml_module(nuke-clock
  URI Nuke.Clock VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Clock
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  DEPENDENCIES QtQuick
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/timekeeping.h src/timekeeping.cpp src/worldclock.h src/worldclock.cpp
    src/face.h src/face.cpp src/alert.h src/alert.cpp
  QML_FILES ${qml})
target_include_directories(nuke-clock PRIVATE src)
include(GNUInstallDirs)
target_compile_definitions(nuke-clock PRIVATE NUKE_CLOCK_SOUND="${CMAKE_INSTALL_FULL_DATADIR}/nukeos/sounds/timer.wav" NUKE_CLOCK_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-clock PRIVATE -Wall -Wextra)
target_link_libraries(nuke-clock PRIVATE Qt6::DBus Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS nuke-clock RUNTIME DESTINATION bin)
install(FILES sounds/timer.wav DESTINATION share/nukeos/sounds)
install(FILES nuke-clock.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-clock.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_CLOCK_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_timekeeping tests/tst_timekeeping.cpp src/timekeeping.cpp src/worldclock.cpp)
  target_include_directories(tst_timekeeping PRIVATE src)
  target_link_libraries(tst_timekeeping PRIVATE Qt6::Gui Qt6::Qml Qt6::Test)
  add_test(NAME timekeeping COMMAND tst_timekeeping)
endif()
