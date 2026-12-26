#pragma once

#include "catalogue.h"
#include "flathub.h"

#include <QObject>
#include <QThreadPool>
#include <QVariantList>
#include <qqmlregistration.h>

// Everything that the pages show. Work with Flatpak runs on one other thread,
// so requests happen one after the other in the order they were made.
class Store : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool ready READ ready NOTIFY catalogueChanged)
    Q_PROPERTY(bool refreshing READ refreshing NOTIFY catalogueChanged)
    // Summaries with version, size and update added, sorted by name.
    Q_PROPERTY(QVariantList installed MEMBER m_installed NOTIFY installedChanged)
    // Application → progress from 0 to 1, or -1 while it waits.
    Q_PROPERTY(QVariantMap work MEMBER m_work NOTIFY workChanged)
    Q_PROPERTY(QString problem MEMBER m_problem NOTIFY problemChanged)

public:
    explicit Store(QObject *parent = nullptr);
    ~Store() override;

    bool ready() const { return m_catalogue.isLoaded(); }
    bool refreshing() const { return m_refreshing || m_catalogue.isLoading(); }

    Q_INVOKABLE QVariantList search(const QString &text) const { return m_catalogue.search(text); }
    Q_INVOKABLE QVariantList category(const QString &name) const { return m_catalogue.category(name); }
    // Summaries of these applications, without the unknown ones.
    Q_INVOKABLE QVariantList pick(const QStringList &ids) const;
    Q_INVOKABLE QVariantMap details(const QString &id) const { return m_catalogue.details(id); }
    // Answered by offered().
    Q_INVOKABLE void requestOffer(const QString &id);

    Q_INVOKABLE void install(const QString &id) { start(Flathub::Action::Install, id); }
    Q_INVOKABLE void update(const QString &id) { start(Flathub::Action::Update, id); }
    Q_INVOKABLE void remove(const QString &id) { start(Flathub::Action::Remove, id); }
    Q_INVOKABLE void open(const QString &id) const;
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void dismissProblem();

Q_SIGNALS:
    void catalogueChanged();
    void installedChanged();
    void workChanged();
    void problemChanged();
    void offered(const QString &id, const QVariantList &permissions, double download, double size);
    void offerFailed(const QString &id, const QString &reason);

private:
    void start(Flathub::Action action, const QString &id);
    void readInstalled();
    void checkUpdates();
    void showInstalled();
    void setProblem(const QString &problem);
    void setWork(const QString &id, double progress);

    Catalogue m_catalogue;
    QThreadPool m_changes;
    QThreadPool m_questions;
    bool m_refreshing = false;
    QList<Flathub::Installed> m_present;
    QStringList m_updates;
    QVariantList m_installed;
    QVariantMap m_work;
    QString m_problem;
};
