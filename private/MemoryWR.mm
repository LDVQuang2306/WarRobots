
#include "../core/include.h"
#include "../core/hack/Vector3.h"
#include "../core/hack/Vector2.h"
#import <objc/message.h>
#import <objc/runtime.h>

bool NoCDsk1 = true;
bool NoCDsk2 = true;
bool NoDuration1Enabled = false;
bool NoDuration2Enabled = false;
float NoDurationValue1 = 9999.0f;
float NoDurationValue2 = 9999.0f;
bool infinity1 = false;
bool infinity2 = false;
bool EnableSpeed = false;
float SetSpeed = 10.0f;
bool EnableTeleport = false;
bool EnableAimbot = false;
float FovRadius = 180.0f;
void* offset[50];
size_t offsetField[50];
bool hookaimbot = false;
bool hookRangeMultiplier = false;

struct Matrix4x4 {
    float m[4][4];
    float* operator[](int index) { return m[index]; }
};
struct RaycastHit {
    Vector3 m_Point;
    Vector3 m_Normal;
    uint32_t m_FaceID;
    float m_Distance;
    Vector2 m_UV;
    int m_Collider;
};
static void* (*Actor_get_root)(void*) = nullptr;
static void* (*Mech_get_root)(void*) = nullptr;
static Vector3 (*Transform_get_position)(void*) = nullptr;
static void (*Transform_set_position)(void*, Vector3) = nullptr;
static Vector3 (*Transform_get_lossyScale)(void*) = nullptr;
static float (*HealthController_get_Hp)(void*) = nullptr;
static Il2CppArray<void*>* (*FindObjectsOfType)(void*) = nullptr;
static void* (*_il2cpp_class_get_type)(void*) = nullptr;
static void* (*_il2cpp_type_get_object)(void*) = nullptr;
static Vector3 (*Turret_get_currentDirection)(void*) = nullptr;
static void* (*Component_get_transform)(void*) = nullptr;

static Vector3 customDirection = {0.0f, 0.0f, 0.0f};
static bool hasAimTarget = false;
static size_t ofsTurret_direction;

static void* (*Camera_get_main)() = nullptr;
static Matrix4x4 (*Camera_get_worldToCameraMatrix)(void*) = nullptr;
static Matrix4x4 (*Camera_get_projectionMatrix)(void*) = nullptr;
static void* (*Camera_get_transform)(void*) = nullptr;
static Vector3 (*CameraTransform_get_position)(void*) = nullptr;
static Vector3 (*CameraTransform_get_forward)(void*) = nullptr;

TraceLog g_traceLog = {};

void AddTrace(const char* tag, const char* detail, uintptr_t addr) {
    int idx = (g_traceLog.head + g_traceLog.count) % TRACE_MAX;
    snprintf(g_traceLog.lines[idx], sizeof(g_traceLog.lines[idx]), "[%s] %s", tag, detail);
    g_traceLog.addrs[idx] = addr;
    if (g_traceLog.count < TRACE_MAX) {
        g_traceLog.count++;
    } else {
        g_traceLog.head = (g_traceLog.head + 1) % TRACE_MAX;
    }
}

TraceLog GetTraceLog() {
    return g_traceLog;
}

#define TRACE(fmt, ...) do { \
    char _buf[240]; \
    snprintf(_buf, sizeof(_buf), fmt, ##__VA_ARGS__); \
    AddTrace(__FUNCTION__, _buf, (uintptr_t)__builtin_return_address(0)); \
} while(0)

