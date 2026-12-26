#include "flathub.h"

#include <KLocalizedString>

#include <flatpak.h>

#include <memory>

using namespace Qt::StringLiterals;

namespace
{
constexpr char Source[] = "flathub";
constexpr char Branch[] = "stable";

struct Unref {
    void operator()(void *object) const { g_object_unref(object); }
};
template<typename Type>
using Object = std::unique_ptr<Type, Unref>;

struct Error {
    GError *error = nullptr;
    ~Error() { g_clear_error(&error); }
    std::unexpected<QString> text() const
    {
        if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_HOST_NOT_FOUND) || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_NETWORK_UNREACHABLE)
            || g_error_matches(error, G_RESOLVER_ERROR, G_RESOLVER_ERROR_TEMPORARY_FAILURE) || g_error_matches(error, G_RESOLVER_ERROR, G_RESOLVER_ERROR_NOT_FOUND)) {
            return std::unexpected(i18n("There is no connection to Flathub. Check the internet connection."));
        }
        return std::unexpected(error ? QString::fromUtf8(error->message) : i18n("Something went wrong."));
    }
};

using Installation = Object<FlatpakInstallation>;

std::expected<Installation, QString> open()
{
    Error error;
    Installation installation(flatpak_installation_new_system(nullptr, &error.error));
    if (!installation) {
        return error.text();
    }
    const Object<FlatpakRemote> remote(flatpak_installation_get_remote_by_name(installation.get(), Source, nullptr, &error.error));
    if (!remote) {
        return error.text();
    }
    if (!flatpak_remote_get_gpg_verify(remote.get())) {
        return std::unexpected(i18n("Flathub's signature check is turned off on this computer, so nothing is installed from it."));
    }
    return installation;
}

QByteArray reference(const QString &id)
{
    return QByteArray("app/") + id.toUtf8() + '/' + flatpak_get_default_arch() + '/' + Branch;
}

QStringList names(GPtrArray *references)
{
    QStringList result;
    for (guint i = 0; i < references->len; ++i) {
        result.append(QString::fromUtf8(flatpak_ref_get_name(FLATPAK_REF(references->pdata[i]))));
    }
    return result;
}

// Progress over all parts of a transaction: the application and its runtime.
struct Watch {
    const Flathub::Progress &report;
    int finished = 0;
    int total = 1;

    static void changed(FlatpakTransactionProgress *progress, gpointer data)
    {
        const auto *watch = static_cast<Watch *>(data);
        watch->report((watch->finished + flatpak_transaction_progress_get_progress(progress) / 100.0) / watch->total);
    }
    static gboolean ready(FlatpakTransaction *transaction, gpointer data)
    {
        GList *operations = flatpak_transaction_get_operations(transaction);
        static_cast<Watch *>(data)->total = std::max(1, int(g_list_length(operations)));
        g_list_free_full(operations, g_object_unref);
        return true;
    }
    static void started(FlatpakTransaction *, FlatpakTransactionOperation *, FlatpakTransactionProgress *progress, gpointer data)
    {
        flatpak_transaction_progress_set_update_frequency(progress, 200);
        g_signal_connect(progress, "changed", G_CALLBACK(changed), data);
    }
    static void done(FlatpakTransaction *, FlatpakTransactionOperation *, const char *, FlatpakTransactionResult, gpointer data)
    {
        ++static_cast<Watch *>(data)->finished;
    }
};
}

