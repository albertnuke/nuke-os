// Nuke.Ui: a picture that fills a rounded area. MIT.
#pragma once
#include <QColor>
#include <QImage>
#include <QQuickPaintedItem>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

// Draws the wallpaper artwork `source` (SVG) cropped to fill the item, with
// round corners. The sphere in it stands at `sphereAt` of the width, and the
// left side fades into `shade`, so that text on it stays readable.
class ArtItem : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QUrl source MEMBER m_source NOTIFY changed FINAL)
    Q_PROPERTY(qreal radius MEMBER m_radius NOTIFY changed FINAL)
    Q_PROPERTY(qreal sphereAt MEMBER m_sphereAt NOTIFY changed FINAL)
    Q_PROPERTY(QColor shade MEMBER m_shade NOTIFY changed FINAL)
public:
    explicit ArtItem(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void changed();
private:
    QUrl m_source;
    qreal m_radius = 0, m_sphereAt = 0.82;
    QColor m_shade;
};