static size_t GetFieldOffsetRecursive(const char* image, const char* ns, const char* clazz, const char* field) {
    void* klass = Il2CppGetClassType(image, ns, clazz);
    while (klass) {
        size_t ofs = Il2CppGetFieldOffset(image, ns, ((Il2CppClass*)klass)->_1.name, field);
        if (ofs != (size_t)-1) return ofs;
        klass = ((Il2CppClass*)klass)->_1.parent;
    }
    return (size_t)-1;
}
static bool (*Physics_Linecast)(Vector3, Vector3, int) = nullptr;
static bool (*Physics_LinecastOut)(Vector3, Vector3, RaycastHit*, int, int) = nullptr;
static void* (*RaycastHit_get_collider)(RaycastHit*) = nullptr;
static void* (*Component_get_gameObject)(void*) = nullptr;
static int (*GameObject_get_layer)(void*) = nullptr;
static void* (*Transform_get_parent)(void*) = nullptr;
// static bool IsVisible(Vector3 from, Vector3 to) {
//     if (!Physics_Linecast) return true;

//     Vector3 dir = {
//         to.x - from.x,
//         to.y - from.y,
//         to.z - from.z
//     };

//     float len = sqrtf(dir.x*dir.x + dir.y*dir.y + dir.z*dir.z);
//     if (len < 0.1f) return true;

//     // Normalize
//     float invLen = 1.0f / len;
//     dir.x *= invLen;
//     dir.y *= invLen;
//     dir.z *= invLen;

//     Vector3 start = {
//         from.x + dir.x * 2.5f,
//         from.y + dir.y * 2.5f,
//         from.z + dir.z * 2.5f
//     };

//     int layerMask = (1 << 0) | (1 << 8) | (1 << 9); // ví dụ Default + Map + Obstacle

//     bool blocked = Physics_Linecast(start, to, layerMask);

//     if (blocked) {
//         TRACE("VIS: BLOCKED len=%.1f", len);
//     } else {
//         TRACE("VIS: CLEAR len=%.1f", len);
//     }

//     return !blocked;
// }

static bool IsVisible(Vector3 from, Vector3 to, void* targetMech) {
    if (!Physics_LinecastOut) return true;
    
    Vector3 dir = {to.x - from.x, to.y - from.y, to.z - from.z};
    float len = sqrtf(dir.x*dir.x + dir.y*dir.y + dir.z*dir.z);
    if (len < 0.1f) return true;
    Vector3 start = {from.x + dir.x/len, from.y + dir.y/len, from.z + dir.z/len};
    
    RaycastHit hitInfo;
    memset(&hitInfo, 0, sizeof(hitInfo));
    bool hit = Physics_LinecastOut(start, to, &hitInfo, ~0, 1);
    if (!hit) return true;
    
    if (!RaycastHit_get_collider || !Component_get_transform || !Transform_get_parent) {
        TRACE("VIS: blocked (helpers null)");
        return false;
    }
    
    void* hitCollider = RaycastHit_get_collider(&hitInfo);
    if (!hitCollider) { TRACE("VIS: blocked (collider=null)"); return false; }
    
    if (Component_get_gameObject && GameObject_get_layer) {
        void* hitGO = Component_get_gameObject(hitCollider);
        if (hitGO) {
            int layer = GameObject_get_layer(hitGO);
            TRACE("VIS: hit layer=%d dist=%.1f", layer, len);
        }
    }
    
    void* hitTransform = Component_get_transform(hitCollider);
    void* targetTransform = Component_get_transform(targetMech);
    if (!hitTransform || !targetTransform) { TRACE("VIS: blocked (no xform)"); return false; }
    
    void* current = hitTransform;
    for (int depth = 0; depth < 20 && current; depth++) {
        if (current == targetTransform) {
            TRACE("VIS: visible (hit=self) depth=%d", depth);
            return true;
        }
        current = Transform_get_parent(current);
    }
    
    TRACE("VIS: blocked (not target)");
    return false;
}

