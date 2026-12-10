// Nuke Screenshot: the windows a Wayland compositor lets us capture. MIT.
#pragma once
#include <QList>
#include <QString>

struct Toplevel {
    QString id;      // what `grim -T` takes
    QString title;
    QString appId;
};

// Asks the compositor once, over its own connection. `capturable` is false
// when it cannot list windows or cannot capture a single one (both protocols
// are needed: ext-foreign-toplevel-list-v1 and the toplevel source of
// ext-image-capture-source-v1; labwc 0.20 has them).
QList<Toplevel> listToplevels(bool *capturable);
