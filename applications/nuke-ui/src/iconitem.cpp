// Nuke.Ui: an icon from the freedesktop icon theme, with fallbacks. MIT.
#include "iconitem.h"
#include <QFile>
#include <QHash>
#include <QLoggingCategory>
#include <QPainter>
#include <QQmlFile>
#include <QQuickWindow>

// QT_LOGGING_RULES="nuke.ui.icons.debug=true" prints where each icon came from.
Q_LOGGING_CATEGORY(lcIcons, "nuke.ui.icons", QtInfoMsg)

static QString kitGlyph(const QString &name)
{
    static const QHash<QString, QString> glyphs = {
        {QStringLiteral("edit-find-symbolic"), QStringLiteral("search")},
        {QStringLiteral("view-refresh-symbolic"), QStringLiteral("refresh")},
        {QStringLiteral("go-previous-symbolic"), QStringLiteral("back")},
        {QStringLiteral("go-next-symbolic"), QStringLiteral("forward")},
        {QStringLiteral("window-close-symbolic"), QStringLiteral("close")},
        {QStringLiteral("object-select-symbolic"), QStringLiteral("check")},
        {QStringLiteral("list-add-symbolic"), QStringLiteral("add")},
        {QStringLiteral("user-trash-symbolic"), QStringLiteral("trash")},
        {QStringLiteral("dialog-information-symbolic"), QStringLiteral("info")},
        {QStringLiteral("dialog-warning-symbolic"), QStringLiteral("warning")},
        {QStringLiteral("dialog-error-symbolic"), QStringLiteral("error")},
        {QStringLiteral("network-offline-symbolic"), QStringLiteral("offline")},
        {QStringLiteral("mark-location-symbolic"), QStringLiteral("location")},
        {QStringLiteral("edit-copy-symbolic"), QStringLiteral("copy")},
        {QStringLiteral("document-save-symbolic"), QStringLiteral("save")},
        {QStringLiteral("weather-clear-symbolic"), QStringLiteral("sun")},
        {QStringLiteral("weather-clear-night-symbolic"), QStringLiteral("moon")},
    };
    const QString glyph = name.startsWith(QLatin1String("nuke:")) ? name.mid(5) : glyphs.value(name);
    const QString path = QStringLiteral(":/qt/qml/Nuke/Ui/icons/%1.svg").arg(glyph);
    return !glyph.isEmpty() && QFile::exists(path) ? path : QString();
}

IconItem::IconItem(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
}

void IconItem::setName(const QString &name)
{
    if (name == m_name)
        return;
    m_name = name;
    Q_EMIT nameChanged();
    resolve();
}

void IconItem::setFallback(const QUrl &url)
{
    if (url == m_fallback)
        return;
    m_fallback = url;
    Q_EMIT fallbackChanged();
    resolve();
}

void IconItem::setColor(const QColor &color)
{
    if (color == m_color)
        return;
    m_color = color;
    update();
    Q_EMIT colorChanged();
}

void IconItem::componentComplete()
{
    QQuickPaintedItem::componentComplete();
    resolve();
}

void IconItem::resolve()
{
    if (!isComponentComplete())
        return;
    const QString kit = kitGlyph(m_name);
    m_icon = QIcon();
    m_origin.clear();
    if (!m_name.isEmpty() && !m_name.startsWith(QLatin1String("nuke:"))) {
        // Qt also accepts a shorter name ("weather-few-clouds" -> "weather");
        // only the icon that was asked for counts as found.
        const QIcon themed = QIcon::fromTheme(m_name);
        if (!themed.isNull() && (themed.name().isEmpty() || themed.name() == m_name)) {
            m_icon = themed;
            m_origin = QStringLiteral("theme");
        }
    }
    m_tint = m_name.endsWith(QLatin1String("-symbolic"));
    if (m_icon.isNull() && !m_fallback.isEmpty()) {
        m_icon = QIcon(QQmlFile::urlToLocalFileOrQrc(m_fallback));
        m_origin = QStringLiteral("fallback");
    }
    if (m_icon.isNull() && !m_name.isEmpty()) {
        m_origin = kit.isEmpty() ? QStringLiteral("missing") : QStringLiteral("kit");
        m_icon = QIcon(kit.isEmpty() ? QStringLiteral(":/qt/qml/Nuke/Ui/icons/image-missing.svg") : kit);
        m_tint = true;
    }
    if (!m_name.isEmpty())
        qCDebug(lcIcons).noquote() << m_name << "->" << m_origin;
    update();
    Q_EMIT originChanged();
}

void IconItem::paint(QPainter *painter)
{
    if (m_icon.isNull() || width() < 1 || height() < 1)
        return;
    const qreal dpr = window() ? window()->effectiveDevicePixelRatio() : 1.0;
    QPixmap pix = m_icon.pixmap(QSizeF(width(), height()).toSize(), dpr);
    if (pix.isNull())
        return;
    if (m_tint) {
        QPainter p(&pix);
        p.setCompositionMode(QPainter::CompositionMode_SourceIn);
        p.fillRect(QRectF(QPointF(), pix.deviceIndependentSize()), m_color);
    }
    const QSizeF s = pix.deviceIndependentSize();
    painter->drawPixmap(QPointF((width() - s.width()) / 2, (height() - s.height()) / 2), pix);
}
