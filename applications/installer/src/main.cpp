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
    QGuiApplication::setDesktopFileName(u"org.lukos.installer"_s);
    QGuiApplication::setWindowIcon(QIcon::fromTheme(u"luk-os-logo"_s));
    KLocalizedString::setApplicationDomain("lukos-installer");

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.process(app);

    QQuickStyle::setStyle(u"Basic"_s);

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("org.lukos.installer", "Main");
    return app.exec();
}
