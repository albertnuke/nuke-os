// Nuke Weather: an Open-Meteo forecast, parsed and put into words. MIT.
#include "forecast.h"
#include <QCoreApplication>
#include <QJsonArray>
#include <QLocale>
#include <algorithm>
#include <cmath>

static QString tr(const char *s)
{
    return QCoreApplication::translate("Forecast", s);
}

// No value of a forecast comes near the limit, and those within it can be
// rounded to an int. Anything else counts as not given.
static double number(const QJsonValue &v)
{
    const double d = v.toDouble(qQNaN());
    return qAbs(d) <= 1e5 ? d : qQNaN();
}
static constexpr qsizetype MAX_DAYS = 16;   // the service's own limit; we ask for 7

static qint64 seconds(const QJsonValue &v)
{
    const double d = v.toDouble();
    return d > 0 && d < 1e11 ? qint64(d) : 0;
}

Forecast Forecast::fromJson(const QJsonObject &reply, qint64 fetched)
{
    Forecast f;
    const QJsonObject now = reply.value(QLatin1String("current")).toObject();
    f.temperature = number(now.value(QLatin1String("temperature_2m")));
    if (std::isnan(f.temperature))
        return f;
    f.feelsLike = number(now.value(QLatin1String("apparent_temperature")));
    f.humidity = number(now.value(QLatin1String("relative_humidity_2m")));
    f.wind = number(now.value(QLatin1String("wind_speed_10m")));
    f.windFrom = number(now.value(QLatin1String("wind_direction_10m")));
    f.precipitation = number(now.value(QLatin1String("precipitation")));
    f.pressure = number(now.value(QLatin1String("pressure_msl")));
    f.code = now.value(QLatin1String("weather_code")).toInt(-1);
    f.day = now.value(QLatin1String("is_day")).toInt(1) != 0;

    f.zone = QTimeZone(reply.value(QLatin1String("timezone")).toString().toLatin1());
    if (!f.zone.isValid())
        f.zone = QTimeZone(qBound(-50400, reply.value(QLatin1String("utc_offset_seconds")).toInt(), 50400));

    // Arrays side by side, one entry per hour or day; a short or missing one
    // reads as "not given".
    const QJsonObject hourly = reply.value(QLatin1String("hourly")).toObject();
    const QJsonArray times = hourly.value(QLatin1String("time")).toArray();
    const QJsonArray temps = hourly.value(QLatin1String("temperature_2m")).toArray();
    const QJsonArray codes = hourly.value(QLatin1String("weather_code")).toArray();
    const QJsonArray chances = hourly.value(QLatin1String("precipitation_probability")).toArray();
    const QJsonArray isDay = hourly.value(QLatin1String("is_day")).toArray();
    for (qsizetype i = 0; i < qMin(times.size(), 24 * MAX_DAYS); ++i) {
        if (const qint64 t = seconds(times.at(i)))
            f.hours.append({t, number(temps.at(i)), codes.at(i).toInt(-1), number(chances.at(i)), isDay.at(i).toInt(1) != 0});
    }

    const QJsonObject daily = reply.value(QLatin1String("daily")).toObject();
    const auto column = [&daily](const char *key) { return daily.value(QLatin1String(key)).toArray(); };
    const QJsonArray dates = column("time"), dayCodes = column("weather_code"), highs = column("temperature_2m_max"),
                     lows = column("temperature_2m_min"), dayChances = column("precipitation_probability_max"),
                     rises = column("sunrise"), sets = column("sunset");
    for (qsizetype i = 0; i < qMin(dates.size(), MAX_DAYS); ++i) {
        if (const qint64 t = seconds(dates.at(i)))
            f.days.append({t, dayCodes.at(i).toInt(-1), number(highs.at(i)), number(lows.at(i)), number(dayChances.at(i)),
                           seconds(rises.at(i)), seconds(sets.at(i))});
    }
    f.fetched = fetched;
    return f;
}

