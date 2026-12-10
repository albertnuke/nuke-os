# Nuke Calendar — month, week and day, with events kept on this computer. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-calendar VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_CALENDAR_TESTS "Build the event and iCalendar unit test" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Network Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main MonthView TimeGrid Agenda EventChip EventSheet DateField MiniMonth ImportSheet)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)

qt_add_executable(nuke-calendar src/main.cpp)
qt_add_qml_module(nuke-calendar
  URI Nuke.Calendar VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Calendar
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  DEPENDENCIES QtQuick QtQml.Models
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/event.h src/event.cpp src/store.h src/store.cpp src/dates.h src/dates.cpp
  QML_FILES ${qml})
target_include_directories(nuke-calendar PRIVATE src)
target_compile_definitions(nuke-calendar PRIVATE NUKE_CALENDAR_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-calendar PRIVATE -Wall -Wextra)
target_link_libraries(nuke-calendar PRIVATE Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick)

install(TARGETS nuke-calendar RUNTIME DESTINATION bin)
install(FILES nuke-calendar.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-calendar.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_CALENDAR_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_event tests/tst_event.cpp src/event.cpp)
  target_include_directories(tst_event PRIVATE src)
  target_link_libraries(tst_event PRIVATE Qt6::Core Qt6::Test)
  add_test(NAME event COMMAND tst_event)
  qt_add_executable(tst_store tests/tst_store.cpp src/store.h src/store.cpp src/event.cpp)
  target_include_directories(tst_store PRIVATE src)
  target_link_libraries(tst_store PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
  add_test(NAME store COMMAND tst_store)
endif()
