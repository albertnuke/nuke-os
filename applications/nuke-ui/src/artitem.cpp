// Nuke.Ui: a picture that fills a rounded area. MIT.
#include "artitem.h"
#include <QIcon>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QQmlFile>

ArtItem::ArtItem(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &ArtItem::changed, this, [this] { update(); });
}

void ArtItem::paint(QPainter *painter)
{
    const QRectF area = boundingRect();
    if (area.isEmpty())
        return;
    QImageReader reader(QQmlFile::urlToLocalFileOrQrc(m_source));
    const QSizeF full = QSizeF(reader.size()).scaled(area.size(), Qt::KeepAspectRatioByExpanding);
    const qreal dpr = painter->device()->devicePixelRatioF();
    reader.setScaledSize((full * dpr).toSize());
    const QImage image = reader.read();

    QPainterPath shape;
    shape.addRoundedRect(area, m_radius, m_radius);
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);
    painter->fillPath(shape, m_shade);
    qreal edge = 0;   // where the artwork begins, as a part of the width
    if (!image.isNull()) {
        edge = qBound(0.0, m_sphereAt - full.width() * 0.64 / area.width(), 0.6);
        QTransform t;
        // The sphere's centre is at 64 % of the artwork's width, 47 % of its height.
        t.translate(area.width() * m_sphereAt - full.width() * 0.64, (area.height() - full.height()) * 0.47);
        t.scale(full.width() / image.width(), full.height() / image.height());
        painter->save();
        painter->setRenderHint(QPainter::SmoothPixmapTransform);
        painter->setClipPath(shape);
        painter->setTransform(t, true);
        painter->drawImage(0, 0, image);
        painter->restore();
    }
    QLinearGradient side(area.topLeft(), area.topRight());
    QColor clear = m_shade;
    clear.setAlpha(0);
    QColor strong = m_shade;
    strong.setAlphaF(0.96f);
    side.setColorAt(0, m_shade);
    side.setColorAt(edge, m_shade);
    side.setColorAt(qMax(0.2, edge + 0.05), strong);
    side.setColorAt(0.72, clear);
    painter->fillPath(shape, side);
}