Condition describe(int code, bool day)
{
    const auto icon = [](const char *name) { return QString::fromLatin1(name); };
    switch (code) {
    case 0: return {day ? tr("Sunny") : tr("Clear"), day ? icon("weather-clear") : icon("weather-clear-night")};
    case 1: return {day ? tr("Mostly sunny") : tr("Mostly clear"), day ? icon("weather-few-clouds") : icon("weather-few-clouds-night")};
    case 2: return {tr("Partly cloudy"), day ? icon("weather-few-clouds") : icon("weather-few-clouds-night")};
    case 3: return {tr("Overcast"), icon("weather-overcast")};
    case 45: return {tr("Fog"), icon("weather-fog")};
    case 48: return {tr("Freezing fog"), icon("weather-fog")};
    case 51: return {tr("Light drizzle"), icon("weather-showers-scattered")};
    case 53: return {tr("Drizzle"), icon("weather-showers-scattered")};
    case 55: return {tr("Heavy drizzle"), icon("weather-showers")};
    case 56: case 57: return {tr("Freezing drizzle"), icon("weather-freezing-rain")};
    case 61: return {tr("Light rain"), icon("weather-showers-scattered")};
    case 63: return {tr("Rain"), icon("weather-showers")};
    case 65: return {tr("Heavy rain"), icon("weather-showers")};
    case 66: case 67: return {tr("Freezing rain"), icon("weather-freezing-rain")};
    case 71: return {tr("Light snow"), icon("weather-snow")};
    case 73: return {tr("Snow"), icon("weather-snow")};
    case 75: return {tr("Heavy snow"), icon("weather-snow")};
    case 77: return {tr("Snow grains"), icon("weather-snow")};
    case 80: return {tr("Light showers"), icon("weather-showers-scattered")};
    case 81: return {tr("Showers"), icon("weather-showers")};
    case 82: return {tr("Violent showers"), icon("weather-showers")};
    case 85: return {tr("Snow showers"), icon("weather-snow")};
    case 86: return {tr("Heavy snow showers"), icon("weather-snow")};
    case 95: return {tr("Thunderstorm"), icon("weather-storm")};
    case 96: case 99: return {tr("Thunderstorm with hail"), icon("weather-storm")};
    }
    return {tr("Unknown conditions"), icon("weather-overcast")};
}

static const QString NONE = QStringLiteral("–");

static QString degrees(double celsius, bool imperial)
{
    if (std::isnan(celsius))
        return NONE;
    return QLocale().toString(qRound(imperial ? celsius * 9 / 5 + 32 : celsius)) + QChar(0x00B0);
}

static QString whole(double v, const QString &unit)
{
    if (std::isnan(v))
        return NONE;
    QLocale locale;
    locale.setNumberOptions(QLocale::OmitGroupSeparator);   // 1015 hPa, not 1,015
    return locale.toString(qRound(v)) + unit;
}

static bool twelveHour()
{
    return QLocale().timeFormat(QLocale::ShortFormat).contains(QLatin1Char('A'), Qt::CaseInsensitive);
}

QString timeText(const QDateTime &t)
{
    return QLocale().toString(t.time(), twelveHour() ? QStringLiteral("h:mm AP") : QStringLiteral("HH:mm"));
}

static QDateTime at(const Forecast &f, qint64 t)
{
    return QDateTime::fromSecsSinceEpoch(t, f.zone);
}

static QString compass(double from)
{
    if (std::isnan(from))
        return QString();
    const QString names[] = {tr("N"), tr("NE"), tr("E"), tr("SE"), tr("S"), tr("SW"), tr("W"), tr("NW")};
    return QLatin1Char(' ') + names[((qRound(from / 45) % 8) + 8) % 8];
}

// The days that are not over yet at the place, today first.
static QList<Forecast::Day> daysLeft(const Forecast &f, qint64 now)
{
    QList<Forecast::Day> out;
    const QDate today = at(f, now).date();
    std::copy_if(f.days.begin(), f.days.end(), std::back_inserter(out),
                 [&](const Forecast::Day &d) { return at(f, d.time).date() >= today; });
    return out;
}

