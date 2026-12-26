#pragma once

#include <QByteArray>
#include <QHash>
#include <QString>
#include <QStringList>

#include <expected>
#include <functional>

// Flatpak, limited to applications from Flathub for the whole computer. Every
// function blocks, so call them off the main thread. Flatpak checks Flathub's
// signature on all of it; a source without that check is refused.
namespace Flathub
{
struct Installed {
    QString id;
    QString version;
    quint64 size = 0;
};

enum class Action {
    Install,
    Update,
    Remove,
};

// Errors are messages for the person, in their language.
using Result = std::expected<void, QString>;
using Progress = std::function<void(double)>;

QList<Installed> installed();
std::expected<QStringList, QString> updates();

// Downloads the list of applications when there is none or it is a day old.
// The value says whether it downloaded one.
std::expected<bool, QString> refreshCatalogue();

struct Offer {
    QByteArray metadata;
    quint64 download = 0;
    quint64 size = 0;
};
// Permissions and sizes of the version that an installation would bring.
std::expected<Offer, QString> offer(const QString &id);

// `progress` is called with 0 to 1 from the calling thread.
Result run(Action action, const QString &id, const Progress &progress);
}
