#pragma once

#include <QDateTime>
#include <QObject>
#include <QVariantList>
#include <qqmlregistration.h>

// The installed versions of the system. The work is done by services that the
// base system already has, each with its own permission rules: uupd updates the
// system and applications, rpm-ostree returns to the previous version.
class Updates : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    // See Readings::deployments().
    Q_PROPERTY(QVariantList versions MEMBER m_versions NOTIFY changed)
    Q_PROPERTY(bool readable MEMBER m_readable NOTIFY changed)
    Q_PROPERTY(bool updating MEMBER m_updating NOTIFY changed)
    Q_PROPERTY(bool switching MEMBER m_switching NOTIFY changed)
    // End of the last update run since the computer started; invalid if none.
    Q_PROPERTY(QDateTime lastRun MEMBER m_lastRun NOTIFY changed)
    Q_PROPERTY(bool lastRunFailed MEMBER m_lastRunFailed NOTIFY changed)
    Q_PROPERTY(bool automatic MEMBER m_automatic NOTIFY changed)
    // Text from the system when a request was refused or did not work.
    Q_PROPERTY(QString problem MEMBER m_problem NOTIFY changed)

public:
    explicit Updates(QObject *parent = nullptr);

    Q_INVOKABLE void update();
    // Swaps the version that starts next; calling it again swaps back.
    Q_INVOKABLE void switchVersion();
    // Shows the desktop's own restart question.
    Q_INVOKABLE void restart();

Q_SIGNALS:
    void changed();

private Q_SLOTS:
    void refreshService();

private:
    void refreshVersions();

    QVariantList m_versions;
    bool m_readable = true;
    bool m_updating = false;
    bool m_switching = false;
    QDateTime m_lastRun;
    bool m_lastRunFailed = false;
    bool m_automatic = false;
    QString m_problem;
};
