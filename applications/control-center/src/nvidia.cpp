#include "nvidia.h"

#include <QLibrary>

using namespace Qt::StringLiterals;

namespace
{
// The parts of nvml.h that are used here; NVIDIA keeps this interface stable.
using Device = struct nvmlDevice_st *;
struct Utilization {
    unsigned int gpu;
    unsigned int memory;
};
struct Memory {
    unsigned long long total;
    unsigned long long free;
    unsigned long long used;
};
constexpr int Success = 0;
constexpr int GpuSensor = 0;
}

std::optional<NvidiaReading> readNvidia()
{
    static QLibrary library(u"nvidia-ml"_s, 1);
    static const auto init = reinterpret_cast<int (*)()>(library.resolve("nvmlInit_v2"));
    static const auto shutdown = reinterpret_cast<int (*)()>(library.resolve("nvmlShutdown"));
    static const auto handle = reinterpret_cast<int (*)(unsigned int, Device *)>(library.resolve("nvmlDeviceGetHandleByIndex_v2"));
    static const auto utilization = reinterpret_cast<int (*)(Device, Utilization *)>(library.resolve("nvmlDeviceGetUtilizationRates"));
    static const auto temperature = reinterpret_cast<int (*)(Device, int, unsigned int *)>(library.resolve("nvmlDeviceGetTemperature"));
    static const auto memory = reinterpret_cast<int (*)(Device, Memory *)>(library.resolve("nvmlDeviceGetMemoryInfo"));
    if (!init || !shutdown || !handle || !utilization || !temperature || !memory || init() != Success) {
        return std::nullopt;
    }

    Device device = nullptr;
    Utilization load{};
    Memory used{};
    unsigned int degrees = 0;
    const bool complete = handle(0, &device) == Success && utilization(device, &load) == Success
        && temperature(device, GpuSensor, &degrees) == Success && memory(device, &used) == Success;
    shutdown();
    if (!complete) {
        return std::nullopt;
    }
    return NvidiaReading{load.gpu / 100.0, int(degrees), double(used.used), double(used.total)};
}
