// Nuke System Monitor: a filled line over the last minute, and a ring. MIT.
#include "graph.h"
#include <QPainter>
#include <QPainterPath>
#include <cmath>

Graph::Graph(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &Graph::changed, this, [this] { update(); });
}

// The next 1, 2 or 5 times a power of ten, counted in kB, MB or GB of 1024, so
// that the scale is a round number and rarely changes.
qreal Graph::scaleTop() const
{
    if (m_top > 0)
        return m_top;
    qreal most = m_floor;
    for (const QList<qreal> &s : {m_values, m_second})
        for (qreal v : s)
            most = qMax(most, v);
    qreal unit = 1;
    while (most / unit >= 1000)
        unit *= 1024;
    const qreal power = unit * std::pow(10, std::floor(std::log10(qMax(1.0, most / unit))));
    for (qreal step : {1.0, 2.0, 5.0})
        if (most <= step * power)
            return step * power;
    return 10 * power;
}

void Graph::series(QPainter *painter, const QList<qreal> &values, const QColor &color, qreal top)
{
    if (values.size() < 2)
        return;
    const qreal step = width() / (values.size() - 1), room = height() - 3;
    const auto point = [&](qsizetype i) { return QPointF(i * step, 1.5 + room * (1 - qBound(0.0, values.at(i) / top, 1.0))); };
    QPainterPath line(point(0));
    for (qsizetype i = 1; i < values.size(); ++i) {
        const QPointF a = point(i - 1), b = point(i);
        line.cubicTo(QPointF(a.x() + step / 2, a.y()), QPointF(a.x() + step / 2, b.y()), b);
    }
    QPainterPath area = line;
    area.lineTo(width(), height());
    area.lineTo(0, height());
    area.closeSubpath();
    QLinearGradient fill(0, 0, 0, height());
    QColor strong = color, weak = color;
    strong.setAlphaF(0.42f);
    weak.setAlphaF(0.03f);
    fill.setColorAt(0, strong);
    fill.setColorAt(1, weak);
    painter->fillPath(area, fill);
    painter->strokePath(line, QPen(color, 2, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
}

void Graph::paint(QPainter *painter)
{
    painter->setRenderHint(QPainter::Antialiasing, false);
    painter->setPen(QPen(m_gridColor, 1));
    for (int i = 0; i <= 4; ++i) {
        const int y = qRound((height() - 1) * i / 4);
        painter->drawLine(0, y, int(width()), y);
    }
    painter->setRenderHint(QPainter::Antialiasing, true);
    const qreal top = scaleTop();
    series(painter, m_second, m_secondColor, top);
    series(painter, m_values, m_color, top);
}

Ring::Ring(QQuickItem *parent) : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    connect(this, &Ring::changed, this, [this] { update(); });
}

void Ring::paint(QPainter *painter)
{
    const qreal side = qMin(width(), height()) - m_thickness;
    const QRectF box((width() - side) / 2, (height() - side) / 2, side, side);
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(QPen(m_track, m_thickness));
    painter->drawEllipse(box);
    if (m_value > 0.001) {
        painter->setPen(QPen(m_color, m_thickness, Qt::SolidLine, Qt::RoundCap));
        painter->drawArc(box, 90 * 16, -qRound(qMin(1.0, m_value) * 360 * 16));
    }
}
