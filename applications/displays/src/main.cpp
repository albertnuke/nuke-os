// Nuke Displays: arrange the monitors of the Nuke OS desktop. MIT.
//
// The desktop runs on labwc, a wlroots compositor, which LXQt's own monitor
// settings (libkscreen) cannot drive. This tool reads and changes the layout
// through the wlr-output-management protocol with wlr-randr, asks before
// keeping a change (reverting after 15 seconds), and saves the kept layout as
// a kanshi profile for exactly the set of connected displays. kanshi (started
// at login by nuke-kanshi) restores it at every login and whenever the same
// displays are connected again.
//
//   nuke-displays                         the settings window
//   nuke-displays --list                  print the current layout
//   nuke-displays --set NAME:KEY=VALUE[,KEY=VALUE...] [--set ...] [--save]
//       change outputs from a script, with the same code as the window
//       (keys: on, off, mode=WxH[@Hz], pos=X,Y, scale=S, transform=T);
//       --save also saves the result as a profile and reloads kanshi.

#include <QtWidgets>
#include <algorithm>
#include <climits>
#include <cmath>
#include <functional>
#include <unistd.h>

struct Mode {
    int w = 0, h = 0;
    double refresh = 0;      // Hz
    bool preferred = false, current = false;
};

struct Output {
    QString name, make, model, serial;
    bool enabled = false;
    QList<Mode> modes;
    int mode = -1;           // index into modes
    QPoint pos;
    QString transform = QStringLiteral("normal");
    double scale = 1.0;

    bool builtIn() const {
        return name.startsWith(QLatin1String("eDP")) || name.startsWith(QLatin1String("LVDS"))
            || name.startsWith(QLatin1String("DSI"));
    }
    bool rotated() const {
        return transform.endsWith(QLatin1String("90")) || transform.endsWith(QLatin1String("270"));
    }
    QSize pixels() const {
        if (mode < 0 || mode >= modes.size()) return QSize(1280, 720);
        const Mode &m = modes[mode];
        return rotated() ? QSize(m.h, m.w) : QSize(m.w, m.h);
    }
    QSize logical() const {
        const QSize p = pixels();
        return QSize(std::max(1, int(std::lround(p.width() / scale))),
                     std::max(1, int(std::lround(p.height() / scale))));
    }
    QRect rect() const { return QRect(pos, logical()); }
    QString title() const {
        if (builtIn()) return QStringLiteral("Built-in display");
        QString t = QStringList{make, model}.join(QLatin1Char(' ')).simplified();
        if (t.isEmpty() || t.contains(QLatin1String("Unknown"), Qt::CaseInsensitive)) t = name;
        return t;
    }
};

// ---------------------------------------------------------------- the backend

static bool runRandr(const QStringList &args, QByteArray *out, QString *error)
{
    QProcess p;
    p.start(QStringLiteral("wlr-randr"), args);
    if (!p.waitForStarted(5000)) {
        *error = QStringLiteral("wlr-randr is not installed.");
        return false;
    }
    p.waitForFinished(20000);
    if (out) *out = p.readAllStandardOutput();
    if (p.exitStatus() != QProcess::NormalExit || p.exitCode() != 0) {
        *error = QString::fromUtf8(p.readAllStandardError()).trimmed();
        if (error->isEmpty()) *error = QStringLiteral("wlr-randr failed.");
        return false;
    }
    return true;
}

