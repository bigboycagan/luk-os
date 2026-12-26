#include "catalogue.h"

#include <AppStreamQt/bundle.h>
#include <AppStreamQt/component-box.h>
#include <AppStreamQt/developer.h>
#include <AppStreamQt/image.h>
#include <AppStreamQt/launchable.h>
#include <AppStreamQt/screenshot.h>
#include <QFile>
#include <QUrl>

#include <algorithm>
#include <optional>
#include <utility>

using namespace Qt::StringLiterals;

namespace
{
const QString Folder = u"/var/lib/flatpak/appstream/flathub/x86_64/active"_s;

std::optional<AppStream::Component> find(const AppStream::Pool *pool, const QString &id)
{
    // Older entries carry the name of their desktop file as the identifier.
    for (const QString &name : {id, id + ".desktop"_L1}) {
        const QList<AppStream::Component> found = pool->componentsById(name).toList();
        if (!found.isEmpty()) {
            return found.first();
        }
    }
    return std::nullopt;
}

// "app/org.example.App/x86_64/stable" → "org.example.App"
QString application(const AppStream::Component &component)
{
    return component.bundle(AppStream::Bundle::KindFlatpak).id().section(u'/', 1, 1);
}
}

Catalogue::Catalogue(QObject *parent)
    : QObject(parent)
{
}

void Catalogue::load()
{
    // AppStream reports to a pool that is loading, so it must not be replaced.
    if (m_next) {
        m_loadAgain = true;
        return;
    }
    m_next = std::make_unique<AppStream::Pool>();
    // Only Flathub: not Fedora's packages, nor other Flatpak sources.
    m_next->setLoadStdDataLocations(false);
    m_next->setFlags(AppStream::Pool::FlagNone);
    m_next->resetExtraDataLocations();
    m_next->addExtraDataLocation(Folder, AppStream::Metadata::FormatStyleCatalog);
    connect(m_next.get(), &AppStream::Pool::loadFinished, this, [this] {
        m_pool = std::move(m_next);
        m_loaded = !m_pool->isEmpty();
        Q_EMIT loaded();
        if (std::exchange(m_loadAgain, false)) {
            load();
        }
    }, Qt::QueuedConnection);
    m_next->loadAsync();
}

QVariantMap Catalogue::describe(const AppStream::Component &component) const
{
    const QString id = application(component);
    if (id.isEmpty() || component.kind() != AppStream::Component::KindDesktopApp) {
        return {};
    }
    QString icon;
    for (const QString &name : {id, component.id()}) {
        const QString path = Folder + "/icons/128x128/"_L1 + name + ".png"_L1;
        if (QFile::exists(path)) {
            icon = QUrl::fromLocalFile(path).toString();
            break;
        }
    }
    return {
        {u"id"_s, id},
        {u"name"_s, component.name()},
        {u"summary"_s, component.summary()},
        {u"icon"_s, icon},
        // Flathub checked that the developer of the application publishes it.
        {u"verified"_s, component.customValue(u"flathub::verification::verified"_s) == "true"_L1},
    };
}

QVariantList Catalogue::search(const QString &text) const
{
    QList<AppStream::Component> found = m_loaded ? m_pool->search(text).toList() : QList<AppStream::Component>();
    const auto rank = [&text](const AppStream::Component &component) {
        const QString name = component.name();
        const uint bonus = name.compare(text, Qt::CaseInsensitive) == 0 ? 20000 : name.startsWith(text, Qt::CaseInsensitive) ? 10000 : 0;
        return component.sortScore() + bonus;
    };
    std::ranges::stable_sort(found, std::ranges::greater(), rank);
    QVariantList result;
    for (const AppStream::Component &component : std::as_const(found)) {
        if (const QVariantMap entry = describe(component); !entry.isEmpty()) {
            result.append(entry);
        }
        if (result.size() == 60) {
            break;
        }
    }
    return result;
}

QVariantList Catalogue::category(const QString &name) const
{
    QVariantList result;
    if (!m_loaded) {
        return result;
    }
    for (const AppStream::Component &component : m_pool->componentsByCategories({name}).toList()) {
        if (const QVariantMap entry = describe(component); !entry.isEmpty()) {
            result.append(entry);
        }
    }
    std::ranges::sort(result, [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(u"name"_s).toString().localeAwareCompare(b.toMap().value(u"name"_s).toString()) < 0;
    });
    return result;
}

QVariantMap Catalogue::summary(const QString &id) const
{
    const auto component = m_loaded ? find(m_pool.get(), id) : std::nullopt;
    return component ? describe(*component) : QVariantMap();
}

QVariantMap Catalogue::details(const QString &id) const
{
    const auto component = m_loaded ? find(m_pool.get(), id) : std::nullopt;
    QVariantMap entry = component ? describe(*component) : QVariantMap();
    if (entry.isEmpty()) {
        return entry;
    }
    QStringList pictures;
    for (const AppStream::Screenshot &screenshot : component->screenshotsAll()) {
        QUrl best;
        int width = 0;
        for (const AppStream::Image &image : screenshot.images()) {
            if (int(image.width()) > width && image.width() <= 1300) {
                width = int(image.width());
                best = image.url();
            }
        }
        if (best.scheme() == "https"_L1) {
            pictures.append(best.toString());
        }
    }
    entry.insert(u"description"_s, component->description());
    entry.insert(u"pictures"_s, pictures);
    entry.insert(u"developer"_s, component->developer().name());
    entry.insert(u"license"_s, component->projectLicense());
    entry.insert(u"openSource"_s, component->isFloss());
    entry.insert(u"homepage"_s, component->url(AppStream::Component::UrlKindHomepage).toString());
    return entry;
}
