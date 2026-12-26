#include "store.h"

#include "permissions.h"

#include <QProcess>

#include <algorithm>

using namespace Qt::StringLiterals;

Store::Store(QObject *parent)
    : QObject(parent)
{
    m_changes.setMaxThreadCount(1);
    m_questions.setMaxThreadCount(1);
    connect(&m_catalogue, &Catalogue::loaded, this, &Store::catalogueChanged);
    connect(&m_catalogue, &Catalogue::loaded, this, &Store::showInstalled);
    m_catalogue.load();
    readInstalled();
    refresh();
}

// The threads report to this object, so they have to end before it does.
Store::~Store()
{
    m_changes.waitForDone();
    m_questions.waitForDone();
}

QVariantList Store::pick(const QStringList &ids) const
{
    QVariantList result;
    for (const QString &id : ids) {
        if (const QVariantMap entry = m_catalogue.summary(id); !entry.isEmpty()) {
            result.append(entry);
        }
    }
    return result;
}

void Store::refresh()
{
    if (m_refreshing) {
        return;
    }
    m_refreshing = true;
    Q_EMIT catalogueChanged();
    m_questions.start([this] {
        const auto changed = Flathub::refreshCatalogue();
        QMetaObject::invokeMethod(this, [this, changed] {
            m_refreshing = false;
            if (!changed) {
                setProblem(changed.error());
            } else if (*changed) {
                m_catalogue.load();
            }
            Q_EMIT catalogueChanged();
        });
    });
    checkUpdates();
}

void Store::checkUpdates()
{
    m_questions.start([this] {
        const auto updates = Flathub::updates();
        if (updates) {
            QMetaObject::invokeMethod(this, [this, updates] {
                m_updates = *updates;
                showInstalled();
            });
        }
    });
}

void Store::readInstalled()
{
    m_questions.start([this] {
        const QList<Flathub::Installed> present = Flathub::installed();
        QMetaObject::invokeMethod(this, [this, present] {
            m_present = present;
            showInstalled();
        });
    });
}

void Store::showInstalled()
{
    m_installed.clear();
    for (const Flathub::Installed &application : std::as_const(m_present)) {
        QVariantMap entry = m_catalogue.summary(application.id);
        if (entry.isEmpty()) {
            entry = {{u"id"_s, application.id}, {u"name"_s, application.id}, {u"summary"_s, QString()}, {u"icon"_s, QString()}, {u"verified"_s, false}};
        }
        entry.insert(u"version"_s, application.version);
        entry.insert(u"size"_s, double(application.size));
        entry.insert(u"update"_s, m_updates.contains(application.id));
        m_installed.append(entry);
    }
    std::ranges::sort(m_installed, [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(u"name"_s).toString().localeAwareCompare(b.toMap().value(u"name"_s).toString()) < 0;
    });
    Q_EMIT installedChanged();
}

void Store::requestOffer(const QString &id)
{
    m_questions.start([this, id] {
        const auto offer = Flathub::offer(id);
        QMetaObject::invokeMethod(this, [this, id, offer] {
            if (offer) {
                Q_EMIT offered(id, permissions(offer->metadata), double(offer->download), double(offer->size));
            } else {
                Q_EMIT offerFailed(id, offer.error());
            }
        });
    });
}

void Store::start(Flathub::Action action, const QString &id)
{
    if (m_work.contains(id)) {
        return;
    }
    setProblem({});
    setWork(id, -1);
    m_changes.start([this, action, id] {
        const Flathub::Result result = Flathub::run(action, id, [this, id](double progress) {
            QMetaObject::invokeMethod(this, [this, id, progress] {
                setWork(id, progress);
            });
        });
        const QList<Flathub::Installed> present = Flathub::installed();
        QMetaObject::invokeMethod(this, [this, id, result, present] {
            m_work.remove(id);
            Q_EMIT workChanged();
            m_present = present;
            if (result) {
                m_updates.removeAll(id);
            } else {
                setProblem(result.error());
            }
            showInstalled();
        });
    });
}

void Store::open(const QString &id) const
{
    QProcess::startDetached(u"kstart"_s, {u"--application"_s, id});
}

void Store::setWork(const QString &id, double progress)
{
    m_work.insert(id, progress);
    Q_EMIT workChanged();
}

void Store::dismissProblem()
{
    setProblem({});
}

void Store::setProblem(const QString &problem)
{
    if (m_problem != problem) {
        m_problem = problem;
        Q_EMIT problemChanged();
    }
}
