// nuke-svg2png — render an SVG to PNG with Qt's SVG module (build-time helper for
// the Nuke OS branding; not installed). Original work for Nuke OS, MIT.
//
//   nuke-svg2png IN.svg OUT.png WIDTH HEIGHT
//
// The drawing is scaled to WIDTH x HEIGHT (aspect ratio kept, centred, transparent
// margins). Runs on Qt's "offscreen" platform: no display needed.
#include <QGuiApplication>
#include <QImage>
#include <QPainter>
#include <QSvgRenderer>
#include <cstdio>
#include <cstdlib>

int main(int argc, char **argv)
{
    if (argc != 5) {
        std::fprintf(stderr, "usage: %s IN.svg OUT.png WIDTH HEIGHT\n", argv[0]);
        return 1;
    }
    qputenv("QT_QPA_PLATFORM", "offscreen");
    QGuiApplication app(argc, argv);
    QSvgRenderer svg(QString::fromLocal8Bit(argv[1]));
    if (!svg.isValid()) {
        std::fprintf(stderr, "nuke-svg2png: cannot load %s\n", argv[1]);
        return 2;
    }
    const int w = std::atoi(argv[3]), h = std::atoi(argv[4]);
    QImage img(w, h, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing);
    p.setRenderHint(QPainter::SmoothPixmapTransform);
    QSizeF s = svg.defaultSize();
    s.scale(w, h, Qt::KeepAspectRatio);
    svg.render(&p, QRectF((w - s.width()) / 2, (h - s.height()) / 2, s.width(), s.height()));
    p.end();
    if (!img.save(QString::fromLocal8Bit(argv[2]), "PNG")) {
        std::fprintf(stderr, "nuke-svg2png: cannot write %s\n", argv[2]);
        return 3;
    }
    return 0;
}
