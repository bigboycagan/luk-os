#include "names.h"

#include <QTest>

using namespace Qt::StringLiterals;

class TestNames : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void suggests_data()
    {
        QTest::addColumn<QString>("name");
        QTest::addColumn<QString>("user");
        QTest::newRow("accents") << u"Çağan Yılmaz"_s << u"cagan"_s;
        QTest::newRow("dotless") << u"Işıl"_s << u"isil"_s;
        QTest::newRow("dotted") << u" İpek "_s << u"ipek"_s;
        QTest::newRow("digits") << u"2Ali3"_s << u"ali3"_s;
        QTest::newRow("no letters") << u"李"_s << QString();
    }

    void suggests()
    {
        QFETCH(QString, name);
        QTEST(suggestUserName(name), "user");
    }
};

QTEST_GUILESS_MAIN(TestNames)
#include "test_names.moc"
