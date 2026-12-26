// Parsing of kernel and tool output, kept apart from the interface so that it
// can be tested with recorded text.
#pragma once

#include <QByteArray>
#include <QHash>
#include <QString>
#include <QVariantList>

#include <optional>

namespace Readings
{
struct CpuTimes {
    quint64 busy = 0;
    quint64 total = 0;
};

// First line of /proc/stat.
CpuTimes cpuTimes(const QByteArray &stat);
double usage(const CpuTimes &before, const CpuTimes &after);

// /proc/meminfo in bytes.
QHash<QByteArray, qint64> memory(const QByteArray &meminfo);

// Value of a key in "key: value" or "KEY=value" text.
QString field(const QByteArray &text, const QByteArray &key, char separator);

// Device name in pci.ids; vendor and device are four lower-case hex digits.
QString pciName(const QByteArray &ids, const QByteArray &vendor, const QByteArray &device);

// The system versions in `rpm-ostree status --json`, first the one that starts
// next. Each has version, created, booted, staged and digest.
std::optional<QVariantList> deployments(const QByteArray &json);

// Whether every path from the file system down to a disk passes encryption,
// from `lsblk --json --inverse --output TYPE DEVICE`.
bool encrypted(const QByteArray &json);
}
