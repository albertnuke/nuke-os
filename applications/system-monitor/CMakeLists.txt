# Nuke System Monitor — processor, memory, network, disks and processes. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-system-monitor VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_SYSTEM_MONITOR_TESTS "Build the /proc readers' unit test" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Network Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main OverviewView ProcessesView NetworkView DisksView GraphCard Meter Legend ScrollPage)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)

qt_add_executable(nuke-system-monitor src/main.cpp)
qt_add_qml_module(nuke-system-monitor
  URI Nuke.SystemMonitor VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/SystemMonitor
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  DEPENDENCIES QtQuick QtQml.Models
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/procfs.h src/procfs.cpp src/monitor.h src/monitor.cpp
    src/processes.h src/processes.cpp src/graph.h src/graph.cpp
  QML_FILES ${qml})
target_include_directories(nuke-system-monitor PRIVATE src)
target_compile_definitions(nuke-system-monitor PRIVATE NUKE_SYSTEM_MONITOR_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-system-monitor PRIVATE -Wall -Wextra)
target_link_libraries(nuke-system-monitor PRIVATE Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick)

install(TARGETS nuke-system-monitor RUNTIME DESTINATION bin)
install(FILES nuke-system-monitor.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-system-monitor.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_SYSTEM_MONITOR_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_procfs tests/tst_procfs.cpp src/procfs.cpp)
  target_include_directories(tst_procfs PRIVATE src)
  target_link_libraries(tst_procfs PRIVATE Qt6::Core Qt6::Test)
  add_test(NAME procfs COMMAND tst_procfs)
  qt_add_executable(tst_processes tests/tst_processes.cpp src/processes.h src/processes.cpp src/procfs.cpp)
  target_include_directories(tst_processes PRIVATE src)
  target_link_libraries(tst_processes PRIVATE Qt6::Gui Qt6::Qml Qt6::Test)
  add_test(NAME processes COMMAND tst_processes)
endif()
