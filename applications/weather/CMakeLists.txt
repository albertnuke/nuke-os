# Nuke Weather — current conditions and forecast from Open-Meteo. MIT.
# The window uses the Nuke design kit: build and install applications/nuke-ui
# first, or point NUKE_UI_IMPORT_PATH (and, to run it, the environment's
# QML_IMPORT_PATH) at <nuke-ui build>/qml.
cmake_minimum_required(VERSION 3.21)
project(nuke-weather VERSION 0.1 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_SKIP_INSTALL_RPATH ON)
option(NUKE_WEATHER_TESTS "Build the parser's unit test" OFF)
set(NUKE_UI_IMPORT_PATH "" CACHE PATH "Directory that holds Nuke/Ui when it is not installed with Qt's modules")
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Network Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)

set(qml Main ForecastView HeroCard HourStrip DayList SearchView)
list(TRANSFORM qml PREPEND qml/)
list(TRANSFORM qml APPEND .qml)
foreach(f ${qml})
  get_filename_component(name ${f} NAME)
  set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

# The Nuke icon theme's weather icons, bundled for other icon themes.
set(theme ${CMAKE_CURRENT_SOURCE_DIR}/../../branding/icons/Nuke/scalable)
set(icons)
foreach(name clear clear-night few-clouds few-clouds-night overcast fog showers-scattered showers
    freezing-rain snow storm)
  list(APPEND icons ${theme}/status/weather-${name}.svg)
  set_source_files_properties(${theme}/status/weather-${name}.svg PROPERTIES QT_RESOURCE_ALIAS icons/weather-${name}.svg)
endforeach()

qt_add_executable(nuke-weather src/main.cpp)
qt_add_qml_module(nuke-weather
  URI Nuke.Weather VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Nuke/Weather
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}
  NO_IMPORT_SCAN   # only static Qt links plugins
  SOURCES src/apibase.h src/forecast.h src/forecast.cpp src/weather.h src/weather.cpp
  QML_FILES ${qml}
  RESOURCES ${icons})
target_include_directories(nuke-weather PRIVATE src)
target_compile_definitions(nuke-weather PRIVATE NUKE_WEATHER_VERSION="${PROJECT_VERSION}")
target_compile_options(nuke-weather PRIVATE -Wall -Wextra)
target_link_libraries(nuke-weather PRIVATE Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick)

install(TARGETS nuke-weather RUNTIME DESTINATION bin)
install(FILES nuke-weather.desktop DESTINATION share/applications)
# The Nuke icon theme has this icon too; hicolor's copy serves every other theme.
install(FILES ${theme}/apps/nuke-weather.svg DESTINATION share/icons/hicolor/scalable/apps)

if(NUKE_WEATHER_TESTS)
  enable_testing()
  find_package(Qt6 REQUIRED COMPONENTS Test)
  qt_add_executable(tst_forecast tests/tst_forecast.cpp src/forecast.cpp)
  target_compile_definitions(tst_forecast PRIVATE WEATHER_ICONS="${theme}/status")
  target_link_libraries(tst_forecast PRIVATE Qt6::Core Qt6::Test)
  add_test(NAME forecast COMMAND tst_forecast)
  qt_add_executable(tst_weather tests/tst_weather.cpp src/weather.h src/weather.cpp src/forecast.cpp)
  target_link_libraries(tst_weather PRIVATE Qt6::Core Qt6::Network Qt6::Qml Qt6::Test)
  add_test(NAME weather COMMAND tst_weather)
endif()
