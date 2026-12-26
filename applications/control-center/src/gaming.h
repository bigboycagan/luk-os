#pragma once

#include <QObject>
#include <QStringList>
#include <qqmlregistration.h>

class Gaming : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    // MangoHud for every Vulkan game, through a file of its own in the
    // person's home folder. It counts from the next sign-in.
    Q_PROPERTY(bool overlay READ overlay WRITE setOverlay NOTIFY overlayChanged)
    // Whether the running session was started with the overlay on.
    Q_PROPERTY(bool overlayNow READ overlayNow CONSTANT)
    Q_PROPERTY(QStringList protonVersions READ protonVersions CONSTANT)
    Q_PROPERTY(bool hasNvidia READ hasNvidia CONSTANT)

public:
    explicit Gaming(QObject *parent = nullptr);

    bool overlay() const;
    void setOverlay(bool on);
    bool overlayNow() const;
    QStringList protonVersions() const;
    bool hasNvidia() const;

    // Name of the first of these applications that is installed, or nothing.
    Q_INVOKABLE static QString installed(const QStringList &desktopFiles);
    Q_INVOKABLE static void open(const QString &desktopFile);
    Q_INVOKABLE static void showInStore(const QString &application);
    Q_INVOKABLE static void copy(const QString &text);

Q_SIGNALS:
    void overlayChanged();

private:
    QString m_overlayFile;
};
