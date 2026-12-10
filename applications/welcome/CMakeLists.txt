# Nuke Welcome Center — the first-login window of Nuke OS. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-welcome VERSION 0.2 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_WELCOME_TESTS "Build the guide reader's unit test" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Network Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main HomeView AppsView GuideView CreditsView ScrollPage)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

qt_add_executable(nuke-welcome src/main.cpp)
qt_add_qml_module(nuke-welcome
  URI Nuke.Welcome VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Welcome
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/welcome.h src/welcome.cpp src/guide.h src/guide.cpp
  QML_FILES ${qml})
target_include_directories(nuke-welcome PRIVATE src)
target_compile_definitions(nuke-welcome PRIVATE NUKE_WELCOME_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-welcome PRIVATE -Wall -Wextra)
target_link_libraries(nuke-welcome PRIVATE Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick)

install(TARGETS nuke-welcome RUNTIME DESTINATION bin)
install(FILES nuke-welcome.desktop DESTINATION share/applications)
install(FILES nuke-welcome-autostart.desktop DESTINATION /etc/xdg/autostart)

if(NUKE_WELCOME_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_guide tests/tst_guide.cpp src/guide.cpp)
  target_include_directories(tst_guide PRIVATE src)
  target_compile_definitions(tst_guide PRIVATE GUIDE="${CMAKE_CURRENT_SOURCE_DIR}/../../docs/GETTING-STARTED.md")
  target_link_libraries(tst_guide PRIVATE Qt6::Core Qt6::Test)
  add_test(NAME guide COMMAND tst_guide)
endif()
