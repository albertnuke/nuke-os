// Nuke System Monitor: a filled line over the last minute, and a ring. MIT.
#pragma once
#include <QColor>
#include <QList>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

// One or two series, newest at the right. `maximum` is the value at the upper
// edge; 0 fits the largest value shown (but at least `minimumTop`).
class Graph : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QList<qreal> values MEMBER m_values NOTIFY changed FINAL)
    Q_PROPERTY(QList<qreal> second MEMBER m_second NOTIFY changed FINAL)
    Q_PROPERTY(QColor color MEMBER m_color NOTIFY changed FINAL)
    Q_PROPERTY(QColor secondColor MEMBER m_secondColor NOTIFY changed FINAL)
    Q_PROPERTY(QColor gridColor MEMBER m_gridColor NOTIFY changed FINAL)
    Q_PROPERTY(qreal maximum MEMBER m_top NOTIFY changed FINAL)
    Q_PROPERTY(qreal minimumTop MEMBER m_floor NOTIFY changed FINAL)
    Q_PROPERTY(qreal scaleTop READ scaleTop NOTIFY changed FINAL)
public:
    explicit Graph(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
    qreal scaleTop() const;
Q_SIGNALS:
    void changed();
private:
    void series(QPainter *painter, const QList<qreal> &values, const QColor &color, qreal top);
    QList<qreal> m_values, m_second;
    QColor m_color, m_secondColor, m_gridColor;
    qreal m_top = 0, m_floor = 1;
};

// A ring that is filled clockwise from the top; `value` is 0 to 1.
class Ring : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(qreal value MEMBER m_value NOTIFY changed FINAL)
    Q_PROPERTY(qreal thickness MEMBER m_thickness NOTIFY changed FINAL)
    Q_PROPERTY(QColor color MEMBER m_color NOTIFY changed FINAL)
    Q_PROPERTY(QColor trackColor MEMBER m_track NOTIFY changed FINAL)
public:
    explicit Ring(QQuickItem *parent = nullptr);
    void paint(QPainter *painter) override;
Q_SIGNALS:
    void changed();
private:
    qreal m_value = 0, m_thickness = 12;
    QColor m_color, m_track;
};