static QList<Output> readOutputs(QString *error)
{
    QByteArray json;
    if (!runRandr({QStringLiteral("--json")}, &json, error)) return {};
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(json, &pe);
    if (!doc.isArray()) {
        *error = QStringLiteral("Unexpected answer from wlr-randr: ") + pe.errorString();
        return {};
    }
    QList<Output> outs;
    for (const QJsonValue &v : doc.array()) {
        const QJsonObject o = v.toObject();
        Output out;
        out.name = o.value(QLatin1String("name")).toString();
        out.make = o.value(QLatin1String("make")).toString();
        out.model = o.value(QLatin1String("model")).toString();
        out.serial = o.value(QLatin1String("serial")).toString();
        out.enabled = o.value(QLatin1String("enabled")).toBool();
        for (const QJsonValue &mv : o.value(QLatin1String("modes")).toArray()) {
            const QJsonObject m = mv.toObject();
            out.modes.append({m.value(QLatin1String("width")).toInt(), m.value(QLatin1String("height")).toInt(),
                              m.value(QLatin1String("refresh")).toDouble(),
                              m.value(QLatin1String("preferred")).toBool(), m.value(QLatin1String("current")).toBool()});
        }
        for (int i = 0; i < out.modes.size() && out.mode < 0; ++i)
            if (out.modes[i].current) out.mode = i;
        for (int i = 0; i < out.modes.size() && out.mode < 0; ++i)
            if (out.modes[i].preferred) out.mode = i;
        if (out.mode < 0 && !out.modes.isEmpty()) out.mode = 0;
        const QJsonObject pos = o.value(QLatin1String("position")).toObject();
        out.pos = QPoint(pos.value(QLatin1String("x")).toInt(), pos.value(QLatin1String("y")).toInt());
        const QString t = o.value(QLatin1String("transform")).toString();
        if (!t.isEmpty()) out.transform = t;
        const double s = o.value(QLatin1String("scale")).toDouble();
        if (s > 0) out.scale = s;
        if (!out.name.isEmpty()) outs.append(out);
    }
    if (outs.isEmpty()) *error = QStringLiteral("No displays reported.");
    return outs;
}

static QString modeText(const Mode &m)
{
    return QStringLiteral("%1x%2@%3Hz").arg(m.w).arg(m.h).arg(m.refresh, 0, 'f', 3);
}

// One wlr-randr call for every output: the compositor applies it as one change.
static QStringList randrArgs(const QList<Output> &outs)
{
    QStringList a;
    for (const Output &o : outs) {
        a << QStringLiteral("--output") << o.name;
        if (!o.enabled) { a << QStringLiteral("--off"); continue; }
        a << QStringLiteral("--on");
        if (o.mode >= 0 && o.mode < o.modes.size()) a << QStringLiteral("--mode") << modeText(o.modes[o.mode]);
        a << QStringLiteral("--pos") << QStringLiteral("%1,%2").arg(o.pos.x()).arg(o.pos.y())
          << QStringLiteral("--transform") << o.transform
          << QStringLiteral("--scale") << QString::number(o.scale, 'f', 3);
    }
    return a;
}

static bool applyOutputs(const QList<Output> &outs, QString *error)
{
    return runRandr(randrArgs(outs), nullptr, error);
}

static QString kanshiConfigPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
         + QStringLiteral("/kanshi/config");
}

static QString profileKey(const QList<Output> &outs)
{
    QStringList names;
    for (const Output &o : outs) names << o.name;
    names.sort();
    return names.join(QLatin1Char('+'));
}

// Profiles between our markers are rewritten; anything else in the file
// (a hand-written kanshi configuration) is kept as it is.
static bool saveProfile(const QList<Output> &outs, QString *error)
{
    const QString path = kanshiConfigPath();
    QDir().mkpath(QFileInfo(path).absolutePath());
    QString text;
    QFile in(path);
    if (in.open(QIODevice::ReadOnly)) text = QString::fromUtf8(in.readAll());
    else text = QStringLiteral("# Display layouts saved by Nuke Displays, in kanshi(5) format.\n"
                               "# Profiles between the nuke-displays markers are rewritten by the app;\n"
                               "# anything else in this file is left alone.\n");
    const QString key = profileKey(outs);
    const QString begin = QStringLiteral("# nuke-displays begin ") + key + QLatin1Char('\n');
    const QString end = QStringLiteral("# nuke-displays end ") + key + QLatin1Char('\n');
    const QRegularExpression old(QRegularExpression::escape(begin) + QStringLiteral(".*?")
                                 + QRegularExpression::escape(end),
                                 QRegularExpression::DotMatchesEverythingOption);
    text.remove(old);
    if (!text.endsWith(QLatin1Char('\n'))) text += QLatin1Char('\n');
    QString block = begin + QStringLiteral("profile \"nuke-") + key + QStringLiteral("\" {\n");
    for (const Output &o : outs) {
        if (!o.enabled) {
            block += QStringLiteral("  output \"%1\" disable\n").arg(o.name);
            continue;
        }
        block += QStringLiteral("  output \"%1\" enable").arg(o.name);
        if (o.mode >= 0 && o.mode < o.modes.size()) block += QStringLiteral(" mode ") + modeText(o.modes[o.mode]);
        block += QStringLiteral(" position %1,%2 scale %3 transform %4\n")
                     .arg(o.pos.x()).arg(o.pos.y()).arg(o.scale, 0, 'f', 3).arg(o.transform);
    }
    block += QStringLiteral("}\n") + end;
    text += block;
    QSaveFile f(path);
    if (!f.open(QIODevice::WriteOnly) || f.write(text.toUtf8()) < 0 || !f.commit()) {
        *error = QStringLiteral("Could not write ") + path;
        return false;
    }
    return true;
}

