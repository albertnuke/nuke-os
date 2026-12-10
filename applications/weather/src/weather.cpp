// Nuke Weather: places, requests and the cache behind the window. MIT.
//
// Requests go to Open-Meteo only, when the window opens, every 30 minutes
// while it is open, on Refresh and for a city search. They carry the search
// text or the place's coordinates, no key and no identifier (docs/PRIVACY.md).
#include "weather.h"
#include "apibase.h"
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLocale>
#include <QLoggingCategory>
#include <QNetworkReply>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrlQuery>

// QT_LOGGING_RULES="nuke.weather.debug=true" prints what is asked for and when.
Q_LOGGING_CATEGORY(lcWeather, "nuke.weather", QtInfoMsg)

static constexpr int REFRESH_MS = 30 * 60 * 1000;
static constexpr int TYPING_PAUSE_MS = 450;
static constexpr int TIMEOUT_MS = 15 * 1000;
static constexpr int MAX_PLACES = 8;

static double latitude(const QVariantMap &p) { return p.value(QStringLiteral("lat")).toDouble(); }
static double longitude(const QVariantMap &p) { return p.value(QStringLiteral("lon")).toDouble(); }

static bool samePlace(const QVariantMap &a, const QVariantMap &b)
{
    return qAbs(latitude(a) - latitude(b)) < 1e-4 && qAbs(longitude(a) - longitude(b)) < 1e-4;
}

static bool usable(const QVariantMap &p)
{
    return !p.value(QStringLiteral("name")).toString().isEmpty() && p.contains(QStringLiteral("lat"))
        && p.contains(QStringLiteral("lon")) && qAbs(latitude(p)) <= 90 && qAbs(longitude(p)) <= 180;
}

static QString cacheFile(const QVariantMap &p)
{
    return QStandardPaths::writableLocation(QStandardPaths::CacheLocation)
        + QStringLiteral("/forecast_%1_%2.json").arg(latitude(p), 0, 'f', 4).arg(longitude(p), 0, 'f', 4);
}

// ~/.config/nukeos/weather.conf, beside Welcome's.
Weather::Weather(QObject *parent, qint64 maxReply)
    : QObject(parent), m_maxReply(maxReply), m_settings(QStringLiteral("nukeos"), QStringLiteral("weather"))
{
    m_net.setTransferTimeout(TIMEOUT_MS);
    m_imperial = m_settings.value(QStringLiteral("units"),
        QLocale().measurementSystem() == QLocale::ImperialUSSystem ? QStringLiteral("imperial") : QStringLiteral("metric"))
        .toString() == QLatin1String("imperial");
    const int n = m_settings.beginReadArray(QStringLiteral("places"));
    for (int i = 0; i < qMin(n, MAX_PLACES); ++i) {
        m_settings.setArrayIndex(i);
        QVariantMap p;
        for (const QString &key : m_settings.childKeys())
            p.insert(key, m_settings.value(key));
        if (usable(p))
            m_places.append(p);
    }
    m_settings.endArray();

    m_refreshTimer.setInterval(REFRESH_MS);
    connect(&m_refreshTimer, &QTimer::timeout, this, &Weather::refresh);
    m_searchTimer.setSingleShot(true);
    m_searchTimer.setInterval(TYPING_PAUSE_MS);
    connect(&m_searchTimer, &QTimer::timeout, this, &Weather::sendSearch);
    if (hasPlace())
        loadPlace();
}

// ------------------------------------------------------------- display --

QVariantMap Weather::current() const { return currentView(m_forecast, m_imperial, QDateTime::currentSecsSinceEpoch()); }
QVariantList Weather::hours() const { return hoursView(m_forecast, m_imperial, QDateTime::currentSecsSinceEpoch()); }
QVariantList Weather::days() const { return daysView(m_forecast, m_imperial, QDateTime::currentSecsSinceEpoch()); }

