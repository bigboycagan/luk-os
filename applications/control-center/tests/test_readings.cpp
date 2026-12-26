#include "../src/readings.h"

#include <QTest>

using namespace Qt::StringLiterals;

class TestReadings : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void cpuUsage()
    {
        const auto before = Readings::cpuTimes("cpu  100 0 100 700 100 0 0 0 50 0\ncpu0 1 2 3 4\n");
        QCOMPARE(before.busy, 200u);
        QCOMPARE(before.total, 1000u);
        const auto after = Readings::cpuTimes("cpu  150 0 125 750 175 0 0 0 90 0\n");
        QCOMPARE(Readings::usage(before, after), 0.375);
        QCOMPARE(Readings::usage(after, after), 0.0);
    }

    void memory()
    {
        const auto memory = Readings::memory("MemTotal:       32500000 kB\nMemAvailable:   20000000 kB\n");
        QCOMPARE(memory.value("MemTotal"), 32500000LL * 1024);
        QCOMPARE(memory.value("MemAvailable"), 20000000LL * 1024);
    }

    void fields()
    {
        QCOMPARE(Readings::field("processor\t: 0\nmodel name\t: 13th Gen Intel(R) Core(TM) i7-13700H\n", "model name", ':'), u"13th Gen Intel(R) Core(TM) i7-13700H"_s);
        QCOMPARE(Readings::field("NAME=x\nVERSION=\"0.1.0 (45)\"\n", "VERSION", '='), u"0.1.0 (45)"_s);
        QCOMPARE(Readings::field("NAME=x\n", "VERSION", '='), QString());
    }

    void pciNames()
    {
        const QByteArray ids = "# comment\n10de  NVIDIA Corporation\n\t28e0  AD107M [GeForce RTX 4060 Max-Q / Mobile]\n"
                               "\t\t17aa 0001  Something\n\t28e1  AD107M\n8086  Intel Corporation\n\ta7a0  Raptor Lake-P [Iris Xe Graphics]\n";
        QCOMPARE(Readings::pciName(ids, "10de", "28e0"), u"GeForce RTX 4060 Max-Q / Mobile"_s);
        QCOMPARE(Readings::pciName(ids, "10de", "28e1"), u"AD107M"_s);
        QCOMPARE(Readings::pciName(ids, "8086", "a7a0"), u"Iris Xe Graphics"_s);
        QCOMPARE(Readings::pciName(ids, "10de", "a7a0"), QString());
        QCOMPARE(Readings::pciName(ids, "1002", "a7a0"), QString());
    }

    void versions()
    {
        const auto versions = Readings::deployments(R"({"deployments": [
            {"version": "0.2", "timestamp": 1766700000, "booted": false, "staged": true, "container-image-reference-digest": "sha256:b"},
            {"version": "0.1", "timestamp": 1766600000, "booted": true, "staged": false, "container-image-reference-digest": "sha256:a"}]})");
        QVERIFY(versions);
        QCOMPARE(versions->size(), 2);
        QCOMPARE(versions->first().toMap().value(u"version"_s), u"0.2"_s);
        QCOMPARE(versions->first().toMap().value(u"staged"_s), true);
        QCOMPARE(versions->last().toMap().value(u"booted"_s), true);
        QVERIFY(!Readings::deployments("error: no permission"));
        QVERIFY(!Readings::deployments(""));
    }

    void encryption()
    {
        QVERIFY(Readings::encrypted(R"({"blockdevices": [{"type": "crypt", "children": [{"type": "part"}]}]})"));
        QVERIFY(!Readings::encrypted(R"({"blockdevices": [{"type": "part", "children": [{"type": "disk"}]}]})"));
        // One of two mirrored disks is not encrypted.
        QVERIFY(!Readings::encrypted(R"({"blockdevices": [{"type": "raid1", "children": [
            {"type": "crypt", "children": [{"type": "part"}]}, {"type": "part"}]}]})"));
        QVERIFY(!Readings::encrypted("nonsense"));
    }
};

QTEST_GUILESS_MAIN(TestReadings)
#include "test_readings.moc"