namespace Flathub
{
QList<Installed> installed()
{
    const auto installation = open();
    if (!installation) {
        return {};
    }
    const std::unique_ptr<GPtrArray, decltype(&g_ptr_array_unref)> references(
        flatpak_installation_list_installed_refs_by_kind(installation->get(), FLATPAK_REF_KIND_APP, nullptr, nullptr), g_ptr_array_unref);
    QList<Installed> result;
    for (guint i = 0; references && i < references->len; ++i) {
        auto *reference = static_cast<FlatpakInstalledRef *>(references->pdata[i]);
        if (g_strcmp0(flatpak_installed_ref_get_origin(reference), Source) == 0) {
            result.append({QString::fromUtf8(flatpak_ref_get_name(FLATPAK_REF(reference))),
                           QString::fromUtf8(flatpak_installed_ref_get_appdata_version(reference)),
                           flatpak_installed_ref_get_installed_size(reference)});
        }
    }
    return result;
}

std::expected<QStringList, QString> updates()
{
    const auto installation = open();
    if (!installation) {
        return std::unexpected(installation.error());
    }
    Error error;
    const std::unique_ptr<GPtrArray, decltype(&g_ptr_array_unref)> references(
        flatpak_installation_list_installed_refs_for_update(installation->get(), nullptr, &error.error), g_ptr_array_unref);
    if (!references) {
        return error.text();
    }
    return names(references.get());
}

std::expected<bool, QString> refreshCatalogue()
{
    const auto installation = open();
    if (!installation) {
        return std::unexpected(installation.error());
    }
    Error error;
    const Object<FlatpakRemote> remote(flatpak_installation_get_remote_by_name(installation->get(), Source, nullptr, &error.error));
    const Object<GFile> stamp(flatpak_remote_get_appstream_timestamp(remote.get(), nullptr));
    const Object<GFileInfo> info(g_file_query_info(stamp.get(), G_FILE_ATTRIBUTE_TIME_MODIFIED, G_FILE_QUERY_INFO_NONE, nullptr, nullptr));
    if (info) {
        const auto modified = gint64(g_file_info_get_attribute_uint64(info.get(), G_FILE_ATTRIBUTE_TIME_MODIFIED));
        if (g_get_real_time() / G_USEC_PER_SEC - modified < 24 * 60 * 60) {
            return false;
        }
    }
    // Flatpak does not say whether the list changed when its helper stores it,
    // which is what happens for everyone but root.
    if (!flatpak_installation_update_appstream_sync(installation->get(), Source, nullptr, nullptr, nullptr, &error.error)) {
        return error.text();
    }
    return true;
}

std::expected<Offer, QString> offer(const QString &id)
{
    const auto installation = open();
    if (!installation) {
        return std::unexpected(installation.error());
    }
    Error error;
    const Object<FlatpakRemoteRef> reference(flatpak_installation_fetch_remote_ref_sync(
        installation->get(), Source, FLATPAK_REF_KIND_APP, id.toUtf8().constData(), nullptr, Branch, nullptr, &error.error));
    if (!reference) {
        return error.text();
    }
    GBytes *metadata = flatpak_remote_ref_get_metadata(reference.get());
    gsize length = 0;
    const auto *data = static_cast<const char *>(g_bytes_get_data(metadata, &length));
    return Offer{QByteArray(data, qsizetype(length)),
                 flatpak_remote_ref_get_download_size(reference.get()),
                 flatpak_remote_ref_get_installed_size(reference.get())};
}

Result run(Action action, const QString &id, const Progress &progress)
{
    const auto installation = open();
    if (!installation) {
        return std::unexpected(installation.error());
    }
    Error error;
    const Object<FlatpakTransaction> transaction(flatpak_transaction_new_for_installation(installation->get(), nullptr, &error.error));
    if (!transaction) {
        return error.text();
    }

    // Requests to add another source stay unanswered, which refuses them.
    Watch watch{progress};
    g_signal_connect(transaction.get(), "ready", G_CALLBACK(Watch::ready), &watch);
    g_signal_connect(transaction.get(), "new-operation", G_CALLBACK(Watch::started), &watch);
    g_signal_connect(transaction.get(), "operation-done", G_CALLBACK(Watch::done), &watch);

    const QByteArray name = reference(id);
    gboolean added = false;
    switch (action) {
    case Action::Install:
        added = flatpak_transaction_add_install(transaction.get(), Source, name.constData(), nullptr, &error.error);
        break;
    case Action::Update:
        added = flatpak_transaction_add_update(transaction.get(), name.constData(), nullptr, nullptr, &error.error);
        break;
    case Action::Remove:
        added = flatpak_transaction_add_uninstall(transaction.get(), name.constData(), &error.error);
        break;
    }
    if (!added || !flatpak_transaction_run(transaction.get(), nullptr, &error.error)) {
        return error.text();
    }
    return {};
}
}
