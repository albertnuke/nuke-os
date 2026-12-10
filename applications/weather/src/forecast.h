// Nuke Weather: an Open-Meteo forecast, parsed and put into words. MIT.
#pragma once
#include <QDateTime>
#include <QJsonObject>
#include <QList>
#include <QString>
#include <QTimeZone>
#include <QVariantMap>

// Everything is kept in the API's metric units; the display converts, so
// switching units needs no request and works offline. NaN: not given.
struct Forecast
{
    struct Hour { qint64 time; double temperature; int code; double rainChance; bool day; };
    struct Day { qint64 time; int code; double high, low, rainChance; qint64 sunrise, sunset; };

    qint64 fetched = 0;                // when we got it (seconds since the epoch)
    QTimeZone zone;                    // the place's own time zone
    double temperature, feelsLike, humidity, wind, windFrom, precipitation, pressure;
    int code = -1;
    bool day = true;
    QList<Hour> hours;
    QList<Day> days;

    bool isValid() const { return fetched > 0; }
    // Returns an invalid forecast when the reply is not a usable one.
    static Forecast fromJson(const QJsonObject &reply, qint64 fetched);
};

struct Condition { QString text; QString icon; };
// A WMO weather code (Open-Meteo's table) as words and a freedesktop icon name.
Condition describe(int code, bool day);

// What the window shows, as plain text in the chosen units.
QVariantMap currentView(const Forecast &f, bool imperial, qint64 now);
QVariantList hoursView(const Forecast &f, bool imperial, qint64 now);   // the next 24
QVariantList daysView(const Forecast &f, bool imperial, qint64 now);    // today onwards
QString timeText(const QDateTime &t);                                    // 14:05 or 2:05 PM
