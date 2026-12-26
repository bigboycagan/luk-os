#pragma once

#include <optional>

// One reading of the first NVIDIA GPU through NVML, the library behind
// nvidia-smi. It is loaded when first needed, because a computer without the
// driver is a normal case.
struct NvidiaReading {
    double usage = 0;
    int temperature = 0;
    double memoryUsed = 0;
    double memoryTotal = 0;
};

// Takes up to a second when the driver has to start, so call it off the main
// thread. The driver is released again each time: a held one never sleeps.
std::optional<NvidiaReading> readNvidia();
