# Nuke Weather

Current conditions, the next 24 hours and a 7-day forecast for the cities you
choose, in °C and km/h or °F and mph. Data by [Open-Meteo.com](https://open-meteo.com/)
(CC BY 4.0, no key). Its free service is for non-commercial use; Nuke OS is
non-commercial, and its maintainer approved using it (December 2026).

- The first run asks for a city. Your location is never looked up. Up to
  eight cities are remembered, the last one chosen is shown.
- It refreshes when opened, with the Refresh button (F5) and every 30 minutes
  while open. There is no background service.
- Without a connection it shows the saved forecast, when that was last
  updated, and an offline banner.
- Settings: `~/.config/nukeos/weather.conf`. Saved forecasts:
  `~/.cache/nukeos/nuke-weather/`. What is sent: `docs/PRIVACY.md`.

Qt 6 Quick on the design kit (`applications/nuke-ui`), with a C++ backend:
`src/weather.cpp` (requests, cities, cache) and `src/forecast.cpp` (parsing
and wording). The weather icons are the Nuke icon theme's, also bundled for
other themes. Built by `build/scripts/blfs/98-apps.sh`. MIT.

## Development

```sh
cmake -S applications/weather -B <build dir> -G Ninja \
  -D NUKE_UI_IMPORT_PATH=<nuke-ui build dir>/qml -D NUKE_WEATHER_TESTS=ON
cmake --build <build dir>
<build dir>/tst_forecast && <build dir>/tst_weather
QML_IMPORT_PATH=<nuke-ui build dir>/qml <build dir>/nuke-weather --city Toronto
```

| Option or variable | Effect |
|---|---|
| `--city <name>` | show, and remember, the first match |
| `--search <text>` | open the city search with this text |
| `--scroll end` | open the forecast scrolled to its end (screenshots) |
| `--window-size <W>x<H>` | open with this size (screenshots) |
| `NUKE_UI_THEME=dark\|light` | choose the variant |
| `NUKE_WEATHER_API_BASE=http://127.0.0.1:9` | send both kinds of request to a server on this computer (a loopback address or `localhost`; any other value is ignored); this one simulates being offline |
| `QT_LOGGING_RULES="nuke.weather.debug=true"` | print each search, refresh and answer |
