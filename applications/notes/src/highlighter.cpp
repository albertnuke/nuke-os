// Nuke Notes: the first line as a title, and marks on what was searched. MIT.
#include "highlighter.h"
#include <QTextDocument>

NoteHighlighter::NoteHighlighter(QObject *parent) : QSyntaxHighlighter(parent)
{
    connect(this, &NoteHighlighter::changed, this, &QSyntaxHighlighter::rehighlight);
}

void NoteHighlighter::setTarget(QQuickTextDocument *target)
{
    m_target = target;
    setDocument(target ? target->textDocument() : nullptr);
    Q_EMIT changed();
}

// The state is 1 from the title on.
void NoteHighlighter::highlightBlock(const QString &text)
{
    const bool title = previousBlockState() != 1 && !text.trimmed().isEmpty();
    setCurrentBlockState(title || previousBlockState() == 1 ? 1 : 0);
    QTextCharFormat format;
    if (title) {
        format.setFontWeight(QFont::DemiBold);
        format.setProperty(QTextFormat::FontPixelSize, m_titleSize);
        setFormat(0, int(text.size()), format);
    }
    format.setBackground(m_mark);
    const QStringList words = m_search.simplified().split(QLatin1Char(' '), Qt::SkipEmptyParts);
    for (const QString &word : words) {
        for (qsizetype at = text.indexOf(word, 0, Qt::CaseInsensitive); at >= 0; at = text.indexOf(word, at + word.size(), Qt::CaseInsensitive))
            setFormat(int(at), int(word.size()), format);
    }
}
