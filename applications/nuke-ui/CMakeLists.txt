# Nuke.Ui — the Nuke design kit as a QML module (branding/design-kit.md). MIT.
cmake_minimum_required(VERSION 3.21)
project(nuke-ui VERSION 1.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_SKIP_INSTALL_RPATH ON)   # system libraries only
option(NUKE_UI_GALLERY "Build nuke-ui-gallery, a window with every control (never installed)" OFF)
option(NUKE_UI_TESTS "Build the unit tests" OFF)
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

# Where the module is installed; Qt's own layout differs between systems
# (Nuke OS: /usr/lib/qt6/qml).
set(NUKE_UI_QML_DIR "lib/qt6/qml" CACHE STRING "QML import directory, relative to the prefix")

set(qml ActionTile AppIcon AppText AppWindow AttributionFooter Banner BrandHero BusySpinner Card CommandLine Divider EditArea EmptyState
    FocusRing HeaderBar IconButton InputField KeyCaps ListRow PageView PushButton SearchField SectionHeader
    SegmentedControl Shadow Sheet Theme ThinScrollBar Tip Toggle)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
file(GLOB icons RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} CONFIGURE_DEPENDS icons/*.svg)

# The Nuke OS mark, wordmark and wallpaper artwork (BrandHero).
set(artwork ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/artwork)
set(art ${artwork}/nukeos-mark.svg ${artwork}/nukeos-wordmark.svg ${artwork}/nukeos-wallpaper-midnight.svg)
set_source_files_properties(${artwork}/nukeos-mark.svg PROPERTIES QT_RESOURCE_ALIAS art/mark.svg)
set_source_files_properties(${artwork}/nukeos-wordmark.svg PROPERTIES QT_RESOURCE_ALIAS art/wordmark.svg)
set_source_files_properties(${artwork}/nukeos-wallpaper-midnight.svg PROPERTIES QT_RESOURCE_ALIAS art/ion-night.svg)

# One plugin holds everything (C++ types, compiled QML, glyphs): apps only
# `import Nuke.Ui` and link nothing.
qt_add_qml_module(nukeui
  URI Nuke.Ui VERSION 1.0
  DEPENDENCIES QtQuick
  PLUGIN_TARGET nukeui
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Ui
  RESOURCE_PREFIX /qt/qml
  SOURCES src/themesource.h src/themesource.cpp src/iconitem.h src/iconitem.cpp src/programs.h src/programs.cpp
          src/links.h src/links.cpp src/artitem.h src/artitem.cpp src/osinfo.h src/osinfo.cpp
  QML_FILES ${qml}
  RESOURCES ${icons} ${art})
target_include_directories(nukeui PRIVATE src)
target_compile_options(nukeui PRIVATE -Wall -Wextra)
target_link_libraries(nukeui PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)

set(dest ${NUKE_UI_QML_DIR}/Nuke/Ui)
install(TARGETS nukeui LIBRARY DESTINATION ${dest})
install(FILES ${CMAKE_BINARY_DIR}/qml/Nuke/Ui/qmldir ${CMAKE_BINARY_DIR}/qml/Nuke/Ui/nukeui.qmltypes ${qml}
  DESTINATION ${dest})

if(NUKE_UI_GALLERY)
  add_subdirectory(gallery)
endif()

if(NUKE_UI_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_links tests/tst_links.cpp src/links.h src/links.cpp)
  target_include_directories(tst_links PRIVATE src)
  target_link_libraries(tst_links PRIVATE Qt6::Gui Qt6::Qml Qt6::Test)
  add_test(NAME links COMMAND tst_links)
endif()