// kanshi reloads its configuration on SIGHUP; start it if it is not running.
static void reloadKanshi()
{
    const int rc = QProcess::execute(QStringLiteral("pkill"),
        {QStringLiteral("-HUP"), QStringLiteral("-U"), QString::number(getuid()), QStringLiteral("-x"), QStringLiteral("kanshi")});
    if (rc != 0) QProcess::startDetached(QStringLiteral("kanshi"), {});
}

// ------------------------------------------------------------- layout helpers

static void normalize(QList<Output> &outs)
{
    int minX = INT_MAX, minY = INT_MAX;
    for (const Output &o : outs)
        if (o.enabled) { minX = std::min(minX, o.pos.x()); minY = std::min(minY, o.pos.y()); }
    if (minX == INT_MAX) return;
    for (Output &o : outs)
        if (o.enabled) o.pos -= QPoint(minX, minY);
}

// Moves output i to touch its nearest neighbour edge to edge, without overlaps.
static void snap(QList<Output> &outs, int i)
{
    const QRect d = outs[i].rect();
    QList<QPoint> candidates;
    for (int j = 0; j < outs.size(); ++j) {
        if (j == i || !outs[j].enabled) continue;
        const QRect o = outs[j].rect();
        const int near = std::max(o.height(), d.height()) / 8;
        int y = std::clamp(d.y(), o.top() - d.height() + 1, o.bottom());
        if (std::abs(y - o.top()) < near) y = o.top();
        if (std::abs(y + d.height() - o.top() - o.height()) < near) y = o.top() + o.height() - d.height();
        candidates << QPoint(o.left() + o.width(), y) << QPoint(o.left() - d.width(), y);
        int x = std::clamp(d.x(), o.left() - d.width() + 1, o.right());
        if (std::abs(x - o.left()) < near) x = o.left();
        if (std::abs(x + d.width() - o.left() - o.width()) < near) x = o.left() + o.width() - d.width();
        candidates << QPoint(x, o.top() + o.height()) << QPoint(x, o.top() - d.height());
    }
    if (candidates.isEmpty()) { outs[i].pos = QPoint(0, 0); return; }
    std::sort(candidates.begin(), candidates.end(), [&](const QPoint &a, const QPoint &b) {
        return (a - d.topLeft()).manhattanLength() < (b - d.topLeft()).manhattanLength();
    });
    for (const QPoint &c : candidates) {
        const QRect r(c, d.size());
        bool overlaps = false;
        for (int j = 0; j < outs.size() && !overlaps; ++j)
            overlaps = j != i && outs[j].enabled && outs[j].rect().intersects(r);
        if (!overlaps) { outs[i].pos = c; return; }
    }
}

// After output i changed size: keep the others attached around it.
static void relayout(QList<Output> &outs, int i)
{
    QList<int> others;
    for (int j = 0; j < outs.size(); ++j)
        if (j != i && outs[j].enabled) others << j;
    const QPoint c = outs[i].rect().center();
    std::sort(others.begin(), others.end(), [&](int a, int b) {
        return (outs[a].rect().center() - c).manhattanLength() < (outs[b].rect().center() - c).manhattanLength();
    });
    for (int j : others) snap(outs, j);
    normalize(outs);
}

// -------------------------------------------------------------- the CLI mode

