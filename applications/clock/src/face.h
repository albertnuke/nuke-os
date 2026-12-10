// Nuke Clock: a clock face, and a ring that fills. MIT.
#pragma once
#include <QColor>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

class Dial : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int hour MEMBER m_hour NOTIFY changed FINAL)
    Q_PROPERTY(int minute MEMBER m_minute NOTIFY changed FINAL)
    Q_PROPERTY(int second MEMBER m_second NOTIFY changed FINAL)     // -1: no second hand
    Q_PROPERTY(QColor face MEMBER m_face NOTIFY changed FINAL)
    Q_PROPERTY(QColor ink MEMBER m_ink NOTIFY changed FINAL)
    Q_PROPERTY(QColor accent MEMBER m_accent NOTIFY changed FINAL)
    Q_PROPERTY(bool minuteMarks MEMBER m_minuteMarks NOTIFY changed FINAL)
public:
    explicit Dial(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void changed();
private:
    int m_hour = 0, m_minute = 0, m_second = -1;
    QColor m_face, m_ink, m_accent;
    bool m_minuteMarks = false;
};

// Circles around a point, as in the Nuke OS artwork, inside round corners.
class Orbits : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QPointF centre MEMBER m_centre NOTIFY changed FINAL)
    Q_PROPERTY(QColor color MEMBER m_color NOTIFY changed FINAL)
    Q_PROPERTY(qreal radius MEMBER m_radius NOTIFY changed FINAL)
public:
    explicit Orbits(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void changed();
private:
    QPointF m_centre;
    QColor m_color;
    qreal m_radius = 0;
};

// `value` 0 to 1, clockwise from the top, with a bright dot at its end.
class ProgressRing : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(qreal value MEMBER m_value NOTIFY changed FINAL)
    Q_PROPERTY(qreal thickness MEMBER m_thickness NOTIFY changed FINAL)
    Q_PROPERTY(QColor track MEMBER m_track NOTIFY changed FINAL)
    Q_PROPERTY(QColor color MEMBER m_color NOTIFY changed FINAL)
    Q_PROPERTY(QColor dot MEMBER m_dot NOTIFY changed FINAL)
    Q_PROPERTY(bool ticks MEMBER m_ticks NOTIFY changed FINAL)
public:
    explicit ProgressRing(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void changed();
private:
    qreal m_value = 0, m_thickness = 12;
    QColor m_track, m_color, m_dot;
    bool m_ticks = false;
};
