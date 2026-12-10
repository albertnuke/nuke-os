// Nuke Welcome: the getting-started guide as sections to lay out. MIT.
#include "guide.h"
#include <QStringList>

QVariantList readGuide(const QString &markdown)
{
    QVariantList sections;
    QString title, text;
    QVariantList rows;
    const auto flush = [&] {
        if (!text.trimmed().isEmpty() || !rows.isEmpty())
            sections.append(QVariantMap{{QStringLiteral("title"), title},
                                        {QStringLiteral("text"), text.trimmed()},
                                        {QStringLiteral("rows"), rows}});
        text.clear();
        rows.clear();
    };
    const QStringList lines = markdown.split(QLatin1Char('\n'));
    for (qsizetype i = 0; i < lines.size(); ++i) {
        const QString &line = lines.at(i);
        if (line.startsWith(QLatin1String("## "))) {
            flush();
            title = line.mid(3).trimmed();
        } else if (line.startsWith(QLatin1String("# "))) {
            continue;   // the window has its own title
        } else if (line.startsWith(QLatin1Char('|'))) {
            // The line above |---|---| is the table's head.
            if (line.startsWith(QLatin1String("|---")))
                continue;
            const bool tableHead = lines.value(i + 1).startsWith(QLatin1String("|---"));
            const QStringList cells = line.split(QLatin1Char('|'));
            if (!tableHead && cells.size() >= 4)
                rows.append(QVariantMap{{QStringLiteral("keys"), cells.at(1).trimmed()},
                                        {QStringLiteral("action"), cells.at(2).trimmed()}});
        } else {
            text += line + QLatin1Char('\n');
        }
    }
    flush();
    return sections;
}