static int cli(const QStringList &args)
{
    QTextStream out(stdout), err(stderr);
    QString error;
    QList<Output> outs = readOutputs(&error);
    if (outs.isEmpty()) { err << "nuke-displays: " << error << "\n"; return 1; }
    if (args.contains(QLatin1String("--list"))) {
        for (const Output &o : outs) {
            out << o.name << (o.enabled ? " on " : " off ") << o.title();
            if (o.enabled)
                out << " " << o.pixels().width() << "x" << o.pixels().height() << " at " << o.pos.x() << "," << o.pos.y()
                    << " scale " << o.scale << " " << o.transform;
            out << "\n";
        }
        return 0;
    }
    for (int a = 0; a < args.size(); ++a) {
        if (args[a] != QLatin1String("--set") || a + 1 >= args.size()) continue;
        const QString spec = args[++a];
        const QString name = spec.section(QLatin1Char(':'), 0, 0);
        auto it = std::find_if(outs.begin(), outs.end(), [&](const Output &o) { return o.name == name; });
        if (it == outs.end()) { err << "nuke-displays: no output " << name << "\n"; return 2; }
        // Values may contain commas (pos=X,Y): split on commas followed by a key.
        const QStringList kvs = spec.section(QLatin1Char(':'), 1).split(QRegularExpression(QStringLiteral(",(?=[a-z]+(=|$|,))")));
        for (const QString &kv : kvs) {
            const QString k = kv.section(QLatin1Char('='), 0, 0), v = kv.section(QLatin1Char('='), 1);
            if (k == QLatin1String("on")) it->enabled = true;
            else if (k == QLatin1String("off")) it->enabled = false;
            else if (k == QLatin1String("pos")) it->pos = QPoint(v.section(QLatin1Char(','), 0, 0).toInt(), v.section(QLatin1Char(','), 1).toInt());
            else if (k == QLatin1String("scale")) it->scale = v.toDouble();
            else if (k == QLatin1String("transform")) it->transform = v;
            else if (k == QLatin1String("mode")) {
                const int w = v.section(QLatin1Char('x'), 0, 0).toInt();
                const int h = v.section(QLatin1Char('x'), 1).section(QLatin1Char('@'), 0, 0).toInt();
                const double hz = v.section(QLatin1Char('@'), 1).remove(QLatin1String("Hz")).toDouble();
                int best = -1;
                for (int m = 0; m < it->modes.size(); ++m)
                    if (it->modes[m].w == w && it->modes[m].h == h
                        && (best < 0 || std::abs(it->modes[m].refresh - hz) < std::abs(it->modes[best].refresh - hz)))
                        best = m;
                if (best < 0) { err << "nuke-displays: " << name << " has no mode " << v << "\n"; return 2; }
                it->mode = best;
            } else if (!k.isEmpty()) { err << "nuke-displays: unknown key " << k << "\n"; return 2; }
        }
    }
    if (std::none_of(outs.begin(), outs.end(), [](const Output &o) { return o.enabled; })) {
        err << "nuke-displays: refusing to turn every display off\n";
        return 2;
    }
    if (!applyOutputs(outs, &error)) { err << "nuke-displays: " << error << "\n"; return 1; }
    if (args.contains(QLatin1String("--save"))) {
        if (!saveProfile(outs, &error)) { err << "nuke-displays: " << error << "\n"; return 1; }
        reloadKanshi();
        out << "saved profile nuke-" << profileKey(outs) << " in " << kanshiConfigPath() << "\n";
    }
    return 0;
}

// ---------------------------------------------------------------- the window

static const char *STYLE = R"(
#canvas { background: #070B14; border: 1px solid #1B2740; border-radius: 12px; }
#title { font-size: 20pt; font-weight: 600; color: #E6EDF7; }
#hint, #status { color: #94A3B8; }
QPushButton#primary { background: #22D3EE; color: #03060C; border: none; border-radius: 8px;
  padding: 7px 22px; font-weight: 600; }
QPushButton#primary:disabled { background: #164E63; color: #94A3B8; }
)";

class Canvas : public QWidget
{
public:
    QList<Output> *outs = nullptr;
    int selected = 0;
    std::function<void(int)> onSelect;
    std::function<void()> onMoved;

    explicit Canvas(QWidget *parent = nullptr) : QWidget(parent)
    {
        setObjectName(QStringLiteral("canvas"));
        setMinimumHeight(260);
        setAttribute(Qt::WA_StyledBackground);
        setMouseTracking(true);
    }

