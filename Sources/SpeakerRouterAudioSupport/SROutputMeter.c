#include "SROutputMeter.h"

#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>

_Static_assert(ATOMIC_LLONG_LOCK_FREE == 2, "Audio metering requires lock-free atomics");

// One atomic word keeps a late callback from publishing into a reopened panel.
// The high bits hold a generation and enable flag, the low 32 hold a fixed-point peak.
struct SROutputMeter {
    _Atomic unsigned long long state;
};

#define PEAK_MASK 0xffffffffULL
#define ENABLED (1ULL << 32)
#define NEXT_GENERATION (1ULL << 33)
#define PEAK_SCALE 16777216.0f

SROutputMeter* SROutputMeterCreate(void) {
    SROutputMeter* meter = malloc(sizeof(*meter));
    if(meter) atomic_init(&meter->state, 0);
    return meter;
}

void SROutputMeterDestroy(SROutputMeter* meter) {
    free(meter);
}

void SROutputMeterSetEnabled(SROutputMeter* meter, bool enabled) {
    if(!meter) return;
    unsigned long long state = atomic_load_explicit(&meter->state, memory_order_relaxed);
    unsigned long long generation = (state & ~(PEAK_MASK | ENABLED)) + NEXT_GENERATION;
    atomic_store_explicit(&meter->state, generation | (enabled ? ENABLED : 0), memory_order_relaxed);
}

float SROutputMeterTakePeak(SROutputMeter* meter) {
    if(!meter) return 0;
    unsigned long long state = atomic_fetch_and_explicit(&meter->state, ~PEAK_MASK, memory_order_relaxed);
    return (float)(state & PEAK_MASK) / PEAK_SCALE;
}

void SROutputMeterMeasureStereo(SROutputMeter* meter, const float* samples, uint32_t frameCount) {
    if(!meter) return;
    unsigned long long state = atomic_load_explicit(&meter->state, memory_order_relaxed);
    if(!(state & ENABLED)) return;

    float peak = 0;
    for(size_t i = 0; i < (size_t)frameCount * 2; ++i) {
        peak = fmaxf(peak, fabsf(samples[i]));
    }
    uint32_t level = (uint32_t)(fminf(peak, 1.0f) * PEAK_SCALE);
    if(level == 0) return;

    // A UI read may have cleared the previous peak during the scan. Never
    // wait or spin on the audio thread if a read races the final publication.
    unsigned long long current = atomic_load_explicit(&meter->state, memory_order_relaxed);
    if((current & ~PEAK_MASK) != (state & ~PEAK_MASK) || (current & PEAK_MASK) >= level) return;
    atomic_compare_exchange_strong_explicit(&meter->state, &current, (current & ~PEAK_MASK) | level,
                                           memory_order_relaxed, memory_order_relaxed);
}