static ScreenVec2 WorldToScreen(Vector3 worldPos) {
    ScreenVec2 result = {0, 0};

    if (!Camera_get_main || !Camera_get_worldToCameraMatrix || !Camera_get_projectionMatrix) {
        //TRACE("W2S: Camera funcs null");
        return result;
    }

    void* cam = Camera_get_main();
    if (!cam) {
        //TRACE("W2S: Camera.main=null");
        return result;
    }

    Matrix4x4 viewMat = Camera_get_worldToCameraMatrix(cam);
    Matrix4x4 projMat = Camera_get_projectionMatrix(cam);

    float vx = worldPos.x * viewMat[0][0] + worldPos.y * viewMat[1][0] + worldPos.z * viewMat[2][0] + viewMat[3][0];
    float vy = worldPos.x * viewMat[0][1] + worldPos.y * viewMat[1][1] + worldPos.z * viewMat[2][1] + viewMat[3][1];
    float vz = worldPos.x * viewMat[0][2] + worldPos.y * viewMat[1][2] + worldPos.z * viewMat[2][2] + viewMat[3][2];
    float vw = worldPos.x * viewMat[0][3] + worldPos.y * viewMat[1][3] + worldPos.z * viewMat[2][3] + viewMat[3][3];

    float cx = vx * projMat[0][0] + vy * projMat[1][0] + vz * projMat[2][0] + vw * projMat[3][0];
    float cy = vx * projMat[0][1] + vy * projMat[1][1] + vz * projMat[2][1] + vw * projMat[3][1];
    float cz = vx * projMat[0][2] + vy * projMat[1][2] + vz * projMat[2][2] + vw * projMat[3][2];
    float cw = vx * projMat[0][3] + vy * projMat[1][3] + vz * projMat[2][3] + vw * projMat[3][3];

    if (cw <= 0.0001f) {
        result.x = -1.0f;
        return result;
    }

    if (cz < -cw || cz > cw) {
        result.x = -1.0f;
        return result;
    }

    float ndcX = cx / cw;
    float ndcY = cy / cw;

    CGFloat sw = [UIScreen mainScreen].bounds.size.width;
    CGFloat sh = [UIScreen mainScreen].bounds.size.height;

    result.x = (ndcX + 1.0f) * 0.5f * sw;
    result.y = (1.0f - ndcY) * 0.5f * sh;
    return result;
}

static bool IsInsideFov(ScreenVec2 screenPos) {
    CGFloat sw = [UIScreen mainScreen].bounds.size.width;
    CGFloat sh = [UIScreen mainScreen].bounds.size.height;
    float dx = screenPos.x - sw / 2.0f;
    float dy = screenPos.y - sh / 2.0f;
    return (dx * dx + dy * dy) <= (FovRadius * FovRadius);
}

Vector3 calculateAimDir(Vector3 myPos, Vector3 targetPos) {
    Vector3 dir = {
        targetPos.x - myPos.x,
        targetPos.y - myPos.y,
        targetPos.z - myPos.z
    };
    float len = sqrtf(dir.x*dir.x + dir.y*dir.y + dir.z*dir.z);
    if (len > 0.0f) {
        dir.x /= len;
        dir.y /= len;
        dir.z /= len;
    }
    return dir;
}
 
Vector3 _get_currentDirection(void* instance) {
    if (instance != NULL && EnableAimbot && hasAimTarget) {
        return customDirection;
    }
    return *(Vector3*)((uintptr_t)instance + ofsTurret_direction);

}

static size_t ofsSvc_actor = (size_t)-1;
static size_t ofsMech_healthController = (size_t)-1;
static bool teleportResolved = false;
static size_t ofsActorMover_actor = (size_t)-1;
static size_t ofsMech_teamPtr = (size_t)-1;   // BaseCombatActor.<Team>k__BackingField -> Team* -> Index@0x10




static void* GetSystemType(const char* image, const char* ns, const char* clazz) {
    void* klass = Il2CppGetClassType(image, ns, clazz);
    if (!klass || !_il2cpp_class_get_type || !_il2cpp_type_get_object) return nullptr;
    void* type = _il2cpp_class_get_type(klass);
    if (!type) return nullptr;
    return _il2cpp_type_get_object(type);
}

