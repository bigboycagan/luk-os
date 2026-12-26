#pragma once

#include <AppStreamQt/pool.h>
#include <QObject>
#include <QVariantMap>

#include <memory>

// Names, descriptions and pictures of the applications on Flathub, from the
// copy that Flatpak keeps on this computer.
class Catalogue : public QObject
{
    Q_OBJECT

public:
    explicit Catalogue(QObject *parent = nullptr);

    void load();
    bool isLoaded() const { return m_loaded; }
    bool isLoading() const { return m_next != nullptr; }

    QVariantList search(const QString &text) const;
    QVariantList category(const QString &name) const;
    // A summary, or an empty map for an unknown application.
    QVariantMap summary(const QString &id) const;
    // The summary plus everything that its own page shows.
    QVariantMap details(const QString &id) const;

Q_SIGNALS:
    void loaded();

private:
    QVariantMap describe(const AppStream::Component &component) const;

    std::unique_ptr<AppStream::Pool> m_pool;
    std::unique_ptr<AppStream::Pool> m_next;
    bool m_loaded = false;
    bool m_loadAgain = false;
};