    // Number shown on each screen: left to right, top to bottom.
    QList<int> order() const
    {
        QList<int> idx;
        for (int i = 0; i < outs->size(); ++i) idx << i;
        std::sort(idx.begin(), idx.end(), [&](int a, int b) {
            const Output &x = (*outs)[a], &y = (*outs)[b];
            if (x.enabled != y.enabled) return x.enabled;
            return x.pos.x() != y.pos.x() ? x.pos.x() < y.pos.x() : x.pos.y() < y.pos.y();
        });
        return idx;
    }
    int number(int i) const { return int(order().indexOf(i)) + 1; }

protected:
    void paintEvent(QPaintEvent *e) override
    {
        QWidget::paintEvent(e);
        if (!outs) return;
        if (drag < 0) fit();
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing);
        for (int i = 0; i < outs->size(); ++i) {
            const Output &o = (*outs)[i];
            if (!o.enabled) continue;
            const QRectF r = map(o.rect()).adjusted(2, 2, -2, -2);
            p.setPen(QPen(i == selected ? QColor(0x22, 0xD3, 0xEE) : QColor(0x2A, 0x3A, 0x5C), i == selected ? 2.5 : 1.2));
            p.setBrush(i == selected ? QColor(0x10, 0x2A, 0x3A) : QColor(0x0E, 0x15, 0x24));
            p.drawRoundedRect(r, 8, 8);
            QFont f = font();
            f.setPointSizeF(std::clamp(r.height() / 5.5, 9.0, 26.0));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(0xE6, 0xED, 0xF7));
            if (r.height() < 72 || r.width() < 110) {      // too small for the details: the number only
                p.drawText(r, Qt::AlignCenter, QString::number(number(i)));
                continue;
            }
            const QRectF top = r.adjusted(8, 6, -8, -r.height() / 2);
            p.drawText(top, Qt::AlignHCenter | Qt::AlignBottom, QString::number(number(i)));
            QFont s = font();
            s.setPointSizeF(std::clamp(r.height() / 11.0, 7.5, 11.0));
            p.setFont(s);
            p.setPen(QColor(0x94, 0xA3, 0xB8));
            const QRectF bottom = r.adjusted(8, r.height() / 2 + 2, -8, -6);
            const QSize px = o.pixels();
            const QString name = QFontMetrics(s).elidedText(o.title(), Qt::ElideRight, int(bottom.width()));
            p.drawText(bottom, Qt::AlignHCenter | Qt::AlignTop,
                       name + QLatin1Char('\n') + QStringLiteral("%1 × %2").arg(px.width()).arg(px.height()));
        }
    }

    void mousePressEvent(QMouseEvent *e) override
    {
        for (int i = int(outs->size()) - 1; i >= 0; --i) {
            if ((*outs)[i].enabled && map((*outs)[i].rect()).contains(e->position())) {
                selected = i;
                drag = i;
                grab = unmap(e->position()) - (*outs)[i].pos;
                if (onSelect) onSelect(i);
                update();
                return;
            }
        }
    }
    void mouseMoveEvent(QMouseEvent *e) override
    {
        if (drag < 0) return;
        (*outs)[drag].pos = unmap(e->position()) - grab;
        update();
    }
    void mouseReleaseEvent(QMouseEvent *) override
    {
        if (drag < 0) return;
        snap(*outs, drag);
        normalize(*outs);
        drag = -1;
        update();
        if (onMoved) onMoved();
    }

private:
    int drag = -1;
    QPoint grab;
    double factor = 0.1;
    QPointF origin;

    // Frozen while dragging, so the picture does not shift under the mouse.
    void fit()
    {
        QRect bounds;
        for (const Output &o : *outs)
            if (o.enabled) bounds = bounds.united(o.rect());
        if (bounds.isEmpty()) bounds = QRect(0, 0, 1920, 1080);
        const double m = 28;
        factor = std::min((width() - 2 * m) / bounds.width(), (height() - 2 * m) / bounds.height());
        factor = std::min(factor, 0.2);
        origin = QPointF((width() - bounds.width() * factor) / 2 - bounds.x() * factor,
                         (height() - bounds.height() * factor) / 2 - bounds.y() * factor);
    }
    QRectF map(const QRect &r) const
    {
        return QRectF(origin.x() + r.x() * factor, origin.y() + r.y() * factor, r.width() * factor, r.height() * factor);
    }
    QPoint unmap(const QPointF &p) const
    {
        return QPoint(int(std::lround((p.x() - origin.x()) / factor)), int(std::lround((p.y() - origin.y()) / factor)));
    }
};

