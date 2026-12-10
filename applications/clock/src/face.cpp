// Nuke Clock: a clock face, and a ring that fills. MIT.
#include "face.h"
#include <QPainter>
#include <QPainterPath>
#include <QtMath>

Dial::Dial(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &Dial::changed, this, [this] { update(); });
}

static void hand(QPainter *p, qreal degrees, qreal back, qreal length, qreal width, const QColor &color)
{
    p->save();
    p->rotate(degrees);
    p->setPen(QPen(color, width, Qt::SolidLine, Qt::RoundCap));
    p->drawLine(QPointF(0, back), QPointF(0, -length));
    p->restore();
}

void Dial::paint(QPainter *p)
{
    const qreal r = qMin(width(), height()) / 2;
    p->setRenderHint(QPainter::Antialiasing);
    p->translate(width() / 2, height() / 2);
    p->setPen(Qt::NoPen);
    p->setBrush(m_face);
    p->drawEllipse(QPointF(0, 0), r, r);
    for (int i = 0; i < 60; ++i) {
        const bool hour = i % 5 == 0;
        if (!hour && !m_minuteMarks)
            continue;
        QColor c = m_ink;
        c.setAlphaF(c.alphaF() * (i % 15 == 0 ? 0.9f : hour ? 0.5f : 0.22f));
        p->save();
        p->rotate(i * 6);
        p->setPen(QPen(c, r * (hour ? 0.03 : 0.015), Qt::SolidLine, Qt::RoundCap));
        p->drawLine(QPointF(0, -r * 0.88), QPointF(0, -r * (hour ? 0.78 : 0.84)));
        p->restore();
    }
    hand(p, (m_hour % 12 + m_minute / 60.0) * 30, 0, r * 0.46, r * 0.075, m_ink);
    hand(p, (m_minute + qMax(0, m_second) / 60.0) * 6, 0, r * 0.68, r * 0.05, m_ink);
    if (m_second >= 0)
        hand(p, m_second * 6, r * 0.14, r * 0.74, r * 0.022, m_accent);
    p->setPen(Qt::NoPen);
    p->setBrush(m_second >= 0 ? m_accent : m_ink);
    p->drawEllipse(QPointF(0, 0), r * 0.055, r * 0.055);
}

Orbits::Orbits(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &Orbits::changed, this, [this] { update(); });
}

void Orbits::paint(QPainter *p)
{
    p->setRenderHint(QPainter::Antialiasing);
    QPainterPath corners;
    corners.addRoundedRect(QRectF(0, 0, width(), height()), m_radius, m_radius);
    QColor fill = m_color;
    fill.setAlphaF(m_color.alphaF() * 0.25f);
    for (const qreal r : {150.0, 210.0, 280.0}) {
        QPainterPath circle, inner;
        circle.addEllipse(m_centre, r, r);
        inner.addEllipse(m_centre, r - 1, r - 1);
        p->fillPath(circle.intersected(corners), fill);
        p->fillPath(circle.subtracted(inner).intersected(corners), m_color);
    }
    // One small body on the middle orbit.
    const qreal a = qDegreesToRadians(205.0);
    p->setPen(Qt::NoPen);
    QColor body = m_color;
    body.setAlphaF(0.9f);
    p->setBrush(body);
    p->drawEllipse(m_centre + QPointF(qCos(a), qSin(a)) * 210, 3.5, 3.5);
}

ProgressRing::ProgressRing(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &ProgressRing::changed, this, [this] { update(); });
}

void ProgressRing::paint(QPainter *p)
{
    const qreal r = qMin(width(), height()) / 2 - m_thickness;
    p->setRenderHint(QPainter::Antialiasing);
    p->translate(width() / 2, height() / 2);
    const QRectF box(-r, -r, 2 * r, 2 * r);
    p->setPen(QPen(m_track, m_thickness));
    p->drawEllipse(box);
    if (m_ticks) {
        for (int i = 0; i < 60; ++i) {
            p->save();
            p->rotate(i * 6);
            p->setPen(QPen(m_track, i % 5 == 0 ? 2.5 : 1.5, Qt::SolidLine, Qt::RoundCap));
            p->drawLine(QPointF(0, -r + m_thickness * 1.5), QPointF(0, -r + m_thickness * (i % 5 == 0 ? 2.4 : 2.0)));
            p->restore();
        }
    }
    const qreal value = qBound(0.0, m_value, 1.0);
    if (value <= 0)
        return;
    p->setPen(QPen(m_color, m_thickness, Qt::SolidLine, Qt::RoundCap));
    p->drawArc(box, 90 * 16, -qRound(value * 360 * 16));
    const qreal a = qDegreesToRadians(value * 360 - 90);
    p->setPen(Qt::NoPen);
    p->setBrush(m_dot);
    p->drawEllipse(QPointF(qCos(a) * r, qSin(a) * r), m_thickness * 0.27, m_thickness * 0.27);
}