static void* GetLocalActorFromMatchContext() {
    void* svc = nullptr;
    Il2CppGetStaticFieldValue(oxorany("Assembly-CSharp.dll"), oxorany("Game.Core"), oxorany("MatchContext"), oxorany("LocalPlayerShipService"), &svc);
    if (!svc) {
        TRACE("LocalPlayerShipService=null");
        return nullptr;
    }
    void* actor = *(void**)((uintptr_t)svc + ofsSvc_actor);
    TRACE("svc=%p actor=%p ofs=0x%zx", svc, actor, ofsSvc_actor);
    return actor;
}


float _get_RangeMultiplier(void* instance) {
    return 999.0f;
}

static void DoTeleport() {

    TRACE("ENTER teleportResolved=%d", (int)teleportResolved);
    if (!teleportResolved) { TRACE("EXIT !teleportResolved"); return; }
    if (!Transform_get_position || !Transform_set_position || !HealthController_get_Hp) { TRACE("EXIT !resolved_ptrs"); return; }

    void* localActor = GetLocalActorFromMatchContext();
    
    if (!localActor) { TRACE("EXIT !localActor"); return; }


    if (EnableSpeed) {
        void* moverType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany("WarRobots.Actors.Mover"), oxorany("ActorMover"));
        if (moverType && FindObjectsOfType) {
            Il2CppArray<void*>* movers = FindObjectsOfType(moverType);
            if (movers) {
                for (int i = 0; i < movers->getLength(); i++) {
                    void* mover = movers->m_Items[i];
                    if (!mover) continue;
                    if (localActor) {
                        ((void (*)(void*, float))offset[5])(mover, SetSpeed);
                        break;
                    }
                }
            }
        }
    }

    if (offset[6] && ofsActorMover_actor != (size_t)-1) {
        void* moverType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany("WarRobots.Actors.Mover"), oxorany("ActorMover"));
        if (moverType && FindObjectsOfType) {
            Il2CppArray<void*>* movers = FindObjectsOfType(moverType);
            if (movers) {
                for (int i = 0; i < movers->getLength(); i++) {
                    void* mover = movers->m_Items[i];
                    if (!mover) continue;
                    if (localActor) {
                        ((void (*)(void*, bool))offset[6])(mover, false);
                        break;
                    }
                }
            }
        }
    }

    
    void* localTransform = nullptr;
    if (Actor_get_root) {
        localTransform = Actor_get_root(localActor);
    }
    if (!localTransform) {
        TRACE("EXIT !localTransform");
        return;
    }
    void* tcType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon.Targeting"), oxorany("TargetingComponent"));
    if (tcType && FindObjectsOfType) {
        Il2CppArray<void*>* tcs = FindObjectsOfType(tcType);
        if (tcs) {
            for (int i = 0; i < tcs->getLength(); i++) {
                void* tc = tcs->m_Items[i];
                if (!tc) continue;
                if (offsetField[2] == (size_t)-1 || offsetField[3] == (size_t)-1) continue;
                void* locking = *(void**)((uintptr_t)tc + offsetField[2]);
                if (locking) {
                    if (offset[9]) {
                        ((void (*)(void*, float))offset[9])(locking, 999.0f);
                        break;
                    }
                }
            }
        }
    }

    Vector3 beforePos = Transform_get_position(localTransform);
    TRACE("beforePos=(%.1f,%.1f,%.1f)", beforePos.x, beforePos.y, beforePos.z);    

    void* mechType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany(""), oxorany("Mech"));
    if (!mechType) return;
    Il2CppArray<void*>* mechs = FindObjectsOfType(mechType);
    
    if (!mechs) { return; }


    void* targetMech = nullptr;
    float lowestHp = 999999.0f;
    float targetX = 0.0f, targetY = 0.0f, targetZ = 0.0f;
    if (!EnableTeleport && !EnableAimbot) return;

    int myTeam = -1;
    if (ofsMech_teamPtr != (size_t)-1) {
        void* myTeamObj = *(void**)((uintptr_t)localActor + ofsMech_teamPtr);
        if (myTeamObj && offsetField[1] != (size_t)-1) myTeam = *(int*)((uintptr_t)myTeamObj + offsetField[1]);
        TRACE("myTeam=%d", myTeam);
    }

    for (int i = 0; i < mechs->getLength(); i++) {
        void* mech = mechs->m_Items[i];
        if (!mech) continue;
        if (mech == localActor) continue;

        if (ofsMech_teamPtr != (size_t)-1 && myTeam >= 0) {
            void* otherTeamObj = *(void**)((uintptr_t)mech + ofsMech_teamPtr);
            int otherTeam = (otherTeamObj && offsetField[1] != (size_t)-1) ? *(int*)((uintptr_t)otherTeamObj + offsetField[1]) : -1;
            if (otherTeam == myTeam) continue;
        }

        float hp = 0.0f;
        if (ofsMech_healthController != (size_t)-1) {
            void* healthController = *(void**)((uintptr_t)mech + ofsMech_healthController);
            if (healthController) {
                hp = HealthController_get_Hp(healthController);
            }
        }
        if (hp <= 0.0f) continue;

        void* mechTransform = nullptr;
        if (Mech_get_root) {
            mechTransform = Mech_get_root(mech);
        }
        if (!mechTransform) continue;

        Vector3 pos = Transform_get_position(mechTransform);

        if (!EnableTeleport) {
            ScreenVec2 screenPos = WorldToScreen(pos);
            if (screenPos.x < 0.0f) continue;
            if (!IsInsideFov(screenPos)) continue; 
        }

        if (hp < lowestHp) {
            lowestHp = hp;
            targetMech = mech;
            targetX = pos.x;
            targetY = pos.y;
            targetZ = pos.z;
        }
    }

    hasAimTarget = false;

    if (!targetMech) { return; }
    
    if (EnableTeleport && targetMech) {
        float myHeight = 5.0f;
        if (Transform_get_lossyScale) {
            Vector3 scale = Transform_get_lossyScale(localTransform);
            if (scale.y > 0.0f) myHeight = fmax(scale.y, 1.0f);
        }

        Vector3 newPos = beforePos;
        newPos.x = targetX;
        newPos.y = targetY - myHeight - 20.0f;
        newPos.z = targetZ;
        Transform_set_position(localTransform, newPos);
    }


    if (EnableAimbot && targetMech && Component_get_transform) {
        void* turretType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon"), oxorany("Turret"));
        if (turretType) {
            Il2CppArray<void*>* turrets = FindObjectsOfType(turretType);
            if (turrets) {
                Vector3 localPos = Transform_get_position(localTransform);
                for (int i = 0; i < turrets->getLength(); i++) {
                    void* turret = turrets->m_Items[i];
                    if (!turret) continue;
                    void* turretTransform = Component_get_transform(turret);
                    if (!turretTransform) continue;
                    Vector3 turretPos = Transform_get_position(turretTransform);
                    float dtx = turretPos.x - localPos.x;
                    float dty = turretPos.y - localPos.y;
                    float dtz = turretPos.z - localPos.z;
                    float dist = sqrtf(dtx*dtx + dty*dty + dtz*dtz);
                    if (dist > 30.0f) continue;
                    // if (!IsVisible(turretPos, (Vector3){targetX, targetY, targetZ}, targetMech)) {
                    //     TRACE("AIM: skip not visible");
                    //     continue;
                    // }
                    customDirection = calculateAimDir(turretPos, (Vector3){targetX, targetY, targetZ});
                    hasAimTarget = true;

                    if (offset[7]) {
                        if (!hookaimbot) {
                            hook_one_point(offset[7], (void*)_get_currentDirection);
                            hookaimbot = true;
                        }
                    }
                }
            }
        }
    } else {
        hasAimTarget = false;
        if (hookaimbot && offset[7]) {
            unhook_one_point(offset[7]);
            hookaimbot = false;
        }
    }
}



