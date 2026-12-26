#pragma once

#include <QObject>
#include <QProcess>
#include <QStringList>
#include <QVariantMap>
#include <qqmlregistration.h>

// Runs lukos-developer, one job after the other.
class Developer : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QStringList installed MEMBER m_installed NOTIFY installedChanged)
    // Name → what is happening: "waiting", "editor", "language", "extension" or "remove".
    Q_PROPERTY(QVariantMap work MEMBER m_work NOTIFY workChanged)
    // Code of the last error, or empty.
    Q_PROPERTY(QString problem MEMBER m_problem NOTIFY problemChanged)

public:
    explicit Developer(QObject *parent = nullptr);
    ~Developer() override;

    Q_INVOKABLE void install(const QString &name) { add(QStringLiteral("install"), name); }
    Q_INVOKABLE void remove(const QString &name) { add(QStringLiteral("remove"), name); }
    Q_INVOKABLE void open(const QString &name);
    Q_INVOKABLE void dismissProblem() { setProblem({}); }

Q_SIGNALS:
    void installedChanged();
    void workChanged();
    void problemChanged();

private:
    void add(const QString &action, const QString &name);
    void startNext();
    void readLines();
    void finish(bool succeeded);
    void readInstalled();
    void setProblem(const QString &problem);

    QString m_program;
    QProcess m_process;
    // Action and name; the first one is running.
    QList<QStringList> m_jobs;
    QStringList m_installed;
    QVariantMap m_work;
    QString m_problem;
};
