#include "updates.h"

#include "readings.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QProcess>

using namespace Qt::StringLiterals;

namespace
{
const QString Systemd = u"org.freedesktop.systemd1"_s;
const QString Properties = u"org.freedesktop.DBus.Properties"_s;
// The object path of uupd.service and uupd.timer: "." is written as _2e.
const QString UpdateService = u"/org/freedesktop/systemd1/unit/uupd_2eservice"_s;
const QString UpdateTimer = u"/org/freedesktop/systemd1/unit/uupd_2etimer"_s;

template<typename Handler>
void getAll(QObject *receiver, const QString &path, const QString &interface, Handler handler)
{
    QDBusMessage call = QDBusMessage::createMethodCall(Systemd, path, Properties, u"GetAll"_s);
    call << interface;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call), receiver);
    QObject::connect(watcher, &QDBusPendingCallWatcher::finished, receiver, [handler](QDBusPendingCallWatcher *watcher) {
        watcher->deleteLater();
        const QDBusPendingReply<QVariantMap> reply = *watcher;
        if (reply.isValid()) {
            handler(reply.value());
        }
    });
}
}

Updates::Updates(QObject *parent)
    : QObject(parent)
{
    QDBusConnection bus = QDBusConnection::systemBus();
    // systemd only announces changes after somebody has subscribed.
    bus.asyncCall(QDBusMessage::createMethodCall(Systemd, u"/org/freedesktop/systemd1"_s, u"org.freedesktop.systemd1.Manager"_s, u"Subscribe"_s));
    bus.connect(Systemd, UpdateService, Properties, u"PropertiesChanged"_s, this, SLOT(refreshService()));
    getAll(this, UpdateTimer, u"org.freedesktop.systemd1.Unit"_s, [this](const QVariantMap &unit) {
        m_automatic = unit.value(u"ActiveState"_s) == "active"_L1;
        Q_EMIT changed();
    });
    refreshService();
    refreshVersions();
}

void Updates::refreshService()
{
    getAll(this, UpdateService, u"org.freedesktop.systemd1.Unit"_s, [this](const QVariantMap &unit) {
        const bool updating = unit.value(u"ActiveState"_s) == "activating"_L1;
        const bool finished = m_updating && !updating;
        m_updating = updating;
        Q_EMIT changed();
        if (finished) {
            refreshVersions();
        }
    });
    getAll(this, UpdateService, u"org.freedesktop.systemd1.Service"_s, [this](const QVariantMap &service) {
        const qint64 ended = service.value(u"ExecMainExitTimestamp"_s).toLongLong() / 1000;
        m_lastRun = ended > 0 ? QDateTime::fromMSecsSinceEpoch(ended) : QDateTime();
        m_lastRunFailed = service.value(u"Result"_s) != "success"_L1;
        Q_EMIT changed();
    });
}

void Updates::refreshVersions()
{
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process] {
        process->deleteLater();
        const auto versions = Readings::deployments(process->readAllStandardOutput());
        m_readable = versions.has_value();
        m_versions = versions.value_or(QVariantList());
        m_switching = false;
        Q_EMIT changed();
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            process->deleteLater();
            m_readable = false;
            m_switching = false;
            Q_EMIT changed();
        }
    });
    process->start(u"rpm-ostree"_s, {u"status"_s, u"--json"_s});
}

void Updates::update()
{
    m_problem.clear();
    m_updating = true;
    Q_EMIT changed();
    QDBusMessage call = QDBusMessage::createMethodCall(Systemd, u"/org/freedesktop/systemd1"_s, u"org.freedesktop.systemd1.Manager"_s, u"StartUnit"_s);
    call << u"uupd.service"_s << u"replace"_s;
    call.setInteractiveAuthorizationAllowed(true);
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *watcher) {
        watcher->deleteLater();
        const QDBusPendingReply<QDBusObjectPath> reply = *watcher;
        if (reply.isError()) {
            m_updating = false;
            m_problem = reply.error().message();
            Q_EMIT changed();
        }
    });
}

void Updates::switchVersion()
{
    m_problem.clear();
    m_switching = true;
    Q_EMIT changed();
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process](int code) {
        process->deleteLater();
        if (code != 0) {
            m_problem = QString::fromUtf8(process->readAllStandardError()).trimmed();
        }
        refreshVersions();
    });
    process->start(u"rpm-ostree"_s, {u"rollback"_s});
}

void Updates::restart()
{
    QDBusConnection::sessionBus().asyncCall(
        QDBusMessage::createMethodCall(u"org.kde.LogoutPrompt"_s, u"/LogoutPrompt"_s, u"org.kde.LogoutPrompt"_s, u"promptReboot"_s));
}
