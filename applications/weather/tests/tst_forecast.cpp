// Nuke Weather: parsing and wording, without a network. MIT.
#include "../src/forecast.h"
#include <QJsonArray>
#include <QJsonDocument>
#include <QLocale>
#include <QTest>
#include <cmath>

// Toronto, cut from a real reply: midnight on 10 December 2026 local time.
static const qint64 MIDNIGHT = 1796878800;
static QJsonObject reply()
{
    return QJsonDocument::fromJson(R"({"utc_offset_seconds":-18000,"timezone":"America/Toronto",
        "current":{"time":1796879700,"temperature_2m":1.1,"apparent_temperature":-1.7,"relative_humidity_2m":82,"is_day":0,
                   "weather_code":0,"wind_speed_10m":16.1,"wind_direction_10m":350,"precipitation":0.0,"pressure_msl":1015.4},
        "hourly":{"time":[1796878800,1796882400,1796886000],"temperature_2m":[1.0,1.4,null],"weather_code":[0,61,3],
                  "precipitation_probability":[0,40],"is_day":[0,0,0]},
        "daily":{"time":[1796878800,1796965200],"weather_code":[45,73],"temperature_2m_max":[7.2,2.5],
                 "temperature_2m_min":[-0.1,1.0],"precipitation_probability_max":[4,24],
                 "sunrise":[1796906417,1796992868],"sunset":[1796938825,1797025229]}})").object();
}

class TestForecast : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void initTestCase() { QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedKingdom)); }

    void current()
    {
        const Forecast f = Forecast::fromJson(reply(), MIDNIGHT + 900);
        QVERIFY(f.isValid());
        const QVariantMap c = currentView(f, false, MIDNIGHT + 900);
        QCOMPARE(c["temperature"].toString(), QStringLiteral("1°"));
        QCOMPARE(c["condition"].toString(), QStringLiteral("Clear"));
        QCOMPARE(c["icon"].toString(), QStringLiteral("weather-clear-night"));
        QCOMPARE(c["mood"].toString(), QStringLiteral("night"));
        QCOMPARE(c["wind"].toString(), QStringLiteral("16 km/h N"));
        QCOMPARE(c["low"].toString(), QStringLiteral("0°"));      // -0.1, never "-0"
        QCOMPARE(c["sunrise"].toString(), QStringLiteral("07:40"));   // the place's time, not ours
    }
    void imperial()
    {
        const QVariantMap c = currentView(Forecast::fromJson(reply(), MIDNIGHT), true, MIDNIGHT);
        QCOMPARE(c["temperature"].toString(), QStringLiteral("34°"));
        QCOMPARE(c["wind"].toString(), QStringLiteral("10 mph N"));
    }
    void hours()
    {
        const Forecast f = Forecast::fromJson(reply(), MIDNIGHT);
        QVariantList h = hoursView(f, false, MIDNIGHT + 900);
        QCOMPARE(h.size(), 3);
        QCOMPARE(h[0].toMap()["time"].toString(), QStringLiteral("Now"));
        QCOMPARE(h[1].toMap()["time"].toString(), QStringLiteral("01:00"));
        QCOMPARE(h[1].toMap()["wet"].toBool(), true);
        QCOMPARE(h[2].toMap()["temperature"].toString(), QStringLiteral("–"));   // null
        QCOMPARE(h[2].toMap()["rainChance"].toString(), QStringLiteral("–"));    // short array
        h = hoursView(f, false, MIDNIGHT + 2 * 3600);                             // hours that passed are gone
        QCOMPARE(h.size(), 1);
    }
    void days()
    {
        const Forecast f = Forecast::fromJson(reply(), MIDNIGHT);
        QVariantList d = daysView(f, false, MIDNIGHT + 900);
        QCOMPARE(d.size(), 2);
        QCOMPARE(d[0].toMap()["name"].toString(), QStringLiteral("Today"));
        QCOMPARE(d[0].toMap()["from"].toDouble(), 0.0);
        QCOMPARE(d[0].toMap()["to"].toDouble(), 1.0);
        QCOMPARE(d[1].toMap()["name"].toString(), QStringLiteral("Friday"));
        d = daysView(f, false, MIDNIGHT + 90000);                                 // an old cache, the next day
        QCOMPARE(d.size(), 1);
        QCOMPARE(d[0].toMap()["name"].toString(), QStringLiteral("Today"));
        QVERIFY(daysView(f, false, MIDNIGHT + 10 * 86400).isEmpty());
    }
    void unusable()
    {
        QVERIFY(!Forecast::fromJson({}, MIDNIGHT).isValid());
        QVERIFY(!Forecast::fromJson({{"current", "text"}}, MIDNIGHT).isValid());
        const Forecast bare = Forecast::fromJson({{"current", QJsonObject{{"temperature_2m", 5}}}}, MIDNIGHT);
        QVERIFY(bare.isValid());
        QCOMPARE(currentView(bare, false, MIDNIGHT)["humidity"].toString(), QStringLiteral("–"));
        QVERIFY(currentView(Forecast(), false, MIDNIGHT).isEmpty());
    }
    void absurdNumbers()
    {
        QJsonObject r = reply(), now = r["current"].toObject();
        for (const char *key : {"apparent_temperature", "relative_humidity_2m", "wind_speed_10m", "wind_direction_10m", "precipitation", "pressure_msl", "weather_code"})
            now[QLatin1String(key)] = 1e300;
        r["current"] = now;
        QJsonObject daily = r["daily"].toObject();
        daily["temperature_2m_max"] = QJsonArray{-1e18, 3e9};
        QJsonArray times, hourTimes;
        for (int i = 0; i < 5000; ++i) {
            times.append(MIDNIGHT + i * 86400.0);
            hourTimes.append(MIDNIGHT + i * 3600.0);
        }
        daily["time"] = times;
        r["daily"] = daily;
        r["hourly"] = QJsonObject{{"time", hourTimes}};
        const Forecast f = Forecast::fromJson(r, MIDNIGHT);
        QVERIFY(f.isValid());
        for (bool imperial : {false, true}) {
            const QVariantMap c = currentView(f, imperial, MIDNIGHT);
            for (const char *key : {"feelsLike", "humidity", "wind", "precipitation", "pressure", "high"})
                QCOMPARE(c[key].toString(), QStringLiteral("–"));
        }
        QCOMPARE(daysView(f, false, MIDNIGHT).size(), 16);
        QCOMPARE(f.hours.size(), 16 * 24);
        now["temperature_2m"] = 1e300;
        r["current"] = now;
        QVERIFY(!Forecast::fromJson(r, MIDNIGHT).isValid());
    }
    void everyCode()
    {
        for (int code : {0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99}) {
            for (bool day : {true, false}) {
                const Condition c = describe(code, day);
                QVERIFY2(c.text != describe(-1, day).text, qPrintable(QString::number(code)));
                QVERIFY2(QFile::exists(QStringLiteral(WEATHER_ICONS) + QLatin1Char('/') + c.icon + QStringLiteral(".svg")), qPrintable(c.icon));
            }
        }
    }
};

QTEST_GUILESS_MAIN(TestForecast)
#include "tst_forecast.moc"
