#pragma once

#include <QObject>
#include <QString>
#include <qqmlregistration.h>

// Protections of the running system. Everything here is only read.
class Security : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(State secureBoot MEMBER m_secureBoot CONSTANT)
    Q_PROPERTY(State accessControl MEMBER m_accessControl CONSTANT)
    Q_PROPERTY(State encryption MEMBER m_encryption NOTIFY changed)
    Q_PROPERTY(State firewall MEMBER m_firewall NOTIFY changed)

public:
    enum State {
        Unknown,
        On,
        Off,
    };
    Q_ENUM(State)

    explicit Security(QObject *parent = nullptr);

Q_SIGNALS:
    void changed();

private:
    State m_secureBoot = Unknown;
    State m_accessControl = Unknown;
    State m_encryption = Unknown;
    State m_firewall = Unknown;
};