QString Weather::updated() const
{
    if (!m_forecast.isValid())
        return QString();
    const QDateTime t = QDateTime::fromSecsSinceEpoch(m_forecast.fetched);
    if (t.date() == QDate::currentDate())
        return timeText(t);
    return QLocale().toString(t.date(), QStringLiteral("d MMM")) + QStringLiteral(", ") + timeText(t);
}

void Weather::setImperial(bool imperial)
{
    if (imperial == m_imperial)
        return;
    m_imperial = imperial;
    m_settings.setValue(QStringLiteral("units"), imperial ? QStringLiteral("imperial") : QStringLiteral("metric"));
    Q_EMIT forecastChanged();
}

// ------------------------------------------------------------- network --

// NUKE_WEATHER_API_BASE=http://127.0.0.1:9 sends every request to another
// server on this computer (tests: offline, errors). Other hosts are ignored.
QNetworkReply *Weather::get(const QString &host, const QString &path, const QUrlQuery &query, const Done &done)
{
    const QString wanted = qEnvironmentVariable("NUKE_WEATHER_API_BASE"), base = loopbackBase(wanted);
    if (!wanted.isEmpty() && base.isEmpty())
        qWarning("nuke-weather: NUKE_WEATHER_API_BASE is ignored, it does not name a server on this computer");
    QUrl url((base.isEmpty() ? QStringLiteral("https://") + host : base) + path);
    url.setQuery(query);
    QNetworkRequest request(url);
    // Nothing that tells users apart: one agent string, a fixed language (Qt
    // would send the user's), no cookies.
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("nuke-weather"));
    request.setRawHeader("Accept-Language", "en");
    request.setAttribute(QNetworkRequest::CookieLoadControlAttribute, QNetworkRequest::Manual);
    request.setAttribute(QNetworkRequest::CookieSaveControlAttribute, QNetworkRequest::Manual);

    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::SameOriginRedirectPolicy);

    QNetworkReply *reply = m_net.get(request);
    // Nothing is read before the end, so what waits is the whole answer so far.
    const auto stop = [reply, max = m_maxReply] {
        if (reply->bytesAvailable() > max && reply->isRunning()) {
            reply->setProperty("tooLarge", true);
            reply->abort();
        }
    };
    connect(reply, &QNetworkReply::downloadProgress, reply, stop);
    connect(reply, &QIODevice::readyRead, reply, stop);
    connect(reply, &QNetworkReply::finished, this, [reply, done, max = m_maxReply] {
        reply->deleteLater();
        qCDebug(lcWeather) << "answer" << reply->url().path() << reply->error()
                           << reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QString offline = QStringLiteral("offline"), error = QStringLiteral("error");
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (status >= 400) {
            done({}, error, status == 429 ? tr("The weather service is busy. Try again in a few minutes.")
                                          : tr("The weather service answered with an error (HTTP %1).").arg(status));
            return;
        }
        // The last piece can pass the limit without a signal before this one.
        const QByteArray body = reply->isOpen() ? reply->read(max + 1) : QByteArray();
        if (reply->property("tooLarge").toBool() || body.size() > max) {
            done({}, error, tr("The weather service sent far more than a forecast. It was not used."));
            return;
        }
        switch (reply->error()) {
        case QNetworkReply::NoError:
            break;
        case QNetworkReply::OperationCanceledError:
        case QNetworkReply::TimeoutError:
            done({}, error, tr("The weather service did not answer in time."));
            return;
        case QNetworkReply::SslHandshakeFailedError:
            done({}, error, tr("No secure connection to the weather service. Check this computer's date and time."));
            return;
        default:
            done({}, offline, tr("The weather service cannot be reached. Check your connection."));
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(body);
        if (!doc.isObject()) {
            done({}, error, tr("The weather service sent an answer that could not be read."));
            return;
        }
        done(doc.object(), QString(), QString());
    });
    return reply;
}

// Drop a request whose answer no longer matters, without its callback.
void Weather::cancel(QPointer<QNetworkReply> &reply)
{
    if (QNetworkReply *r = reply.data()) {
        reply.clear();
        r->disconnect(this);      // only our callback: Qt's own connections carry the abort
        r->abort();
        r->deleteLater();
    }
}

