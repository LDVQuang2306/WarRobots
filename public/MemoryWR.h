#ifndef MEMORYWR_H
#define MEMORYWR_H

#include <stdbool.h>

// Screen-space Vector2
typedef struct {
    float x, y;
} ScreenVec2;

// Global variables
extern bool NoCDsk1;
extern bool NoCDsk2;
extern bool NoDuration1Enabled;
extern bool NoDuration2Enabled;
extern float NoDurationValue1;
extern float NoDurationValue2;
extern bool infinity1;
extern bool infinity2;
extern bool EnableSpeed;
extern float SetSpeed;
extern bool EnableTeleport;
extern bool EnableAimbot;
extern bool EnableImmunity;
extern bool EnableRange;
extern bool EnableReloadAccel;
extern float FovRadius;
extern void* offset[50];
extern size_t offsetField[50];


// Debug data structure
#define DEBUG_MAX_BOTS 32
#define TRACE_MAX 64

typedef struct {
    float myHp;
    float myX, myY, myZ;
    int botCount;
    float botHp[DEBUG_MAX_BOTS];
    float botX[DEBUG_MAX_BOTS];
    float botY[DEBUG_MAX_BOTS];
    float botZ[DEBUG_MAX_BOTS];
} DebugData;

// Execution trace ring buffer
typedef struct {
    int head;
    int count;
    char lines[TRACE_MAX][256];
    uintptr_t addrs[TRACE_MAX];
} TraceLog;

extern TraceLog g_traceLog;

// Function declarations
void CheatHandle();
void ToggleHookNoCDsk1(bool enable);
void ToggleHookNoCDsk2(bool enable);
void ToggleHookNoDuration1(bool enable);
void ToggleHookNoDuration2(bool enable);
void ToggleHookRangeMultiplier(bool enable);
void ToggleHookReloadAcceleration(bool enable);
int GetActiveHookCount();
bool IsHookLimitReached();
DebugData GetDebugData();
void AddTrace(const char* tag, const char* detail, uintptr_t addr);
TraceLog GetTraceLog();

#endif // MEMORYWR_H