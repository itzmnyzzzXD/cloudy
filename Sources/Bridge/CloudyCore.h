#ifndef CLOUDY_CORE_H
#define CLOUDY_CORE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct CloudyDelta {
    double dx;
    double dy;
} CloudyDelta;

CloudyDelta cloudy_transform_delta(double dx, double dy, double sensitivity, double acceleration);
double cloudy_normalize_scroll(double delta, int32_t inverted);
uint32_t cloudy_core_abi_version(void);

#ifdef __cplusplus
}
#endif

#endif
