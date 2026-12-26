#include "readings.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

#include <algorithm>

using namespace Qt::StringLiterals;

namespace Readings
{
CpuTimes cpuTimes(const QByteArray &stat)
{
    const QList<QByteArray> values = stat.left(stat.indexOf('\n')).simplified().split(' ');
    CpuTimes times;
    // user nice system idle iowait irq softirq steal; guest time is already in user.
    for (qsizetype i = 1; i < std::min<qsizetype>(values.size(), 9); ++i) {
        const quint64 value = values[i].toULongLong();
        times.total += value;
        if (i != 4 && i != 5) {
            times.busy += value;
        }
    }
    return times;
}

double usage(const CpuTimes &before, const CpuTimes &after)
{
    if (after.total <= before.total || after.busy < before.busy) {
        return 0;
    }
    return double(after.busy - before.busy) / double(after.total - before.total);
}

QHash<QByteArray, qint64> memory(const QByteArray &meminfo)
{
    QHash<QByteArray, qint64> values;
    for (const QByteArray &line : meminfo.split('\n')) {
        const qsizetype colon = line.indexOf(':');
        if (colon > 0) {
            values.insert(line.left(colon), line.mid(colon + 1).simplified().split(' ').first().toLongLong() * 1024);
        }
    }
    return values;
}

QString field(const QByteArray &text, const QByteArray &key, char separator)
{
    for (const QByteArray &line : text.split('\n')) {
        const qsizetype at = line.indexOf(separator);
        if (at > 0 && line.left(at).trimmed() == key) {
            QByteArray value = line.mid(at + 1).trimmed();
            if (value.size() >= 2 && value.startsWith('"') && value.endsWith('"')) {
                value = value.mid(1, value.size() - 2);
            }
            return QString::fromUtf8(value);
        }
    }
    return {};
}

QString pciName(const QByteArray &ids, const QByteArray &vendor, const QByteArray &device)
{
    qsizetype at = ids.startsWith(vendor + "  ") ? 0 : ids.indexOf('\n' + vendor + "  ") + 1;
    if (at == 0 && !ids.startsWith(vendor + "  ")) {
        return {};
    }
    const QByteArray wanted = '\t' + device + "  ";
    while ((at = ids.indexOf('\n', at)) >= 0 && ++at < ids.size()) {
        if (ids[at] != '\t' && ids[at] != '#') {
            return {};
        }
        if (QByteArrayView(ids).sliced(at).startsWith(wanted)) {
            const qsizetype start = at + wanted.size();
            const qsizetype end = ids.indexOf('\n', start);
            QByteArray name = ids.mid(start, end < 0 ? -1 : end - start);
            // "AD107M [GeForce RTX 4060 Max-Q / Mobile]": the bracket has the sold name.
            const qsizetype open = name.indexOf('[');
            const qsizetype close = name.lastIndexOf(']');
            if (open >= 0 && close > open) {
                name = name.mid(open + 1, close - open - 1);
            }
            return QString::fromUtf8(name);
        }
    }
    return {};
}

std::optional<QVariantList> deployments(const QByteArray &json)
{
    const QJsonValue list = QJsonDocument::fromJson(json).object().value("deployments"_L1);
    if (!list.isArray()) {
        return std::nullopt;
    }
    QVariantList result;
    for (const QJsonValue &value : list.toArray()) {
        const QJsonObject entry = value.toObject();
        result.append(QVariantMap{
            {u"version"_s, entry.value("version"_L1).toString()},
            {u"created"_s, QDateTime::fromSecsSinceEpoch(entry.value("timestamp"_L1).toInteger())},
            {u"booted"_s, entry.value("booted"_L1).toBool()},
            {u"staged"_s, entry.value("staged"_L1).toBool()},
            {u"digest"_s, entry.value("container-image-reference-digest"_L1).toString()},
        });
    }
    return result;
}

static bool onEncryption(const QJsonObject &device)
{
    if (device.value("type"_L1).toString() == "crypt"_L1) {
        return true;
    }
    const QJsonArray below = device.value("children"_L1).toArray();
    return !below.isEmpty() && std::ranges::all_of(below, [](const QJsonValue &child) {
        return onEncryption(child.toObject());
    });
}

bool encrypted(const QByteArray &json)
{
    const QJsonArray devices = QJsonDocument::fromJson(json).object().value("blockdevices"_L1).toArray();
    return !devices.isEmpty() && std::ranges::all_of(devices, [](const QJsonValue &device) {
        return onEncryption(device.toObject());
    });
}
}
