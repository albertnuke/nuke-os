// Nuke Notes: the first line as a title, and marks on what was searched. MIT.
#pragma once
#include <QColor>
#include <QQuickTextDocument>
#include <QSyntaxHighlighter>
#include <QtQml/qqmlregistration.h>

class NoteHighlighter : public QSyntaxHighlighter
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QQuickTextDocument *target READ target WRITE setTarget NOTIFY changed FINAL)
    Q_PROPERTY(QString search MEMBER m_search NOTIFY changed FINAL)
    Q_PROPERTY(QColor mark MEMBER m_mark NOTIFY changed FINAL)
    Q_PROPERTY(int titleSize MEMBER m_titleSize NOTIFY changed FINAL)
public:
    explicit NoteHighlighter(QObject *parent = nullptr);
    QQuickTextDocument *target() const { return m_target; }
    void setTarget(QQuickTextDocument *target);
Q_SIGNALS:
    void changed();
protected:
    void highlightBlock(const QString &text) override;
private:
    QQuickTextDocument *m_target = nullptr;
    QString m_search;
    QColor m_mark;
    int m_titleSize = 24;
};
