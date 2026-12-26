#include "sensors.h"

#include <QDir>
#include <QFile>
#include <QStorageInfo>
#include <QSysInfo>
#include <QThreadPool>

using namespace Qt::StringLiterals;

namespace
{
QByteArray read(const QString &path)
{
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
}

struct Gpu {
    QString path;
    QByteArray vendor;
    QByteArray device;
};

// Display controllers have PCI class 0x03.
QList<Gpu> gpus()
{
    QList<Gpu> found;
    const QDir devices(u"/sys/bus/pci/devices"_s);
    for (const QString &name : devices.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString path = devices.filePath(name);
        if (read(path + "/class"_L1).startsWith("0x03")) {
            found.append({path, read(path + "/vendor"_L1).trimmed().mid(2), read(path + "/device"_L1).trimmed().mid(2)});
        }
    }
    return found;
}
}

Sensors::Sensors(QObject *parent)
    : QObject(parent)
{
    const QDir monitors(u"/sys/class/hwmon"_s);
    for (const QString &name : monitors.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QByteArray driver = read(monitors.filePath(name) + "/name"_L1).trimmed();
        if (driver == "coretemp" || driver == "k10temp") {
            m_cpuSensor = monitors.filePath(name) + "/temp1_input"_L1;
        }
    }
    for (const Gpu &gpu : gpus()) {
        if (gpu.vendor == "10de") {
            m_nvidiaDevice = gpu.path;
        }
    }

    m_timer.setInterval(2000);
    connect(&m_timer, &QTimer::timeout, this, &Sensors::update);
    connect(this, &Sensors::activeChanged, this, [this] {
        if (m_active) {
            m_cpuTimes = Readings::cpuTimes(read(u"/proc/stat"_s));
            m_timer.start();
            // The processor's load needs two readings some time apart.
            QTimer::singleShot(300, this, &Sensors::update);
        } else {
            m_timer.stop();
        }
    });
}

QString Sensors::system() const
{
    return QSysInfo::prettyProductName();
}

QString Sensors::kernel() const
{
    return QSysInfo::kernelVersion();
}

QString Sensors::computer() const
{
    const QString dmi = u"/sys/class/dmi/id/"_s;
    const QString vendor = QString::fromUtf8(read(dmi + "sys_vendor"_L1).trimmed());
    // Lenovo puts the sold name in the version and a type number in the name.
    const bool lenovo = vendor.compare("LENOVO"_L1, Qt::CaseInsensitive) == 0;
    const QString name = QString::fromUtf8(read(dmi + (lenovo ? "product_version"_L1 : "product_name"_L1)).trimmed());
    return (lenovo ? "Lenovo "_L1 + name : vendor + u' ' + name).trimmed();
}

QString Sensors::processor() const
{
    return Readings::field(read(u"/proc/cpuinfo"_s), "model name", ':');
}

QStringList Sensors::graphics() const
{
    const QByteArray ids = read(u"/usr/share/hwdata/pci.ids"_s);
    QStringList names;
    for (const Gpu &gpu : gpus()) {
        const QString maker = gpu.vendor == "10de" ? u"NVIDIA "_s : gpu.vendor == "8086" ? u"Intel "_s : gpu.vendor == "1002" ? u"AMD "_s : QString();
        const QString name = Readings::pciName(ids, gpu.vendor, gpu.device);
        names.append(maker + (name.isEmpty() ? QString::fromLatin1(gpu.vendor + ':' + gpu.device) : name));
    }
    return names;
}

void Sensors::update()
{
    if (!m_active) {
        return;
    }
    const Readings::CpuTimes now = Readings::cpuTimes(read(u"/proc/stat"_s));
    m_cpuUsage = Readings::usage(m_cpuTimes, now);
    m_cpuTimes = now;
    m_cpuTemperature = m_cpuSensor.isEmpty() ? 0 : read(m_cpuSensor).trimmed().toInt() / 1000;

    const QHash<QByteArray, qint64> memory = Readings::memory(read(u"/proc/meminfo"_s));
    m_memoryTotal = double(memory.value("MemTotal"));
    m_memoryUsed = m_memoryTotal - double(memory.value("MemAvailable"));

    // The read-only system part always looks full; files live under /var.
    const QStorageInfo storage(u"/var"_s);
    m_storageTotal = double(storage.bytesTotal());
    m_storageUsed = double(storage.bytesTotal() - storage.bytesAvailable());

    updateGpu();
    Q_EMIT updated();
}

void Sensors::updateGpu()
{
    if (m_nvidiaDevice.isEmpty() || !QFile::exists(m_nvidiaDevice)) {
        m_gpuState = Missing;
        return;
    }
    // Asking the driver wakes the GPU; asking the kernel does not.
    if (read(m_nvidiaDevice + "/power/runtime_status"_L1).trimmed() == "suspended") {
        m_gpuState = Asleep;
        return;
    }
    if (m_readingGpu) {
        return;
    }
    m_readingGpu = true;
    QThreadPool::globalInstance()->start([this] {
        const std::optional<NvidiaReading> reading = readNvidia();
        QMetaObject::invokeMethod(this, [this, reading] {
            m_readingGpu = false;
            m_gpuState = reading ? Awake : Silent;
            m_gpu = reading.value_or(NvidiaReading{});
            Q_EMIT updated();
        });
    });
}