DebugData GetDebugData() {
    TRACE("ENTER");
    DebugData data = {};
    data.myHp = -1.0f;
    if (!teleportResolved) { TRACE("EXIT !teleportResolved"); return data; }
    if (!FindObjectsOfType || !Transform_get_position || !HealthController_get_Hp) { TRACE("EXIT !ptrs"); return data; }

    void* localActor = GetLocalActorFromMatchContext();
    if (!localActor) { TRACE("EXIT !localActor"); return data; }

    void* localTransform = nullptr;
    if (Actor_get_root) localTransform = Actor_get_root(localActor);
    if (localTransform) {
        Vector3 pos = Transform_get_position(localTransform);
        data.myX = pos.x;
        data.myY = pos.y;
        data.myZ = pos.z;
    }

    if (ofsMech_healthController != (size_t)-1) {
        void* healthController = *(void**)((uintptr_t)localActor + ofsMech_healthController);
        if (healthController) {
            data.myHp = HealthController_get_Hp(healthController);
        }
    }

    void* mechType = GetSystemType(oxorany("Assembly-CSharp.dll"), oxorany(""), oxorany("Mech"));
    if (!mechType) return data;
    Il2CppArray<void*>* mechs = FindObjectsOfType(mechType);
    if (!mechs) return data;

    int count = 0;
    for (int i = 0; i < mechs->getLength() && count < DEBUG_MAX_BOTS; i++) {
        void* mech = mechs->m_Items[i];
        if (!mech) continue;
        if (mech == localActor) continue;

        float hp = 0.0f;
        if (ofsMech_healthController != (size_t)-1) {
            void* healthController = *(void**)((uintptr_t)mech + ofsMech_healthController);
            if (healthController) {
                hp = HealthController_get_Hp(healthController);
            }
        }

        void* mechTransform = nullptr;
        if (Mech_get_root) mechTransform = Mech_get_root(mech);
        if (!mechTransform) continue;

        Vector3 pos = Transform_get_position(mechTransform);
        data.botHp[count] = hp;
        data.botX[count] = pos.x;
        data.botY[count] = pos.y;
        data.botZ[count] = pos.z;
        count++;
    }
    data.botCount = count;
    TRACE("EXIT botCount=%d", count);
    return data;
}

