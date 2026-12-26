#pragma once

#include <QProcess>
#include <QQmlEngine>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

// Runs installer/install.py, which does the work with administrator rights.
class Installer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QVariantList disks READ disks NOTIFY disksChanged)
    Q_PROPERTY(bool looking READ looking NOTIFY disksChanged)
    Q_PROPERTY(bool running READ running NOTIFY progressChanged)
    Q_PROPERTY(QString step READ step NOTIFY progressChanged)
    Q_PROPERTY(double received READ received NOTIFY progressChanged)
    Q_PROPERTY(double size READ size NOTIFY progressChanged)
    // A short code from install.py; empty while all is well.
    Q_PROPERTY(QString error READ error NOTIFY progressChanged)
    Q_PROPERTY(QString details READ details NOTIFY progressChanged)
    Q_PROPERTY(QString secureBootCode READ secureBootCode NOTIFY progressChanged)
    // The disk was not touched; only the Secure Boot code is new.
    Q_PROPERTY(bool preparedOnly READ preparedOnly NOTIFY progressChanged)
    Q_PROPERTY(QStringList timeZones READ timeZones CONSTANT)

public:
    using QObject::QObject;

    QVariantList disks() const { return m_disks; }
    bool looking() const { return m_looking; }
    bool running() const { return m_running; }
    QString step() const { return m_step; }
    double received() const { return m_received; }
    double size() const { return m_size; }
    QString error() const { return m_error; }
    QString details() const { return m_details; }
    QString secureBootCode() const { return m_secureBootCode; }
    bool preparedOnly() const { return m_preparedOnly; }
    QStringList timeZones() const;

    Q_INVOKABLE void findDisks();
    Q_INVOKABLE void install(const QVariantMap &choices);
    Q_INVOKABLE void prepareSecureBoot();
    Q_INVOKABLE void clearError();
    Q_INVOKABLE void restart();
    Q_INVOKABLE QString userNameFor(const QString &personName) const;
    Q_INVOKABLE QString formatSize(double bytes) const;
    // For this window, and for typing passwords as the installed system will read them.
    Q_INVOKABLE void useLanguage(const QString &language);
    Q_INVOKABLE void useKeyboard(const QString &keyboard);

Q_SIGNALS:
    void disksChanged();
    void progressChanged();

private:
    void run(const QStringList &arguments, const QByteArray &input);
    void read(QProcess *process);
    void take(const QVariantMap &message);

    QVariantList m_disks;
    bool m_looking = false;
    bool m_running = false;
    bool m_preparedOnly = false;
    QString m_step;
    double m_received = 0;
    double m_size = 0;
    QString m_error;
    QString m_details;
    QString m_secureBootCode;
};
