#pragma once

#include "nvidia.h"
#include "readings.h"

#include <QObject>
#include <QStringList>
#include <QTimer>
#include <qqmlregistration.h>

// What the computer is made of, and how busy it is while `active` is true.
class Sensors : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString system READ system CONSTANT)
    Q_PROPERTY(QString kernel READ kernel CONSTANT)
    Q_PROPERTY(QString computer READ computer CONSTANT)
    Q_PROPERTY(QString processor READ processor CONSTANT)
    Q_PROPERTY(QStringList graphics READ graphics CONSTANT)

    Q_PROPERTY(bool active MEMBER m_active NOTIFY activeChanged)
    Q_PROPERTY(double cpuUsage MEMBER m_cpuUsage NOTIFY updated)
    // Zero when the computer has no such sensor.
    Q_PROPERTY(int cpuTemperature MEMBER m_cpuTemperature NOTIFY updated)
    Q_PROPERTY(double memoryUsed MEMBER m_memoryUsed NOTIFY updated)
    Q_PROPERTY(double memoryTotal MEMBER m_memoryTotal NOTIFY updated)
    Q_PROPERTY(double storageUsed MEMBER m_storageUsed NOTIFY updated)
    Q_PROPERTY(double storageTotal MEMBER m_storageTotal NOTIFY updated)

    Q_PROPERTY(GpuState gpuState MEMBER m_gpuState NOTIFY updated)
    Q_PROPERTY(double gpuUsage READ gpuUsage NOTIFY updated)
    Q_PROPERTY(int gpuTemperature READ gpuTemperature NOTIFY updated)
    Q_PROPERTY(double gpuMemoryUsed READ gpuMemoryUsed NOTIFY updated)
    Q_PROPERTY(double gpuMemoryTotal READ gpuMemoryTotal NOTIFY updated)

public:
    enum GpuState {
        Missing,
        // Turned off by the kernel to save power, so it is left alone.
        Asleep,
        Awake,
        // Present, but the driver gives no readings.
        Silent,
    };
    Q_ENUM(GpuState)

    explicit Sensors(QObject *parent = nullptr);

    QString system() const;
    QString kernel() const;
    QString computer() const;
    QString processor() const;
    QStringList graphics() const;

    double gpuUsage() const { return m_gpu.usage; }
    int gpuTemperature() const { return m_gpu.temperature; }
    double gpuMemoryUsed() const { return m_gpu.memoryUsed; }
    double gpuMemoryTotal() const { return m_gpu.memoryTotal; }

Q_SIGNALS:
    void activeChanged();
    void updated();

private:
    void update();
    void updateGpu();

    QTimer m_timer;
    bool m_active = false;
    Readings::CpuTimes m_cpuTimes;
    QString m_cpuSensor;
    QString m_nvidiaDevice;
    double m_cpuUsage = 0;
    int m_cpuTemperature = 0;
    double m_memoryUsed = 0;
    double m_memoryTotal = 0;
    double m_storageUsed = 0;
    double m_storageTotal = 0;
    GpuState m_gpuState = Missing;
    NvidiaReading m_gpu;
    bool m_readingGpu = false;
};
