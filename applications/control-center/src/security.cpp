#include "security.h"

#include "readings.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QFile>
#include <QProcess>
#include <QStorageInfo>

using namespace Qt::StringLiterals;

namespace
{
// The last byte of the file: 1 is on, 0 is off.
Security::State flag(const QString &path, char on)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return Security::Unknown;
    }
    const QByteArray content = file.readAll().trimmed();
    return content.isEmpty() ? Security::Off : content.back() == on ? Security::On : Security::Off;
}
}

Security::Security(QObject *parent)
    : QObject(parent)
    , m_secureBoot(flag(u"/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"_s, '\1'))
    , m_accessControl(flag(u"/sys/fs/selinux/enforce"_s, '1'))
{
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process](int code) {
        process->deleteLater();
        if (code == 0) {
            m_encryption = Readings::encrypted(process->readAllStandardOutput()) ? On : Off;
            Q_EMIT changed();
        }
    });
    const QString device = QString::fromLocal8Bit(QStorageInfo(u"/var"_s).device());
    process->start(u"lsblk"_s, {u"--json"_s, u"--inverse"_s, u"--output"_s, u"TYPE"_s, device});

    const QDBusMessage call = QDBusMessage::createMethodCall(
        u"org.fedoraproject.FirewallD1"_s, u"/org/fedoraproject/FirewallD1"_s, u"org.fedoraproject.FirewallD1"_s, u"getDefaultZone"_s);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *watcher) {
        watcher->deleteLater();
        const QDBusPendingReply<QString> zone = *watcher;
        m_firewall = zone.isValid() && zone.value() != "trusted"_L1 ? On : Off;
        Q_EMIT changed();
    });
}