void Weather::refresh()
{
    if (!hasPlace() || loading())
        return;
    const QVariantMap p = place();
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("latitude"), QString::number(latitude(p), 'f', 4));
    q.addQueryItem(QStringLiteral("longitude"), QString::number(longitude(p), 'f', 4));
    q.addQueryItem(QStringLiteral("current"), QStringLiteral("temperature_2m,apparent_temperature,relative_humidity_2m,is_day,"
                                                             "weather_code,wind_speed_10m,wind_direction_10m,precipitation,pressure_msl"));
    // All seven days by the hour, so that the cache still has the next 24
    // hours when it is read offline a few days later.
    q.addQueryItem(QStringLiteral("hourly"), QStringLiteral("temperature_2m,weather_code,precipitation_probability,is_day"));
    q.addQueryItem(QStringLiteral("daily"), QStringLiteral("weather_code,temperature_2m_max,temperature_2m_min,"
                                                           "precipitation_probability_max,sunrise,sunset"));
    q.addQueryItem(QStringLiteral("forecast_days"), QStringLiteral("7"));
    q.addQueryItem(QStringLiteral("timezone"), QStringLiteral("auto"));
    q.addQueryItem(QStringLiteral("timeformat"), QStringLiteral("unixtime"));
    m_refreshTimer.start();
    m_forecastReply = get(QStringLiteral("api.open-meteo.com"), QStringLiteral("/v1/forecast"), q,
                          [this, p](const QJsonObject &reply, const QString &problem, const QString &text) {
        m_forecastReply.clear();
        m_problem = problem;
        m_problemText = text;
        if (problem.isEmpty()) {
            const Forecast f = Forecast::fromJson(reply, QDateTime::currentSecsSinceEpoch());
            if (f.isValid()) {
                m_forecast = f;
                QDir().mkpath(QFileInfo(cacheFile(p)).absolutePath());
                QSaveFile file(cacheFile(p));
                const QJsonObject cached{{QStringLiteral("fetched"), f.fetched}, {QStringLiteral("forecast"), reply}};
                if (!file.open(QIODevice::WriteOnly) || file.write(QJsonDocument(cached).toJson(QJsonDocument::Compact)) < 0
                    || !file.commit())
                    qWarning("nuke-weather: cannot save %s: %s", qPrintable(file.fileName()), qPrintable(file.errorString()));
            } else {
                m_problem = QStringLiteral("error");
                m_problemText = tr("The weather service sent an answer without a forecast.");
            }
        }
        Q_EMIT forecastChanged();   // also after a failure: the hours move on
        Q_EMIT statusChanged();
    });
    qCDebug(lcWeather) << "refresh" << p.value(QStringLiteral("name")).toString();
    Q_EMIT statusChanged();
}

// ------------------------------------------------------------- search --

void Weather::setSearch(const QString &state, const QVariantList &results, const QString &problem)
{
    m_searchState = state;
    m_results = results;
    m_searchProblem = problem;
    Q_EMIT searchChanged();
}

void Weather::search(const QString &text, bool now)
{
    const QString query = text.simplified();
    if (query == m_query && !now)
        return;
    qCDebug(lcWeather) << "search" << query << (now ? "now" : "after a pause");
    m_query = query;
    m_takeFirst = false;
    cancel(m_searchReply);
    m_searchTimer.stop();
    if (query.size() < 2) {       // the service needs two letters
        setSearch(QStringLiteral("idle"));
        return;
    }
    setSearch(QStringLiteral("busy"), m_results);
    if (now)
        sendSearch();
    else
        m_searchTimer.start();
}

void Weather::openCity(const QString &name)
{
    search(name, true);
    m_takeFirst = true;
}