void CheatHandle()
{
    TRACE("ENTER");
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Attach();
        TRACE("Attach done");
        
        offset[0] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("Game.Stats"),oxorany("MechStats"),oxorany("get_Ability1Cooldown"), 0);
        offset[1] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("Game.Stats"),oxorany("MechStats"),oxorany("get_Ability2Cooldown"), 0);
        offset[2] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("Game.Stats"),oxorany("MechStats"),oxorany("get_AbilityLockedByStatusEffect"), 0);
        offset[3] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("Game.Stats"),oxorany("MechStats"),oxorany("get_Ability1Duration"), 0);
        offset[4] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("Game.Stats"),oxorany("MechStats"),oxorany("get_Ability2Duration"), 0);
        offset[5] = get_offset(oxorany("Assembly-CSharp.dll"),oxorany("WarRobots.Actors.Mover"),oxorany("ActorMover"),oxorany("set_SpeedScale"), 1);
        offset[6] = get_offset(oxorany("Assembly-CSharp.dll"), oxorany("WarRobots.Actors.Mover"), oxorany("ActorMover"), oxorany("set_DirectionLocked"), 1);
        offset[7] = get_offset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon"), oxorany("Turret"), oxorany("get_currentDirection"), 0);
        offset[8] = get_offset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Stats"), oxorany("EquipmentStats"), oxorany("get_RangeMultiplier"), 0);
        offset[9] = get_offset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon.Targeting"), oxorany("TargetLocking"), oxorany("set_maxTargetLockDistance"), 1);
        offsetField[0] = getFieldOffset(oxorany("Assembly-CSharp.dll"),oxorany("WarRobots.Actors.Mover"),oxorany("ActorMover"),oxorany("_speedScale"));
        // Team.Index offset
        offsetField[1] = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Team"), oxorany("Team"), oxorany("Index"));
        // TargetingComponent.<Locking>k__BackingField
        offsetField[2] = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon.Targeting"), oxorany("TargetingComponent"), oxorany("<Locking>k__BackingField"));
        // TargetLocking.<maxTargetLockDistance>k__BackingField
        offsetField[3] = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon.Targeting"), oxorany("TargetLocking"), oxorany("<maxTargetLockDistance>k__BackingField"));
        Actor_get_root = (void* (*)(void*))get_offset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Actor"), oxorany("Actor"), oxorany("get_root"), 0);
        Mech_get_root = (void* (*)(void*))get_offset(oxorany("Assembly-CSharp.dll"), oxorany(""), oxorany("Mech"), oxorany("get_root"), 0);
        if (!Mech_get_root) Mech_get_root = Actor_get_root;

        Transform_get_position = (Vector3 (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Transform"), oxorany("get_position"), 0);
        Transform_set_position = (void (*)(void*, Vector3))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Transform"), oxorany("set_position"), 1);
        Transform_get_lossyScale = (Vector3 (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Transform"), oxorany("get_lossyScale"), 0);
        HealthController_get_Hp = (float (*)(void*))get_offset(oxorany("Assembly-CSharp.dll"), oxorany("WarRobots.Gameplay.Damage"), oxorany("HealthController"), oxorany("get_Hp"), 0);
        FindObjectsOfType = (Il2CppArray<void*>* (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Object"), oxorany("FindObjectsOfType"), 1);

        ofsMech_teamPtr = GetFieldOffsetRecursive(oxorany("Assembly-CSharp.dll"), oxorany("Game.ActorTools"), oxorany("BaseCombatActor"), oxorany("<Team>k__BackingField"));
        if (ofsMech_teamPtr == (size_t)-1) ofsMech_teamPtr = 0xA0;

        _il2cpp_class_get_type = (void* (*)(void*))dlsym(RTLD_DEFAULT, "il2cpp_class_get_type");
        _il2cpp_type_get_object = (void* (*)(void*))dlsym(RTLD_DEFAULT, "il2cpp_type_get_object");

        ofsSvc_actor = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Match.Services"), oxorany("LocalPlayerShipBattleService"), oxorany("_actor"));

        ofsMech_healthController = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany(""), oxorany("Mech"), oxorany("_healthController"));

        ofsActorMover_actor = GetFieldOffsetRecursive(oxorany("Assembly-CSharp.dll"), oxorany("WarRobots.Actors.Mover"), oxorany("ActorMover"), oxorany("_actor"));

        Component_get_transform = (void* (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Component"), oxorany("get_transform"), 0);

        ofsTurret_direction = getFieldOffset(oxorany("Assembly-CSharp.dll"), oxorany("Game.Weapon"), oxorany("Turret"), oxorany("_currentDirection"));


        Physics_Linecast = (bool (*)(Vector3, Vector3, int))get_offset(oxorany("UnityEngine.PhysicsModule.dll"), oxorany("UnityEngine"), oxorany("Physics"), oxorany("Linecast"), 3);
        
        Physics_LinecastOut = (bool (*)(Vector3, Vector3, RaycastHit*, int, int))get_offset(oxorany("UnityEngine.PhysicsModule.dll"), oxorany("UnityEngine"), oxorany("Physics"), oxorany("Linecast"), 5);
        RaycastHit_get_collider = (void* (*)(RaycastHit*))get_offset(oxorany("UnityEngine.PhysicsModule.dll"), oxorany("UnityEngine"), oxorany("RaycastHit"), oxorany("get_collider"), 0);
        Component_get_gameObject = (void* (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Component"), oxorany("get_gameObject"), 0);
        GameObject_get_layer = (int (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("GameObject"), oxorany("get_layer"), 0);
        Transform_get_parent = (void* (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Transform"), oxorany("get_parent"), 0);

        
        Camera_get_main = (void* (*)())get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Camera"), oxorany("get_main"), 0);
        Camera_get_worldToCameraMatrix = (Matrix4x4 (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Camera"), oxorany("get_worldToCameraMatrix"), 0);
        Camera_get_projectionMatrix = (Matrix4x4 (*)(void*))get_offset(oxorany("UnityEngine.CoreModule.dll"), oxorany("UnityEngine"), oxorany("Camera"), oxorany("get_projectionMatrix"), 0);

        TRACE("ofsSvc_actor=0x%zx ofsMech_healthController=0x%zx ofsTurret_direction=0x%zx ofsMech_teamPtr=0x%zx", ofsSvc_actor, ofsMech_healthController, ofsTurret_direction, ofsMech_teamPtr);
        teleportResolved = true;

        ToggleHookNoCDsk1(true);
        ToggleHookNoCDsk2(true);
    });
}

float _get_Ability1Cooldown(void* instance, float cooldown) {
    if (instance != NULL && NoCDsk1) {
        return 0.0f;
    }
    return cooldown;
}

float _get_Ability2Cooldown(void* instance, float cooldown) {
    if (instance != NULL && NoCDsk2) {
        return 0.0f;
    }
    return cooldown;
}

float _get_Ability1Duration(void* instance, float duration) {
    if (instance != NULL && NoDuration1Enabled) {
        return NoDurationValue1;
    }
    return duration;
}

float _get_Ability2Duration(void* instance, float duration) {
    if (instance != NULL && NoDuration2Enabled) {
        return NoDurationValue2;
    }
    return duration;
}


static bool hookedNoCDsk1 = false;
static bool hookedNoCDsk2 = false;
static bool hookedNoDuration1 = false;
static bool hookedNoDuration2 = false;

void ToggleHookNoCDsk1(bool enable) {
    if (!offset[0]) return;
    if (enable && !hookedNoCDsk1) {
        hook_one_point((void *)((uintptr_t)offset[0]), (void *)_get_Ability1Cooldown);
        hookedNoCDsk1 = true;
    } else if (!enable && hookedNoCDsk1) {
        unhook_one_point((void *)((uintptr_t)offset[0]));
        hookedNoCDsk1 = false;
    }
}

void ToggleHookNoCDsk2(bool enable) {
    if (!offset[1]) return;
    if (enable && !hookedNoCDsk2) {
        hook_one_point((void *)((uintptr_t)offset[1]), (void *)_get_Ability2Cooldown);
        hookedNoCDsk2 = true;
    } else if (!enable && hookedNoCDsk2) {
        unhook_one_point((void *)((uintptr_t)offset[1]));
        hookedNoCDsk2 = false;
    }
}

void ToggleHookNoDuration1(bool enable) {
    if (!offset[3]) return;
    if (enable && !hookedNoDuration1) {
        hook_one_point((void *)((uintptr_t)offset[3]), (void *)_get_Ability1Duration);
        hookedNoDuration1 = true;
    } else if (!enable && hookedNoDuration1) {
        unhook_one_point((void *)((uintptr_t)offset[3]));
        hookedNoDuration1 = false;
    }
}

void ToggleHookNoDuration2(bool enable) {
    if (!offset[4]) return;
    if (enable && !hookedNoDuration2) {
        hook_one_point((void *)((uintptr_t)offset[4]), (void *)_get_Ability2Duration);
        hookedNoDuration2 = true;
    } else if (!enable && hookedNoDuration2) {
        unhook_one_point((void *)((uintptr_t)offset[4]));
        hookedNoDuration2 = false;
    }
}


@interface TeleportFrameTarget : NSObject
@end
@implementation TeleportFrameTarget
- (void)onFrame:(CADisplayLink *)link {
    DoTeleport();
}
@end

__attribute__((constructor))
static void loadData() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        static TeleportFrameTarget *target = [[TeleportFrameTarget alloc] init];
        CADisplayLink *link = [CADisplayLink displayLinkWithTarget:target selector:@selector(onFrame:)];
        if (@available(iOS 10.0, *)) {
            link.preferredFramesPerSecond = 60;
        } else {
            link.frameInterval = 1;
        }
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSDefaultRunLoopMode];
    });
}
