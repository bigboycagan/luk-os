#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setDesktopFileName(u"org.lukos.controlcenter"_s);
    QGuiApplication::setWindowIcon(QIcon::fromTheme(u"luk-os-logo"_s));
    KLocalizedString::setApplicationDomain("lukos-control-center");
    QGuiApplication::setApplicationDisplayName(i18n("Control Center"));

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addPositionalArgument(u"page"_s, i18n("Page to open: overview, performance, gaming, updates or security"), u"[page]"_s);
    parser.process(app);

    QQuickStyle::setStyle(u"Basic"_s);

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    if (!parser.positionalArguments().isEmpty()) {
        engine.setInitialProperties({{u"openPage"_s, parser.positionalArguments().first()}});
    }
    engine.loadFromModule("org.lukos.controlcenter", "Main");
    return app.exec();
}
