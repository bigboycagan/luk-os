#include "gaming.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QStandardPaths>

using namespace Qt::StringLiterals;

Gaming::Gaming(QObject *parent)
    : QObject(parent)
    , m_overlayFile(QStandardPaths::writableLocation(QStandardPaths::ConfigLocation) + "/environment.d/50-lukos-mangohud.conf"_L1)
{
}

bool Gaming::overlay() const
{
    return QFile::exists(m_overlayFile);
}

void Gaming::setOverlay(bool on)
{
    if (on == overlay()) {
        return;
    }
    if (on) {
        QDir().mkpath(m_overlayFile.section(u'/', 0, -2));
        QFile file(m_overlayFile);
        if (file.open(QIODevice::WriteOnly)) {
            file.write("# Written by LUK OS Control Center, which removes it again.\nMANGOHUD=1\n");
        }
    } else {
        QFile::remove(m_overlayFile);
    }
    Q_EMIT overlayChanged();
}

bool Gaming::overlayNow() const
{
    return qEnvironmentVariable("MANGOHUD") == "1"_L1;
}

QStringList Gaming::protonVersions() const
{
    const QString steam = QDir::homePath() + "/.local/share/Steam/"_L1;
    QStringList versions = QDir(steam + "steamapps/common"_L1).entryList({u"Proton*"_s}, QDir::Dirs);
    versions += QDir(steam + "compatibilitytools.d"_L1).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    return versions;
}

bool Gaming::hasNvidia() const
{
    return QFile::exists(u"/proc/driver/nvidia/version"_s);
}

QString Gaming::installed(const QStringList &desktopFiles)
{
    for (const QString &name : desktopFiles) {
        if (!QStandardPaths::locate(QStandardPaths::ApplicationsLocation, name + ".desktop"_L1).isEmpty()) {
            return name;
        }
    }
    return {};
}

void Gaming::open(const QString &desktopFile)
{
    QProcess::startDetached(u"kstart"_s, {u"--application"_s, desktopFile});
}

void Gaming::showInStore(const QString &application)
{
    QProcess::startDetached(u"lukos-store"_s, {application});
}

void Gaming::copy(const QString &text)
{
    QGuiApplication::clipboard()->setText(text);
}