QVariantMap currentView(const Forecast &f, bool imperial, qint64 now)
{
    if (!f.isValid())
        return {};
    const Condition c = describe(f.code, f.day);
    QVariantMap m{
        {QStringLiteral("temperature"), degrees(f.temperature, imperial)},
        {QStringLiteral("condition"), c.text},
        {QStringLiteral("icon"), c.icon},
        // Which sky the hero card shows.
        {QStringLiteral("mood"), f.code > 2 || f.code < 0 ? QStringLiteral("dull") : f.day ? QStringLiteral("day") : QStringLiteral("night")},
        {QStringLiteral("feelsLike"), degrees(f.feelsLike, imperial)},
        {QStringLiteral("humidity"), whole(f.humidity, QStringLiteral("%"))},
        {QStringLiteral("pressure"), whole(f.pressure, QStringLiteral(" hPa"))},
        {QStringLiteral("wind"), std::isnan(f.wind) ? NONE
            : whole(imperial ? f.wind / 1.609344 : f.wind, imperial ? QStringLiteral(" mph") : QStringLiteral(" km/h")) + compass(f.windFrom)},
        {QStringLiteral("precipitation"), std::isnan(f.precipitation) ? NONE
            : imperial ? QLocale().toString(f.precipitation / 25.4, 'f', 2) + QStringLiteral(" in")
                       : QLocale().toString(f.precipitation, 'f', 1) + QStringLiteral(" mm")},
        {QStringLiteral("high"), NONE}, {QStringLiteral("low"), NONE},
        {QStringLiteral("sunrise"), NONE}, {QStringLiteral("sunset"), NONE},
        {QStringLiteral("localTime"), timeText(at(f, now))},
    };
    const QList<Forecast::Day> days = daysLeft(f, now);
    if (!days.isEmpty() && at(f, days.first().time).date() == at(f, now).date()) {
        const Forecast::Day &d = days.first();
        m[QStringLiteral("high")] = degrees(d.high, imperial);
        m[QStringLiteral("low")] = degrees(d.low, imperial);
        // (No sunrise or sunset in a polar day or night.)
        if (d.sunrise)
            m[QStringLiteral("sunrise")] = timeText(at(f, d.sunrise));
        if (d.sunset)
            m[QStringLiteral("sunset")] = timeText(at(f, d.sunset));
    }
    return m;
}

QVariantList hoursView(const Forecast &f, bool imperial, qint64 now)
{
    QVariantList out;
    const bool fresh = now - f.fetched < 3600;
    for (const Forecast::Hour &h : f.hours) {
        if (h.time + 3600 <= now)
            continue;
        const bool current = h.time <= now;
        const Condition c = current && fresh ? describe(f.code, f.day) : describe(h.code, h.day);
        out.append(QVariantMap{
            {QStringLiteral("time"), current ? tr("Now")
                : QLocale().toString(at(f, h.time).time(), twelveHour() ? QStringLiteral("h AP") : QStringLiteral("HH:mm"))},
            {QStringLiteral("current"), current},
            {QStringLiteral("temperature"), degrees(current && fresh ? f.temperature : h.temperature, imperial)},
            {QStringLiteral("condition"), c.text},
            {QStringLiteral("icon"), c.icon},
            {QStringLiteral("rainChance"), whole(h.rainChance, QStringLiteral("%"))},
            {QStringLiteral("wet"), h.rainChance >= 20},
        });
        if (out.size() == 24)
            break;
    }
    return out;
}

QVariantList daysView(const Forecast &f, bool imperial, qint64 now)
{
    QVariantList out;
    const QList<Forecast::Day> days = daysLeft(f, now);
    double lowest = qInf(), highest = -qInf();
    for (const Forecast::Day &d : days) {
        if (!std::isnan(d.low))
            lowest = std::min(lowest, d.low);
        if (!std::isnan(d.high))
            highest = std::max(highest, d.high);
    }
    const double span = std::max(1.0, highest - lowest);
    const QDate today = at(f, now).date();
    for (const Forecast::Day &d : days) {
        const QDate date = at(f, d.time).date();
        const Condition c = describe(d.code, true);
        const bool range = !std::isnan(d.low) && !std::isnan(d.high);
        out.append(QVariantMap{
            {QStringLiteral("name"), date == today ? tr("Today") : QLocale().toString(date, QStringLiteral("dddd"))},
            {QStringLiteral("shortName"), date == today ? tr("Today") : QLocale().toString(date, QStringLiteral("ddd"))},
            {QStringLiteral("condition"), c.text},
            {QStringLiteral("icon"), c.icon},
            {QStringLiteral("high"), degrees(d.high, imperial)},
            {QStringLiteral("low"), degrees(d.low, imperial)},
            {QStringLiteral("rainChance"), whole(d.rainChance, QStringLiteral("%"))},
            {QStringLiteral("wet"), d.rainChance >= 20},
            // The bar: its ends within the week's range (0 to 1) and in °C for the colour.
            {QStringLiteral("hasRange"), range},
            {QStringLiteral("from"), range ? (d.low - lowest) / span : 0.0},
            {QStringLiteral("to"), range ? (d.high - lowest) / span : 0.0},
            {QStringLiteral("lowC"), range ? d.low : 0.0},
            {QStringLiteral("highC"), range ? d.high : 0.0},
        });
    }
    return out;
}