class Window : public QWidget
{
public:
    Window()
    {
        setWindowTitle(QStringLiteral("Displays"));
        setWindowIcon(QIcon::fromTheme(QStringLiteral("preferences-desktop-display")));
        resize(760, 640);
        auto *v = new QVBoxLayout(this);
        v->setContentsMargins(24, 20, 24, 18);
        v->setSpacing(12);
        auto *title = new QLabel(QStringLiteral("Displays"));
        title->setObjectName(QStringLiteral("title"));
        auto *hint = new QLabel(QStringLiteral("Drag the screens to match how they sit on your desk, then click Apply."));
        hint->setObjectName(QStringLiteral("hint"));
        hint->setWordWrap(true);
        v->addWidget(title);
        v->addWidget(hint);

        canvas = new Canvas;
        canvas->outs = &outs;
        canvas->onSelect = [this](int i) { select(i); };
        canvas->onMoved = [this] { changed(); };
        v->addWidget(canvas, 1);

        auto *row = new QHBoxLayout;
        picker = new QComboBox;
        identifyButton = new QPushButton(QStringLiteral("Identify"));
        identifyButton->setToolTip(QStringLiteral("Show each screen's number on the screen itself"));
        row->addWidget(picker, 1);
        row->addWidget(identifyButton);
        v->addLayout(row);

        auto *form = new QFormLayout;
        form->setLabelAlignment(Qt::AlignRight | Qt::AlignVCenter);
        form->setHorizontalSpacing(16);
        enabledBox = new QCheckBox(QStringLiteral("Use this display"));
        resolution = new QComboBox;
        refresh = new QComboBox;
        scaleBox = new QComboBox;
        rotation = new QComboBox;
        for (int s : {100, 125, 150, 175, 200, 250, 300}) scaleBox->addItem(QStringLiteral("%1 %").arg(s), s / 100.0);
        rotation->addItem(QStringLiteral("Normal"), QStringLiteral("normal"));
        rotation->addItem(QStringLiteral("Rotated 90°"), QStringLiteral("90"));
        rotation->addItem(QStringLiteral("Upside down"), QStringLiteral("180"));
        rotation->addItem(QStringLiteral("Rotated 270°"), QStringLiteral("270"));
        form->addRow(QString(), enabledBox);
        form->addRow(QStringLiteral("Resolution"), resolution);
        form->addRow(QStringLiteral("Refresh rate"), refresh);
        form->addRow(QStringLiteral("Scale"), scaleBox);
        form->addRow(QStringLiteral("Rotation"), rotation);
        v->addLayout(form);

        auto *buttons = new QHBoxLayout;
        status = new QLabel;
        status->setObjectName(QStringLiteral("status"));
        status->setWordWrap(true);
        resetButton = new QPushButton(QStringLiteral("Reset"));
        applyButton = new QPushButton(QStringLiteral("Apply"));
        applyButton->setObjectName(QStringLiteral("primary"));
        buttons->addWidget(status, 1);
        buttons->addWidget(resetButton);
        buttons->addWidget(applyButton);
        v->addLayout(buttons);

        connect(picker, &QComboBox::activated, this, [this](int i) { select(picker->itemData(i).toInt()); });
        connect(identifyButton, &QPushButton::clicked, this, [this] { identify(); });
        connect(enabledBox, &QCheckBox::toggled, this, [this](bool on) {
            if (loading) return;
            Output &o = outs[canvas->selected];
            o.enabled = on;
            if (on) {
                int right = 0;
                for (const Output &x : outs)
                    if (&x != &o && x.enabled) right = std::max(right, x.rect().right() + 1);
                o.pos = QPoint(right, 0);
            }
            normalize(outs);
            changed();
        });
        connect(resolution, &QComboBox::activated, this, [this] { fillRefresh(); pickMode(); });
        connect(refresh, &QComboBox::activated, this, [this] { pickMode(); });
        connect(scaleBox, &QComboBox::activated, this, [this] {
            outs[canvas->selected].scale = scaleBox->currentData().toDouble();
            relayout(outs, canvas->selected);
            changed();
        });
        connect(rotation, &QComboBox::activated, this, [this] {
            outs[canvas->selected].transform = rotation->currentData().toString();
            relayout(outs, canvas->selected);
            changed();
        });
        connect(resetButton, &QPushButton::clicked, this, [this] { load(); });
        connect(applyButton, &QPushButton::clicked, this, [this] { apply(); });
        load();
    }

private:
    QList<Output> outs, applied;
    Canvas *canvas;
    QComboBox *picker, *resolution, *refresh, *scaleBox, *rotation;
    QCheckBox *enabledBox;
    QPushButton *identifyButton, *resetButton, *applyButton;
    QLabel *status;
    bool loading = false;

