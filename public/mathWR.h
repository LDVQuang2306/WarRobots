
#import <Foundation/Foundation.h>
#import <math.h>

static inline float WRClampSpeed(float v) {
    if (isnan(v) || isinf(v)) return 150.0f;
    if (v < 10.0f) return 10.0f;
    if (v > 150.0f) return 150.0f;
    return v;
}