#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QUrl>

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setDesktopFileName(u"org.lukos.store"_s);
    QGuiApplication::setWindowIcon(QIcon::fromTheme(u"plasmadiscover"_s));
    KLocalizedString::setApplicationDomain("lukos-store");
    QGuiApplication::setApplicationDisplayName(i18n("Store"));

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addPositionalArgument(u"application"_s, i18n("Application to show, such as appstream:org.videolan.VLC"), u"[application]"_s);
    parser.process(app);

    QQuickStyle::setStyle(u"Basic"_s);

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    if (!parser.positionalArguments().isEmpty()) {
        // appstream:name and appstream://name are both in use.
        QString name = parser.positionalArguments().first();
        name.remove(0, name.startsWith("appstream:"_L1) ? 10 : 0);
        while (name.startsWith(u'/')) {
            name.remove(0, 1);
        }
        engine.setInitialProperties({{u"application"_s, name.section(u'?', 0, 0)}});
    }
    engine.loadFromModule("org.lukos.store", "Main");
    return app.exec();
}