    void load()
    {
        QString error;
        outs = readOutputs(&error);
        applied = outs;
        if (outs.isEmpty()) {
            setEnabled(false);
            status->setText(QStringLiteral("Cannot read the displays: %1\nDisplay settings work in the Nuke OS desktop session.").arg(error));
            return;
        }
        canvas->selected = 0;
        for (int i = 0; i < outs.size(); ++i)
            if (outs[i].enabled) { canvas->selected = i; break; }
        status->setText(outs.size() == 1 ? QStringLiteral("One display is connected.")
                                         : QStringLiteral("%1 displays are connected.").arg(outs.size()));
        refreshPicker();
        select(canvas->selected);
        applyButton->setEnabled(false);
    }

    void refreshPicker()
    {
        picker->clear();
        for (int i : canvas->order()) {
            const Output &o = outs[i];
            picker->addItem(QStringLiteral("%1.  %2  (%3)%4").arg(canvas->number(i)).arg(o.title(), o.name,
                            o.enabled ? QString() : QStringLiteral(", off")), i);
        }
        picker->setCurrentIndex(picker->findData(canvas->selected));
    }

    void select(int i)
    {
        loading = true;
        canvas->selected = i;
        const Output &o = outs[i];
        picker->setCurrentIndex(picker->findData(i));
        enabledBox->setChecked(o.enabled);
        // Turning off the only display that is on would leave nothing to see.
        int on = 0;
        for (const Output &x : outs) on += x.enabled;
        enabledBox->setEnabled(!(o.enabled && on == 1));
        resolution->clear();
        QList<QSize> sizes;
        QSize preferred;
        for (const Mode &m : o.modes) {
            if (!sizes.contains(QSize(m.w, m.h))) sizes << QSize(m.w, m.h);
            if (m.preferred) preferred = QSize(m.w, m.h);
        }
        std::sort(sizes.begin(), sizes.end(), [](const QSize &a, const QSize &b) {
            return a.width() * a.height() > b.width() * b.height();
        });
        for (const QSize &s : sizes)
            resolution->addItem(QStringLiteral("%1 × %2%3").arg(s.width()).arg(s.height())
                                .arg(s == preferred ? QStringLiteral("  (recommended)") : QString()), s);
        if (o.mode >= 0) resolution->setCurrentIndex(resolution->findData(QSize(o.modes[o.mode].w, o.modes[o.mode].h)));
        fillRefresh();
        scaleBox->setCurrentIndex(std::max(0, scaleBox->findData(o.scale)));
        if (scaleBox->findData(o.scale) < 0) {
            scaleBox->addItem(QStringLiteral("%1 %").arg(std::lround(o.scale * 100)), o.scale);
            scaleBox->setCurrentIndex(scaleBox->count() - 1);
        }
        rotation->setCurrentIndex(std::max(0, rotation->findData(o.transform)));
        for (QWidget *w : {static_cast<QWidget *>(resolution), static_cast<QWidget *>(refresh),
                           static_cast<QWidget *>(scaleBox), static_cast<QWidget *>(rotation)})
            w->setEnabled(o.enabled);
        canvas->update();
        loading = false;
    }

    void fillRefresh()
    {
        const Output &o = outs[canvas->selected];
        const QSize s = resolution->currentData().toSize();
        const bool keep = loading;
        loading = true;
        refresh->clear();
        QList<int> idx;
        for (int m = 0; m < o.modes.size(); ++m)
            if (QSize(o.modes[m].w, o.modes[m].h) == s) idx << m;
        std::sort(idx.begin(), idx.end(), [&](int a, int b) { return o.modes[a].refresh > o.modes[b].refresh; });
        for (int m : idx) refresh->addItem(QStringLiteral("%1 Hz").arg(o.modes[m].refresh, 0, 'f', 2), m);
        const int cur = refresh->findData(o.mode);
        refresh->setCurrentIndex(cur >= 0 ? cur : 0);
        loading = keep;
    }

    void pickMode()
    {
        if (loading || refresh->currentIndex() < 0) return;
        outs[canvas->selected].mode = refresh->currentData().toInt();
        relayout(outs, canvas->selected);
        changed();
    }

