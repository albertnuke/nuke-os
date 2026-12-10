// Nuke Welcome: the getting-started guide as sections to lay out. MIT.
#pragma once
#include <QString>
#include <QVariantList>

// Splits Markdown at its "## " headings: {title, text, rows}. `text` is the
// section's Markdown without its tables; `rows` are {keys, action} from its
// two-column tables. What stands before the first heading is {title: ""}.
QVariantList readGuide(const QString &markdown);