void Weather::sendSearch()
{
    QUrlQuery q;
    // (QUrlQuery leaves "+" alone, which servers read as a space.)
    q.addQueryItem(QStringLiteral("name"), QString::fromLatin1(QUrl::toPercentEncoding(m_query)));
    q.addQueryItem(QStringLiteral("count"), QStringLiteral("8"));
    q.addQueryItem(QStringLiteral("language"), QStringLiteral("en"));
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    m_searchReply = get(QStringLiteral("geocoding-api.open-meteo.com"), QStringLiteral("/v1/search"), q,
                        [this](const QJsonObject &reply, const QString &problem, const QString &text) {
        m_searchReply.clear();
        if (!problem.isEmpty()) {
            setSearch(problem, {}, text);
            return;
        }
        QVariantList found;
        const QJsonArray results = reply.value(QLatin1String("results")).toArray();
        for (const QJsonValue &v : results) {
            const QJsonObject o = v.toObject();
            const QString name = o.value(QLatin1String("name")).toString();
            QStringList region;
            for (const char *key : {"admin1", "country"}) {
                const QString part = o.value(QLatin1String(key)).toString();
                if (!part.isEmpty() && !region.contains(part))
                    region.append(part);
            }
            if (!o.value(QLatin1String("latitude")).isDouble() || !o.value(QLatin1String("longitude")).isDouble())
                continue;
            const QVariantMap p{{QStringLiteral("name"), name}, {QStringLiteral("region"), region.join(QStringLiteral(", "))},
                                {QStringLiteral("lat"), o.value(QLatin1String("latitude")).toDouble()},
                                {QStringLiteral("lon"), o.value(QLatin1String("longitude")).toDouble()}};
            if (usable(p))
                found.append(p);
        }
        const bool take = m_takeFirst && !found.isEmpty();
        setSearch(found.isEmpty() ? QStringLiteral("none") : QStringLiteral("results"), found);
        if (take)
            choose(found.first().toMap());
    });
}

// ------------------------------------------------------------- places --

void Weather::choose(const QVariantMap &place)
{
    if (!usable(place))
        return;
    m_places.removeIf([&](const QVariant &v) { return samePlace(v.toMap(), place); });
    m_places.prepend(place);
    while (m_places.size() > MAX_PLACES)
        QFile::remove(cacheFile(m_places.takeLast().toMap()));
    savePlaces();
    search(QString());
    loadPlace();
}

void Weather::remove(const QVariantMap &place)
{
    const bool shown = hasPlace() && samePlace(this->place(), place);
    m_places.removeIf([&](const QVariant &v) { return samePlace(v.toMap(), place); });
    if (shown)
        cancel(m_forecastReply);      // or its answer would write the cache again
    QFile::remove(cacheFile(place));
    savePlaces();
    if (shown)
        loadPlace();
}

void Weather::savePlaces()
{
    m_settings.remove(QStringLiteral("places"));
    m_settings.beginWriteArray(QStringLiteral("places"), int(m_places.size()));
    for (int i = 0; i < m_places.size(); ++i) {
        m_settings.setArrayIndex(i);
        const QVariantMap p = m_places.at(i).toMap();
        for (auto it = p.begin(); it != p.end(); ++it)
            m_settings.setValue(it.key(), it.value());
    }
    m_settings.endArray();
    Q_EMIT placesChanged();
}

// Show the first place: its cached forecast at once, then a fresh one.
void Weather::loadPlace()
{
    cancel(m_forecastReply);
    m_refreshTimer.stop();
    m_forecast = Forecast();
    m_problem.clear();
    m_problemText.clear();
    if (hasPlace()) {
        QFile file(cacheFile(place()));
        if (file.size() <= m_maxReply * 2 && file.open(QIODevice::ReadOnly)) {
            const QJsonObject cached = QJsonDocument::fromJson(file.readAll()).object();
            m_forecast = Forecast::fromJson(cached.value(QLatin1String("forecast")).toObject(),
                                            cached.value(QLatin1String("fetched")).toInteger());
        }
        refresh();
    }
    Q_EMIT forecastChanged();
    Q_EMIT statusChanged();
}
