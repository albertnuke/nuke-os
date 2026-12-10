// Nuke Weather: places, requests and the cache behind the window. MIT.
#pragma once
#include "forecast.h"
#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QSettings>
#include <QTimer>
#include <QtQml/qqmlregistration.h>
#include <functional>

class QNetworkReply;
class QUrlQuery;

class Weather : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    // Saved places, the shown one first: maps of name, region, lat, lon.
    Q_PROPERTY(QVariantList places READ places NOTIFY placesChanged FINAL)
    Q_PROPERTY(QVariantMap place READ place NOTIFY placesChanged FINAL)
    Q_PROPERTY(bool hasPlace READ hasPlace NOTIFY placesChanged FINAL)
    Q_PROPERTY(bool imperial READ imperial WRITE setImperial NOTIFY forecastChanged FINAL)

    Q_PROPERTY(bool hasForecast READ hasForecast NOTIFY forecastChanged FINAL)
    Q_PROPERTY(QVariantMap current READ current NOTIFY forecastChanged FINAL)
    Q_PROPERTY(QVariantList hours READ hours NOTIFY forecastChanged FINAL)
    Q_PROPERTY(QVariantList days READ days NOTIFY forecastChanged FINAL)
    Q_PROPERTY(QString updated READ updated NOTIFY forecastChanged FINAL)

    Q_PROPERTY(bool loading READ loading NOTIFY statusChanged FINAL)
    // Why the last refresh failed: "" (it did not), "offline" or "error".
    Q_PROPERTY(QString problem READ problem NOTIFY statusChanged FINAL)
    Q_PROPERTY(QString problemText READ problemText NOTIFY statusChanged FINAL)

    // "idle", "busy", "results", "none", "offline" or "error".
    Q_PROPERTY(QString searchState READ searchState NOTIFY searchChanged FINAL)
    Q_PROPERTY(QString searchProblem READ searchProblem NOTIFY searchChanged FINAL)
    Q_PROPERTY(QVariantList results READ results NOTIFY searchChanged FINAL)
public:
    explicit Weather(QObject *parent = nullptr, qint64 maxReply = 2 * 1024 * 1024);   // bytes of an answer

    QVariantList places() const { return m_places; }
    QVariantMap place() const { return m_places.value(0).toMap(); }
    bool hasPlace() const { return !m_places.isEmpty(); }
    bool imperial() const { return m_imperial; }
    void setImperial(bool imperial);
    bool hasForecast() const { return m_forecast.isValid(); }
    QVariantMap current() const;
    QVariantList hours() const;
    QVariantList days() const;
    QString updated() const;
    bool loading() const { return !m_forecastReply.isNull(); }
    QString problem() const { return m_problem; }
    QString problemText() const { return m_problemText; }
    QString searchState() const { return m_searchState; }
    QString searchProblem() const { return m_searchProblem; }
    QVariantList results() const { return m_results; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void search(const QString &text, bool now = false);   // waits for a pause in typing unless now
    Q_INVOKABLE void choose(const QVariantMap &place);                // show it and remember it
    Q_INVOKABLE void remove(const QVariantMap &place);
    Q_INVOKABLE void openCity(const QString &name);                   // the first match (--city)

Q_SIGNALS:
    void placesChanged();
    void forecastChanged();
    void statusChanged();
    void searchChanged();

private:
    // problem is "" and reply the JSON object, or problem and text say what failed.
    using Done = std::function<void(const QJsonObject &reply, const QString &problem, const QString &text)>;
    QNetworkReply *get(const QString &host, const QString &path, const QUrlQuery &query, const Done &done);
    void cancel(QPointer<QNetworkReply> &reply);
    void sendSearch();
    void setSearch(const QString &state, const QVariantList &results = {}, const QString &problem = {});
    void loadPlace();
    void savePlaces();

    const qint64 m_maxReply;
    QNetworkAccessManager m_net;
    QSettings m_settings;
    QVariantList m_places, m_results;
    bool m_imperial = false, m_takeFirst = false;
    Forecast m_forecast;
    QPointer<QNetworkReply> m_forecastReply, m_searchReply;
    QString m_problem, m_problemText, m_query, m_searchState = QStringLiteral("idle"), m_searchProblem;
    QTimer m_refreshTimer, m_searchTimer;
};
