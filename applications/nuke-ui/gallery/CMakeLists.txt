# nuke-ui-gallery: every token and control in one window. A development tool:
# there is no install rule, so it never reaches the ISO. MIT.
qt_add_executable(nuke-ui-gallery main.cpp)
qt_add_qml_module(nuke-ui-gallery
  URI Nuke.UiGallery VERSION 1.0
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/UiGallery
  RESOURCE_PREFIX /qt/qml
  IMPORT_PATH ${CMAKE_BINARY_DIR}/qml
  NO_IMPORT_SCAN   # only static Qt links plugins
  QML_FILES Main.qml)
add_dependencies(nuke-ui-gallery nukeui)
target_compile_definitions(nuke-ui-gallery PRIVATE NUKE_UI_IMPORT_PATH="${CMAKE_BINARY_DIR}/qml")
target_link_libraries(nuke-ui-gallery PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)
