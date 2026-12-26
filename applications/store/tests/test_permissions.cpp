#include "../src/permissions.h"

#include <QTest>

using namespace Qt::StringLiterals;

class TestPermissions : public QObject
{
    Q_OBJECT

    static QStringList kinds(const QByteArray &metadata, bool broad)
    {
        QStringList result;
        for (const QVariant &entry : permissions(metadata)) {
            if (entry.toMap().value(u"broad"_s).toBool() == broad) {
                result.append(entry.toMap().value(u"kind"_s).toString());
            }
        }
        return result;
    }

private Q_SLOTS:
    void ordinary()
    {
        const QByteArray metadata = "[Application]\nname=org.example.App\n\n[Context]\nshared=network;ipc;\n"
                                    "sockets=x11;wayland;pulseaudio;fallback-x11;\ndevices=dri;\nfilesystems=xdg-download;xdg-run/pipewire-0;\n";
        QCOMPARE(kinds(metadata, true), QStringList());
        QCOMPARE(kinds(metadata, false), QStringList({u"folders"_s, u"network"_s, u"sound"_s}));
    }

    void broad()
    {
        const QByteArray metadata = "[Context]\nsockets=x11;session-bus;\ndevices=all;\nfilesystems=host:ro;xdg-music;\n"
                                    "[Session Bus Policy]\norg.freedesktop.Flatpak=talk\n";
        QCOMPARE(kinds(metadata, true), QStringList({u"escape"_s, u"all-files"_s, u"bus"_s, u"all-devices"_s}));
        QCOMPARE(kinds(metadata, false), QStringList({u"x11"_s}));
        QCOMPARE(permissions(metadata).at(1).toMap().value(u"detail"_s), u"read"_s);
    }

    void takenAway()
    {
        QCOMPARE(kinds("[Context]\nfilesystems=!host;\nshared=!network;\n", true), QStringList());
        QCOMPARE(kinds("[Context]\nfilesystems=!host;\nshared=!network;\n", false), QStringList());
    }

    void home()
    {
        QCOMPARE(kinds("[Context]\nfilesystems=home;\n", true), QStringList({u"home-files"_s}));
        QCOMPARE(permissions("[Context]\nfilesystems=home;\n").first().toMap().value(u"detail"_s), QString());
    }
};

QTEST_GUILESS_MAIN(TestPermissions)
#include "test_permissions.moc"
