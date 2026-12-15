#ifndef SROutputMeter_h
#define SROutputMeter_h

#include <stdbool.h>
#include <stdint.h>

// Process-local only. The control thread enables and drains the meter. The
// render thread publishes peaks without retaining any audio samples.
typedef struct SROutputMeter SROutputMeter;

SROutputMeter* _Nullable SROutputMeterCreate(void);
void SROutputMeterDestroy(SROutputMeter* _Nullable meter);
void SROutputMeterSetEnabled(SROutputMeter* _Nullable meter, bool enabled);
float SROutputMeterTakePeak(SROutputMeter* _Nullable meter);
void SROutputMeterMeasureStereo(
    SROutputMeter* _Nullable meter, const float* _Nonnull samples, uint32_t frameCount
);

#endif
