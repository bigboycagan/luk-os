#include "permissions.h"

#include <QStringList>
#include <QVariantMap>

#include <glib.h>

#include <algorithm>
#include <memory>

using namespace Qt::StringLiterals;

namespace
{
QStringList values(GKeyFile *file, const char *key)
{
    gsize count = 0;
    const std::unique_ptr<gchar *, decltype(&g_strfreev)> list(g_key_file_get_string_list(file, "Context", key, &count, nullptr), g_strfreev);
    QStringList result;
    for (gsize i = 0; i < count; ++i) {
        const QString value = QString::fromUtf8(list.get()[i]);
        // "!x11" takes a permission away.
        if (!value.startsWith(u'!')) {
            result.append(value);
        }
    }
    return result;
}

bool policy(GKeyFile *file, const char *group, const char *name)
{
    const std::unique_ptr<gchar, decltype(&g_free)> value(g_key_file_get_string(file, group, name, nullptr), g_free);
    return value && (g_str_equal(value.get(), "talk") || g_str_equal(value.get(), "own"));
}
}

QVariantList permissions(const QByteArray &metadata)
{
    const std::unique_ptr<GKeyFile, decltype(&g_key_file_unref)> file(g_key_file_new(), g_key_file_unref);
    if (!g_key_file_load_from_data(file.get(), metadata.constData(), gsize(metadata.size()), G_KEY_FILE_NONE, nullptr)) {
        return {};
    }

    QVariantList result;
    const auto add = [&result](const QString &kind, bool broad, const QString &detail = {}) {
        result.append(QVariantMap{{u"kind"_s, kind}, {u"broad"_s, broad}, {u"detail"_s, detail}});
    };

    // Can start any program outside the sandbox, so nothing else holds it.
    if (policy(file.get(), "Session Bus Policy", "org.freedesktop.Flatpak")) {
        add(u"escape"_s, true);
    }

    QStringList folders;
    bool all = false;
    bool home = false;
    bool readOnly = true;
    for (const QString &entry : values(file.get(), "filesystems")) {
        const bool onlyRead = entry.endsWith(":ro"_L1);
        const QString path = entry.section(u':', 0, 0);
        if (path == "host"_L1 || path == "/"_L1) {
            all = true;
            readOnly = readOnly && onlyRead;
        } else if (path == "home"_L1 || path == "~"_L1) {
            home = true;
            readOnly = readOnly && onlyRead;
        } else if (!path.startsWith("xdg-run"_L1) && !path.startsWith("/run"_L1)) {
            folders.append(path);
        }
    }
    if (all || home) {
        add(all ? u"all-files"_s : u"home-files"_s, true, readOnly ? u"read"_s : QString());
    }

    const QStringList sockets = values(file.get(), "sockets");
    if (sockets.contains("session-bus"_L1) || sockets.contains("system-bus"_L1)) {
        add(u"bus"_s, true);
    }
    const QStringList devices = values(file.get(), "devices");
    if (devices.contains("all"_L1)) {
        add(u"all-devices"_s, true);
    }
    // Every X11 window can read the keys typed into every other one.
    if (sockets.contains("x11"_L1) && !sockets.contains("fallback-x11"_L1)) {
        add(u"x11"_s, false);
    }
    if (!folders.isEmpty() && !all) {
        add(u"folders"_s, false, folders.join(", "_L1));
    }
    if (values(file.get(), "shared").contains("network"_L1)) {
        add(u"network"_s, false);
    }
    if (sockets.contains("pulseaudio"_L1)) {
        add(u"sound"_s, false);
    }
    if (devices.contains("input"_L1) && !devices.contains("all"_L1)) {
        add(u"controllers"_s, false);
    }
    return result;
}
