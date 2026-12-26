#include "installer.h"

#include "names.h"

#include <KLocalizedString>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QTimeZone>

using namespace Qt::StringLiterals;

namespace
{
const QString helper = u"/usr/lib/lukos-installer/install.py"_s;

QVariantMap failure(const QString &details)
{
    return {{u"error"_s, u"system"_s}, {u"details"_s, details}};
}
}

QStringList Installer::timeZones() const
{
    QStringList result;
    for (const QByteArray &id : QTimeZone::availableTimeZoneIds()) {
        // The others are old names and offsets.
        if (id.contains('/') && !id.startsWith("Etc/")) {
            result << QString::fromLatin1(id);
        }
    }
    return result;
}

void Installer::findDisks()
{
    if (m_looking) {
        return;
    }
    m_looking = true;
    Q_EMIT disksChanged();

    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process] {
        m_disks = QJsonDocument::fromJson(process->readAllStandardOutput()).object().value("disks"_L1).toArray().toVariantList();
        m_looking = false;
        process->deleteLater();
        Q_EMIT disksChanged();
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            m_looking = false;
            process->deleteLater();
            Q_EMIT disksChanged();
        }
    });
    process->start(u"pkexec"_s, {helper, u"--list"_s});
}

void Installer::install(const QVariantMap &choices)
{
    run({}, QJsonDocument(QJsonObject::fromVariantMap(choices)).toJson());
}

void Installer::prepareSecureBoot()
{
    run({u"--secure-boot"_s}, {});
}

void Installer::run(const QStringList &arguments, const QByteArray &input)
{
    if (m_running) {
        return;
    }
    m_running = true;
    m_preparedOnly = !arguments.isEmpty();
    m_received = 0;
    m_size = 0;
    m_step.clear();
    clearError();

    auto *process = new QProcess(this);
    connect(process, &QProcess::readyReadStandardOutput, this, [this, process] { read(process); });
    connect(process, &QProcess::finished, this, [this, process] {
        read(process);
        if (m_step != "done"_L1 && m_error.isEmpty()) {
            take(failure(QString::fromUtf8(process->readAllStandardError())));
        }
        m_running = false;
        process->deleteLater();
        Q_EMIT progressChanged();
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            take(failure(process->errorString()));
            m_running = false;
            process->deleteLater();
            Q_EMIT progressChanged();
        }
    });
    process->start(u"pkexec"_s, QStringList{helper} + arguments);
    // Through a pipe, because arguments are visible to every program.
    process->write(input);
    process->closeWriteChannel();
}

void Installer::read(QProcess *process)
{
    while (process->canReadLine()) {
        take(QJsonDocument::fromJson(process->readLine()).object().toVariantMap());
    }
}

void Installer::take(const QVariantMap &message)
{
    if (message.contains(u"error"_s)) {
        m_error = message.value(u"error"_s).toString();
        m_details = message.value(u"details"_s).toString();
    } else {
        m_step = message.value(u"step"_s).toString();
        m_received = message.value(u"received"_s).toDouble();
        m_size = message.value(u"size"_s).toDouble();
        m_secureBootCode = message.value(u"secureBootCode"_s).toString();
    }
    Q_EMIT progressChanged();
}

void Installer::clearError()
{
    m_error.clear();
    m_details.clear();
    Q_EMIT progressChanged();
}

void Installer::restart()
{
    QProcess::startDetached(u"systemctl"_s, {u"reboot"_s});
}

QString Installer::userNameFor(const QString &personName) const
{
    return suggestUserName(personName);
}

QString Installer::formatSize(double bytes) const
{
    return QLocale().formattedDataSize(qint64(bytes), 1, QLocale::DataSizeTraditionalFormat);
}

void Installer::useLanguage(const QString &language)
{
    QLocale::setDefault(QLocale(language.section(u'.', 0, 0)));
    KLocalizedString::setLanguages({language.section(u'_', 0, 0)});
}

void Installer::useKeyboard(const QString &keyboard)
{
    const QString file = u"kxkbrc"_s;
    const auto write = [&](const QString &key, const QString &value) {
        QProcess::execute(u"kwriteconfig6"_s, {u"--file"_s, file, u"--group"_s, u"Layout"_s, u"--key"_s, key, value});
    };
    write(u"LayoutList"_s, keyboard.section(u'-', 0, 0));
    write(u"VariantList"_s, keyboard.section(u'-', 1));
    write(u"Use"_s, u"true"_s);
    QDBusConnection::sessionBus().send(QDBusMessage::createSignal(u"/Layouts"_s, u"org.kde.keyboard"_s, u"reloadConfig"_s));
}
