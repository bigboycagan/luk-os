#include "names.h"

using namespace Qt::StringLiterals;

QString suggestUserName(const QString &personName)
{
    const QString first = personName.trimmed().section(u' ', 0, 0);
    QString result;
    // Splitting accents off leaves the plain letter in front of them.
    for (const QChar c : first.normalized(QString::NormalizationForm_D)) {
        const QChar letter = c == u'ı' || c == u'İ' ? u'i' : c.toLower();
        if ((letter >= u'a' && letter <= u'z') || (!result.isEmpty() && letter >= u'0' && letter <= u'9')) {
            result += letter;
        }
    }
    return result.left(31);
}
