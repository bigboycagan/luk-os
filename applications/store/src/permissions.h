#pragma once

#include <QByteArray>
#include <QString>
#include <QVariantList>

// What an application may do outside its sandbox, from its Flatpak metadata.
// Each entry has a `kind`, a `broad` flag for access that reaches the person's
// files or the rest of the system, and `detail` where the kind needs one.
// Broad entries come first.
QVariantList permissions(const QByteArray &metadata);
