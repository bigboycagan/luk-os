#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <QQmlEngine>
#include <QQuickStyle>
#include <QTemporaryDir>
#include <QtQuickTest>

using namespace Qt::StringLiterals;

// Takes the place of pkexec, so that nothing on this computer is changed.
constexpr auto standIn = R"(#!/usr/bin/env bash
if [[ "$2" == --list ]]; then
    echo '{"disks": [{"path": "/dev/full", "model": "Full disk", "size": 500000000000, "windows": false, "installed": false, "free": 0, "usable": false},
        {"path": "/dev/test", "model": "Test disk", "size": 500000000000, "windows": true, "installed": false, "free": 200000000000, "usable": true}]}' | tr -d '\n'
    exit
fi
cat >"$(dirname "$0")/choices.json"
echo '{"step": "download", "received": 1, "size": 2}'
echo '{"step": "done", "secureBootCode": "12345678"}'
)"_L1;

class Setup : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString received READ received CONSTANT)

public:
    QString received() const { return readAll(m_directory.filePath(u"choices.json"_s)); }

public Q_SLOTS:
    void applicationAvailable()
    {
        KLocalizedString::setApplicationDomain("lukos-installer");
        QQuickStyle::setStyle(u"Basic"_s);
        const QString path = m_directory.filePath(u"pkexec"_s);
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(standIn.data(), standIn.size());
        file.setPermissions(QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
        // Also keeps the keyboard setting out of the home folder.
        qputenv("PATH", m_directory.path().toUtf8() + ':' + qgetenv("PATH"));
        qputenv("XDG_CONFIG_HOME", m_directory.path().toUtf8());
    }

    void qmlEngineAvailable(QQmlEngine *engine)
    {
        KLocalization::setupLocalizedContext(engine);
        qmlRegisterSingletonInstance("org.lukos.test", 1, 0, "Setup", this);
    }

private:
    static QString readAll(const QString &path)
    {
        QFile file(path);
        return file.open(QIODevice::ReadOnly) ? QString::fromUtf8(file.readAll()) : QString();
    }

    QTemporaryDir m_directory;
};

QUICK_TEST_MAIN_WITH_SETUP(wizard, Setup)
#include "test_wizard.moc"
