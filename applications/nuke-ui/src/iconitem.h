// Nuke.Ui: an icon from the freedesktop icon theme, with fallbacks. MIT.
#pragma once
#include <QColor>
#include <QIcon>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

// Looks for, in this order:
//   1. name in the current icon theme (Nuke, then Papirus-Dark, hicolor);
//   2. fallback, an SVG the app bundles (a qrc: URL);
//   3. the kit's own glyph for that name (icons/*.svg).
// "nuke:<glyph>" names a kit glyph directly. Names ending in -symbolic and kit
// glyphs are drawn in `color`; other icons keep their own colours.
class IconItem : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY nameChanged FINAL)
    Q_PROPERTY(QUrl fallback READ fallback WRITE setFallback NOTIFY fallbackChanged FINAL)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged FINAL)
    // Where the icon came from: "theme", "fallback", "kit" or "missing".
    Q_PROPERTY(QString origin READ origin NOTIFY originChanged FINAL)
public:
    explicit IconItem(QQuickItem *parent = nullptr);
    QString name() const { return m_name; }
    void setName(const QString &name);
    QUrl fallback() const { return m_fallback; }
    void setFallback(const QUrl &url);
    QColor color() const { return m_color; }
    void setColor(const QColor &color);
    QString origin() const { return m_origin; }
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void nameChanged();
    void fallbackChanged();
    void colorChanged();
    void originChanged();
protected:
    void componentComplete() override;
private:
    void resolve();
    QString m_name, m_origin;
    QUrl m_fallback;
    QColor m_color = Qt::white;
    QIcon m_icon;
    bool m_tint = false;
};