    void changed()
    {
        refreshPicker();
        select(canvas->selected);
        bool differs = false;
        for (int i = 0; i < outs.size() && !differs; ++i) {
            const Output &a = outs[i], &b = applied[i];
            differs = a.enabled != b.enabled || a.mode != b.mode || a.pos != b.pos
                   || a.transform != b.transform || std::abs(a.scale - b.scale) > 1e-6;
        }
        applyButton->setEnabled(differs);
        status->setText(differs ? QStringLiteral("Not applied yet.") : QString());
    }

    void apply()
    {
        QString error;
        const QList<Output> before = applied;
        if (!applyOutputs(outs, &error)) {
            QMessageBox::warning(this, QStringLiteral("Displays"), QStringLiteral("The displays could not be changed:\n\n") + error);
            return;
        }
        if (confirm()) {
            applied = outs;
            if (saveProfile(outs, &error)) {
                reloadKanshi();
                status->setText(QStringLiteral("Saved. This layout comes back whenever these displays are connected."));
            } else {
                status->setText(QStringLiteral("Applied, but not saved: ") + error);
            }
            applyButton->setEnabled(false);
        } else {
            applyOutputs(before, &error);
            outs = before;
            refreshPicker();
            select(canvas->selected);
            applyButton->setEnabled(false);
            status->setText(QStringLiteral("The previous settings were restored."));
        }
    }

    // Keep the new settings? Anything but "Keep" within 15 seconds reverts, so
    // a mode the screen cannot show never leaves the user without a picture.
    bool confirm()
    {
        QMessageBox box(QMessageBox::Question, QStringLiteral("Displays"), QString(), QMessageBox::NoButton, this);
        QPushButton *keep = box.addButton(QStringLiteral("Keep these settings"), QMessageBox::AcceptRole);
        QPushButton *revert = box.addButton(QStringLiteral("Revert"), QMessageBox::RejectRole);
        box.setDefaultButton(revert);
        box.setEscapeButton(revert);
        int left = 15;
        auto text = [&] {
            box.setText(QStringLiteral("Keep these display settings?\n\nThe previous settings come back in %1 seconds.").arg(left));
        };
        text();
        QTimer tick;
        QObject::connect(&tick, &QTimer::timeout, &box, [&] {
            if (--left <= 0) box.reject();
            else text();
        });
        tick.start(1000);
        box.exec();
        return box.clickedButton() == keep;
    }

    // A full-screen number on every screen for a few seconds.
    void identify()
    {
        for (int i = 0; i < outs.size(); ++i) {
            if (!outs[i].enabled) continue;
            QScreen *screen = nullptr;
            for (QScreen *s : QGuiApplication::screens())
                if (s->name() == outs[i].name) screen = s;
            if (!screen) continue;
            auto *w = new QLabel(QStringLiteral("%1\n%2").arg(canvas->number(i)).arg(outs[i].title()));
            w->setAttribute(Qt::WA_DeleteOnClose);
            w->setAlignment(Qt::AlignCenter);
            w->setStyleSheet(QStringLiteral("background: #070B14; color: #22D3EE; font-size: 64pt; font-weight: 700;"));
            w->setWindowFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint);
            w->setScreen(screen);
            w->setGeometry(screen->geometry());
            w->showFullScreen();
            QTimer::singleShot(2500, w, &QWidget::close);
        }
    }
};

int main(int argc, char **argv)
{
    QStringList args;
    for (int i = 1; i < argc; ++i) args << QString::fromLocal8Bit(argv[i]);
    if (args.contains(QLatin1String("--list")) || args.contains(QLatin1String("--set"))) {
        QCoreApplication app(argc, argv);
        return cli(args);
    }
    if (args.contains(QLatin1String("--help")) || args.contains(QLatin1String("-h"))) {
        QTextStream(stdout) << "usage: nuke-displays [--list | --set NAME:KEY=VALUE[,...] ... [--save]]\n";
        return 0;
    }
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("nuke-displays"));
    QApplication::setApplicationDisplayName(QStringLiteral("Displays"));
    QGuiApplication::setDesktopFileName(QStringLiteral("nuke-displays"));
    app.setStyleSheet(QString::fromLatin1(STYLE));
    Window w;
    w.show();
    return app.exec();
}
