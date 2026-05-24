#ifndef CORE_INCLUDE_H
#define CORE_INCLUDE_H

// Libhook headers
#include "../libhook/Il2cpp.h"
#include "../libhook/MerO.h"
#include "../libhook/MonoString.h"
#include "../libhook/fishhook.h"
#include "../libhook/hook.h"
#include "../libhook/mahoa.h"

// Define oxorany as ENCRYPT macro for string obfuscation
#define oxorany(x) ENCRYPT(x)
#define nssoxorany(x) NSSENCRYPT(x)

#include "../public/MemoryWR.h"

__attribute__((constructor))
static void initCore() {
    dispatch_async(dispatch_get_main_queue(), ^{
        CheatHandle();
    });
}

#endif // CORE_INCLUDE_H
