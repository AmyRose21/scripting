/*
 * ============================================================================
 *  Sonic_LSA.sp — EL LIGHT SPEED ATTACK AISLADO (v1.0-aislado)
 *  El experimento del owner: el LSA en un PLUGIN PROPIO, conectado al
 *  manager 3.77.119-LB por lsa_bridge.inc, para juzgar de forma AISLADA
 *  si el LSA es o no el culpable del "send reliable stream overflow".
 *
 *  TODO el código del LSA viene del sonic.inc v6.57-OM del suite
 *  (3.77.136 — la versión con el fix de cámara acallada):
 *    - Cadena de objetivos SRB2 (búsqueda puntuada + golpe + siguiente)
 *    - Vuelo de rastreo (13 rayos + doctrina del commit + giro acotado)
 *    - Anti-atasco (desvíos + skip), capa de rebote, doctrina del riel
 *    - LA CÁMARA v6.56/57: vista UNA vez al montar + UNA al devolver,
 *      TODO por el wrapper Sonic_OM_SetView con contadores (el medidor
 *      vive en ESTE plugin: sm_lsacamstat) — el fix COMPLETO dentro
 *      del plugin aislado, exactamente como pediste.
 *
 *  DISEÑO DE AISLAMIENTO (la clave del experimento):
 *    - SUS PROPIOS hooks (PreThink propio, OnPlayerRunCmd NADA):
 *      cero interferencia con el manager; corre SOLO cuando hay cadena.
 *    - SUS PROPIOS convars (lsax_*) — no toca los sonicom_* del manager.
 *    - SIN dependencia del manager: la bola/stun/trails del suite NO
 *      están (viven en el manager). Degradación elegante: el vuelo y
 *      la cadena funcionan igual (la física del LSA no necesita la
 *      bola visual), el golpe usa SDKHooks_TakeDamage directo y el
 *      "estatua" (congelado) del especial es un m_flFrozenTime local.
 *      Sonic NO se oculta (sin avatar manager) — vuela "a cara
 *      descubierta": en el experimento del overflow lo visual NO
 *      importa, el canal fiable sí, y este plugin es FIEL al que
 *      produce: la CÁMARA (SVC_SetView) y NADA más.
 *    - sm_lsacamstat: el medidor del canal fiable de ESTE plugin.
 * ============================================================================
 */

#pragma semicolon 1
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <sdktools_trace>

#define PLUGIN_VERSION  "1.0-aislado"
#define LSA_LIBRARY     "sonico_lsa"

// ============================================================================
//  EL CONTRATO (lsa_bridge.inc) — pero INLINE: el plugin aislado define
//  las natives DIRECTO (es el que las EXPONE). El manager trae una copia
//  del .inc en su carpeta include/.
// ============================================================================

// ---------------------------------------------------------------------------
//  CONSTANTES DEL LSA (las EXACTAS del sonic.inc v6.57 — sin tocar un número)
// ---------------------------------------------------------------------------
#define LSAX_FIRST_T      2.5
#define LSAX_HIT_T_MIN    2.5
#define LSAX_HIT_T_STEP   0.25
#define LSAX_HIT_T_MAX    4.5
#define LSAX_RANGE_BONUS  100.0
#define LSAX_RANGE_CAP    6
#define LSAX_CONE         0.55
#define LSAX_ANYDIR_R     200.0
#define LSAX_FRONT_DOT    0.7071
#define LSAX_FRONT_BONUS  300.0
#define LSAX_COMBO_BONUS  90.0
#define LSAX_TANK_BONUS   150.0
#define LSAX_COMBOMAX     10
#define LSAX_CAND_MAX     24
#define LSAX_COMBO_SPD    40.0
#define LSAX_HIT_R        100.0
#define LSAX_HIT_R_TANK   140.0
#define LSAX_HARD_T       12.0
#define LSAX_SPEED_MIN    600.0
#define LSAX_LEAD_MAX     0.50
#define LSAX_EXIT_LIFT    250.0
#define LSAX_BASE_SEEN    80.0
#define LSAX_BASE_BLIND   1500.0
#define LSAX_REPULSION    0.2
#define LSAX_ATTRACTION   0.5
#define LSAX_TURN         1.5
#define LSAX_PI           3.14159265359
#define LSAX_DT_MIN       0.01
#define LSAX_DT_MAX       0.1
#define LSAX_STUCK_MOVE   30.0
#define LSAX_STUCK_TIME   0.40
#define LSAX_STUCK_MAX    3
#define LSAX_DETOUR_WIN   0.45
#define LSAX_DETOUR_KICK  600.0
#define LSAX_DETOUR_RAY   500.0
#define LSAX_BOUNCE_DIST  40.0
#define LSAX_BOUNCE_KEEP  0.85
#define LSAX_BOUNCE_MAX   4
#define LSAX_BOUNCE_CD    0.1
#define LSAX_WALL_NEAR    150.0
#define LSAX_WALL_RANGE   2.0
#define LSAX_WALL_TURN    2.5
#define LSAX_WALL_MARGIN  0.15
#define LSAX_WALL_PLANE_R 64.0
#define LSAX_WALL_PLANES  3
#define LSAX_WALL_NUDGE   20.0
#define LSAX_WALL_NUDGE_U 5.0
#define LSAX_MOVECOLLIDE_BOUNCE 1
#define LSAX_WALL_PROBE  150.0
#define LSAX_CAM_DIST    150.0
#define LSAX_CAM_HEIGHT  40.0
#define LSAX_CAM_LERP    0.08
#define LSAX_CAM_LEAD    0.12
#define LSAX_CAM_FOV     110

#define LSAX_TEAM_INFECTED 3
#define LSAX_HULL_MIN_X -16.0
#define LSAX_HULL_MIN_Y -16.0
#define LSAX_HULL_MIN_Z 0.0
#define LSAX_HULL_MAX_X 16.0
#define LSAX_HULL_MAX_Y 16.0
#define LSAX_HULL_MAX_Z 72.0

static const float g_fLSARays[13][2] = {
    {0.0, 0.0},    // frente
    {-90.0, 0.0},  // arriba
    {90.0, 0.0},   // abajo
    {0.0, 90.0},   // izquierda
    {0.0, -90.0},  // derecha
    {30.0, 0.0},
    {30.0, 45.0},
    {0.0, 45.0},
    {-30.0, 45.0},
    {-30.0, 0.0},
    {-30.0, -45.0},
    {0.0, -45.0},
    {30.0, -45.0}
};

// ---------------------------------------------------------------------------
//  ESTADO (el del sonic.inc, con el prefijo lsa_ propio)
// ---------------------------------------------------------------------------
bool   g_bLSA[MAXPLAYERS + 1];
int    g_iLSATarget[MAXPLAYERS + 1];
int    g_iLSAHits[MAXPLAYERS + 1];
int    g_iLSACombo[MAXPLAYERS + 1];
float  g_fLSADeadline[MAXPLAYERS + 1];
float  g_fLSAHardEnd[MAXPLAYERS + 1];
float  g_fLSANext[MAXPLAYERS + 1];
float  g_fLSALastFrame[MAXPLAYERS + 1];
float  g_vLSALastPos[MAXPLAYERS + 1][3];
float  g_fLSALastMove[MAXPLAYERS + 1];
int    g_iLSAStuck[MAXPLAYERS + 1];
float  g_fLSADetourUntil[MAXPLAYERS + 1];
float  g_vLSADetourDir[MAXPLAYERS + 1][3];
int    g_iLSABounces[MAXPLAYERS + 1];
float  g_fLSABounceCd[MAXPLAYERS + 1];
bool   g_bLSACollideSaved[MAXPLAYERS + 1];
int    g_iLSAOldCollide[MAXPLAYERS + 1];
bool   g_bLSACamHooked[MAXPLAYERS + 1];      // PreThink propio activo

// LA CÁMARA (v6.50-57): la entidad, el lerp, el viewmodel de antes
int    g_iLSACamEnt[MAXPLAYERS + 1];
float  g_vLSACamPos[MAXPLAYERS + 1][3];
int    g_bLSACamVM[MAXPLAYERS + 1];

// EL MEDIDOR DEL CANAL FIABLE (v6.57): 1 solo SetClientViewEntity REAL
// (el wrapper) y TODO cuenta aquí — ESTE es el número del juicio
int    g_iLSAViewWrites;
int    g_iLSAViewChain;

// convars propios (lsax_*) — MISMO default que el sonic.inc
ConVar g_cvLSAOn;
ConVar g_cvLSACd;
ConVar g_cvLSASpeed;
ConVar g_cvLSADmg;
ConVar g_cvLSARange;
ConVar g_cvLSAMaxHits;
ConVar g_cvLSALead;
ConVar g_cvLSACam;
ConVar g_cvLSABounce;
ConVar g_cvLSAWall;

int    g_iBeamSprite = -1;     // estela de la cadena (laserbeam nativo)

// ---------------------------------------------------------------------------
//  FILTRO DE TRAZADO (el Sonic_TraceFilter_HomingLos del sonic.inc
//  EXACTO — transparente a infectados/witch/rocas/props de physica)
// ---------------------------------------------------------------------------
public bool LSAX_TraceFilter(int entity, int contentsMask, int data)
{
    if (entity == data) return false;
    if (entity > 0 && entity <= MaxClients) return false;

    char cls[32];
    if (GetEntityClassname(entity, cls, sizeof(cls)))
    {
        if (StrEqual(cls, "infected"))  return false;
        if (StrEqual(cls, "witch"))     return false;
        if (StrEqual(cls, "tank_rock")) return false;
        if (StrEqual(cls, "prop_physics") || StrEqual(cls, "prop_physics_multiplayer")) return false;
    }
    return true;
}

bool LSAX_HasLos(int client, const float startPos[3], const float endPos[3])
{
    Handle trace = TR_TraceRayFilterEx(startPos, endPos, MASK_SOLID, RayType_EndPoint, LSAX_TraceFilter, client);
    bool blocked = TR_DidHit(trace);
    delete trace;
    return !blocked;
}

// ============================================================================
//  CARGA DEL PLUGIN
// ============================================================================
public Plugin myinfo =
{
    name        = "Sonic LSA Aislado (Light Speed Attack)",
    author      = "Sonic Suite — experimento del owner",
    description = "El LSA en plugin aparte: juzga AISLADO el send reliable stream overflow",
    version     = PLUGIN_VERSION,
    url         = ""
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    CreateNative("Sonic_LSA_TryAbility4", Native_TryAbility4);
    CreateNative("Sonic_LSA_ForceEnd",     Native_ForceEnd);
    CreateNative("Sonic_LSA_IsActive",     Native_IsActive);
    CreateNative("Sonic_LSA_CamStat",      Native_CamStat);
    RegPluginLibrary(LSA_LIBRARY);
    return APLRes_Success;
}

public void OnPluginStart()
{
    CreateConVar("sonico_lsa_version", PLUGIN_VERSION, "Version del plugin LSA aislado", FCVAR_NOTIFY|FCVAR_DONTRECORD);

    g_cvLSAOn      = CreateConVar("lsax_on",       "1",   "LSA aislado: palanca maestra [0 = off]");
    g_cvLSACd      = CreateConVar("lsax_cd",       "12",  "LSA aislado: cooldown (s) — se paga al ACTIVAR", _, true, 0.0, true, 120.0);
    g_cvLSASpeed   = CreateConVar("lsax_speed",    "1500","LSA aislado: velocidad (uu/s) del vuelo [crece +40 por golpe de combo, cap 10]", _, true, 300.0, true, 3000.0);
    g_cvLSADmg     = CreateConVar("lsax_dmg",      "65",  "LSA aislado: daño por golpe de la cadena (isolado: fijo — sin tabla del manager)", _, true, 0.0, true, 500.0);
    g_cvLSARange   = CreateConVar("lsax_range",    "1000","LSA aislado: rango base (u) de búsqueda [crece +100 por golpe, cap 6]", _, true, 300.0, true, 2600.0);
    g_cvLSAMaxHits = CreateConVar("lsax_maxhits",  "12",  "LSA aislado: tope de golpes de la cadena [0 = sin tope]", _, true, 0.0, true, 60.0);
    g_cvLSALead    = CreateConVar("lsax_lead",    "0.20","LSA aislado: segundos de anticipación del vuelo", _, true, 0.0, true, 1.0);
    g_cvLSACam     = CreateConVar("lsax_cam",      "1",   "LSA aislado: LA CÁMARA de persecución durante la cadena [0 = primera persona]", _, true, 0.0, true, 1.0);
    g_cvLSABounce  = CreateConVar("lsax_bounce",   "1",   "LSA aislado: capa de rebote especular pre-emptivo", _, true, 0.0, true, 1.0);
    g_cvLSAWall    = CreateConVar("lsax_wall",     "1",   "LSA aislado: doctrina del riel + cura del pegado + nudge", _, true, 0.0, true, 1.0);

    RegConsoleCmd("sm_lsacamstat", Cmd_LSACamStat, "LA PRUEBA EN VIVO del LSA aislado: escrituras de vista (SVC_SetView FIABLE) totales + cadena actual — 2 por cadena = SANA");
    RegConsoleCmd("sm_lsatest",    Cmd_LSATest,    "Activa el LSA aislado desde consola (para probar sin bind)");

    // si el plugin se cargó tarde con una cadena viva no puede pasar
    // (el estado nace por activación), pero el late-load con clientes
    // conectados exige enganchar el PreThink de TODOS los que entren
    for (int i = 1; i <= MaxClients; i++)
        if (IsClientInGame(i)) OnClientPutInServer(i);
}

public void OnMapStart()
{
    // la estela de la cadena: laserbeam NATIVO (cero dependencia de
    // downloads — el experimento no toca el canal de descargas)
    g_iBeamSprite = PrecacheModel("materials/sprites/laserbeam.vmt", true);
}

public void OnClientPutInServer(int client)
{
    g_bLSA[client] = false;
    g_iLSACamEnt[client] = 0;
    g_iLSATarget[client] = -1;
    g_fLSANext[client] = 0.0;
    g_bLSACamHooked[client] = false;
}

public void OnClientDisconnect(int client)
{
    // SALIDA TOTAL: una cadena viva JAMAS sobrevive a un disconnect
    LSAX_CamEnd(client);   // devuelve vista/viewmodel si estaba montada
    LSAX_ClearState(client);
}

// ============================================================================
//  EL ENGINE DEL LSA (fieles al sonic.inc v6.57 — nombres lsa_/LSAX_)
// ============================================================================

// --- LA ACTIVACIÓN: la B delegada por el manager (el bridge) ---
bool LSAX_TryStart(int client)
{
    if (!g_cvLSAOn.BoolValue) return false;
    if (g_bLSA[client]) return false;

    if (!IsClientInGame(client) || !IsPlayerAlive(client)) return false;
    if (GetClientTeam(client) != 2) return false;

    if (GetEntProp(client, Prop_Send, "m_isIncapacitated") > 0) return false;
    if (GetEntPropEnt(client, Prop_Send, "m_pounceAttacker") > 0) return false;
    if (GetEntPropEnt(client, Prop_Send, "m_tongueOwner") > 0) return false;
    if (GetEntPropEnt(client, Prop_Send, "m_jockeyAttacker") > 0) return false;

    // sin manager: sin bola/peel/homing que bloquear — el LSA aislado
    // solo se cuida de sí mismo. (El manager llama ESTO ya habiendo
    // filtrado a su propio Sonic; el experimento pide AISLAMIENTO.)

    float now = GetEngineTime();
    if (now < g_fLSANext[client])
    {
        PrintCenterText(client, "LSA recargando... (%.1fs)", g_fLSANext[client] - now);
        return false;
    }

    float eyeAng[3], refDir[3];
    GetClientEyeAngles(client, eyeAng);
    GetAngleVectors(eyeAng, refDir, NULL_VECTOR, NULL_VECTOR);

    int first = LSAX_ScanTarget(client, refDir, 0);
    if (first == -1)
    {
        PrintCenterText(client, "[ ] LSA: sin objetivos a la vista...");
        return false;
    }

    g_fLSANext[client] = now + g_cvLSACd.FloatValue;

    g_bLSA[client] = true;
    g_iLSATarget[client] = EntIndexToEntRef(first);
    g_iLSAHits[client] = 0;
    g_iLSACombo[client] = 0;
    g_fLSADeadline[client] = now + LSAX_FIRST_T;
    g_fLSAHardEnd[client] = now + LSAX_HARD_T;
    g_fLSALastFrame[client] = now;
    g_iLSAStuck[client] = 0;
    g_fLSADetourUntil[client] = 0.0;
    GetClientAbsOrigin(client, g_vLSALastPos[client]);
    g_vLSALastPos[client][2] += 20.0;
    g_fLSALastMove[client] = now;
    g_iLSABounces[client] = 0;
    g_fLSABounceCd[client] = 0.0;

    LSAX_ResetFallVelocity(client);
    SetEntityMoveType(client, MOVETYPE_FLY);
    SetEntProp(client, Prop_Data, "m_CollisionGroup", 2);
    SetEntProp(client, Prop_Send, "m_CollisionGroup", 2);

    // v6.54: la cura del pegado (m_MoveCollide a FLY_BOUNCE — el engine
    // ya no cera la velocidad al tocar piso/rampa con velocidad > 900)
    if (g_cvLSAWall.BoolValue)
    {
        g_iLSAOldCollide[client] = GetEntProp(client, Prop_Data, "m_MoveCollide");
        g_bLSACollideSaved[client] = true;
        SetEntProp(client, Prop_Data, "m_MoveCollide", LSAX_MOVECOLLIDE_BOUNCE);
    }

    // LA CÁMARA (v6.56/57 COMPLETO — el corazón del experimento)
    LSAX_CamStart(client);

    // el hook de vuelo: PreThink PROPIO del plugin (solo mientras viva)
    SDKHook(client, SDKHook_PreThink, LSAX_PreThink);
    g_bLSACamHooked[client] = true;

    EmitSoundToAll("mobius/sfx/spring.mp3", client, SNDCHAN_AUTO, SNDLEVEL_RAIDSIREN, SND_NOFLAGS, 1.5);
    PrintCenterText(client, "[**] LIGHT SPEED ATTACK! (aislado)");
    return true;
}

// --- EL PRETHINK PROPIO: corre SOLO mientras la cadena viva ---
public void LSAX_PreThink(int client)
{
    if (!g_bLSA[client])
    {
        // cadena muerta: el hook se auto-desmonta (defensa de residuos)
        SDKUnhook(client, SDKHook_PreThink, LSAX_PreThink);
        g_bLSACamHooked[client] = false;
        return;
    }
    if (!IsClientInGame(client) || !IsPlayerAlive(client))
    {
        LSAX_ForceEnd(client);
        return;
    }
    LSAX_Think(client, GetEngineTime());
}

void LSAX_ResetFallVelocity(int client)
{
    // la receta del sonic.inc ResetFallVelocity: cero la terminal
    SetEntPropVector(client, Prop_Data, "m_vecVelocity", NULL_VECTOR);
}

void LSAX_GetVictimPos(int victim, float pos[3])
{
    if (victim <= MaxClients) GetClientAbsOrigin(victim, pos);
    else GetEntPropVector(victim, Prop_Send, "m_vecOrigin", pos);
    pos[2] += 40.0;
}

void LSAX_GetVictimVel(int victim, float vel[3])
{
    vel[0] = 0.0; vel[1] = 0.0; vel[2] = 0.0;
    if (victim > 0 && IsValidEntity(victim))
        GetEntPropVector(victim, Prop_Data, "m_vecVelocity", vel);
}

// --- LA BÚSQUEDA PUNTUADA (guía #1 §2 — textual del sonic.inc) ---
int LSAX_ScanTarget(int client, const float refDir[3], int ignore)
{
    float eyePos[3];
    GetClientEyePosition(client, eyePos);

    int rangeHits = g_iLSAHits[client];
    if (rangeHits > LSAX_RANGE_CAP) rangeHits = LSAX_RANGE_CAP;
    float range = g_cvLSARange.FloatValue
                  + float(rangeHits) * LSAX_RANGE_BONUS;

    int   cand[LSAX_CAND_MAX];
    float candDist[LSAX_CAND_MAX];
    float candPos[LSAX_CAND_MAX][3];
    int   candIsTank[LSAX_CAND_MAX];
    int   candIsSI[LSAX_CAND_MAX];
    int   candIsCommon[LSAX_CAND_MAX];
    int   nCand = 0;
    int   worstSlot = 0;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (i == ignore) continue;
        if (!IsClientInGame(i) || !IsPlayerAlive(i)) continue;
        if (GetClientTeam(i) != LSAX_TEAM_INFECTED) continue;
        if (GetEntProp(i, Prop_Send, "m_isGhost") > 0) continue;

        float tPos[3];
        GetClientAbsOrigin(i, tPos); tPos[2] += 40.0;
        float d = GetVectorDistance(eyePos, tPos);
        if (d > range) continue;

        int slot = -1;
        if (nCand < LSAX_CAND_MAX) { slot = nCand++; }
        else
        {
            worstSlot = 0;
            for (int k = 1; k < LSAX_CAND_MAX; k++)
                if (candDist[k] > candDist[worstSlot]) worstSlot = k;
            if (d >= candDist[worstSlot]) continue;
            slot = worstSlot;
        }
        cand[slot] = i;
        candDist[slot] = d;
        candPos[slot] = tPos;
        candIsTank[slot] = (GetEntProp(i, Prop_Send, "m_zombieClass") == 8) ? 1 : 0;
        candIsSI[slot] = 1;
        candIsCommon[slot] = 0;
    }

    int ent = -1;
    char cls[16];
    while ((ent = FindEntityByClassname(ent, "witch")) != -1)
    {
        if (ent == ignore || !IsValidEntity(ent)) continue;
        if (GetEntProp(ent, Prop_Data, "m_iHealth") <= 0) continue;

        float tPos[3];
        GetEntPropVector(ent, Prop_Data, "m_vecOrigin", tPos); tPos[2] += 40.0;
        float d = GetVectorDistance(eyePos, tPos);
        if (d > range) continue;

        int slot = -1;
        if (nCand < LSAX_CAND_MAX) slot = nCand++;
        else
        {
            worstSlot = 0;
            for (int k = 1; k < LSAX_CAND_MAX; k++)
                if (candDist[k] > candDist[worstSlot]) worstSlot = k;
            if (d >= candDist[worstSlot]) continue;
            slot = worstSlot;
        }
        cand[slot] = ent;
        candDist[slot] = d;
        candPos[slot] = tPos;
        candIsTank[slot] = 0;
        candIsSI[slot] = 0;
        candIsCommon[slot] = 0;
    }
    while ((ent = FindEntityByClassname(ent, "infected")) != -1)
    {
        if (ent == ignore || !IsValidEntity(ent)) continue;
        if (GetEntProp(ent, Prop_Data, "m_iHealth") <= 0) continue;
        GetEntityClassname(ent, cls, sizeof(cls));
        if (!StrEqual(cls, "infected")) continue;

        float tPos[3];
        GetEntPropVector(ent, Prop_Data, "m_vecOrigin", tPos); tPos[2] += 40.0;
        float d = GetVectorDistance(eyePos, tPos);
        if (d > range) continue;

        int slot = -1;
        if (nCand < LSAX_CAND_MAX) slot = nCand++;
        else
        {
            worstSlot = 0;
            for (int k = 1; k < LSAX_CAND_MAX; k++)
                if (candDist[k] > candDist[worstSlot]) worstSlot = k;
            if (d >= candDist[worstSlot]) continue;
            slot = worstSlot;
        }
        cand[slot] = ent;
        candDist[slot] = d;
        candPos[slot] = tPos;
        candIsTank[slot] = 0;
        candIsSI[slot] = 0;
        candIsCommon[slot] = 1;
    }

    if (nCand == 0) return -1;

    int   best = -1;
    float bestScore = -999999.0;
    for (int k = 0; k < nCand; k++)
    {
        float toCand[3];
        MakeVectorFromPoints(eyePos, candPos[k], toCand);
        NormalizeVector(toCand, toCand);
        float dot = GetVectorDotProduct(refDir, toCand);
        if (dot < LSAX_CONE && candDist[k] > LSAX_ANYDIR_R) continue;

        if (!LSAX_HasLos(client, eyePos, candPos[k])) continue;

        float score = range - candDist[k];
        if (dot > LSAX_FRONT_DOT) score += LSAX_FRONT_BONUS;
        if (candIsSI[k])
            score += LSAX_COMBO_BONUS * float(g_iLSACombo[client]);
        if (candIsTank[k])
            score += LSAX_TANK_BONUS + 40.0 * float(g_iLSACombo[client]);
        if (candIsCommon[k])
        {
            int neighbors = 0;
            for (int j = 0; j < nCand; j++)
            {
                if (j == k || !candIsCommon[j]) continue;
                if (GetVectorDistance(candPos[k], candPos[j]) < 250.0) neighbors++;
            }
            score += 120.0 * float(neighbors);
        }

        if (score > bestScore) { bestScore = score; best = cand[k]; }
    }
    return best;
}

// --- EL DESVÍO (guía #1 §8) — probes de HULL (v6.55) ---
void LSAX_Detour(int client, const float refDir[3])
{
    float refAng[3];
    GetVectorAngles(refDir, refAng);

    static const float yawOffs[8] = { 0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 180.0 };
    static const float pitOffs[3] = { 0.0, 35.0, -35.0 };

    float bestDir[3];
    bestDir = refDir;
    float bestDist = -1.0;

    float dMin[3] = { LSAX_HULL_MIN_X, LSAX_HULL_MIN_Y, LSAX_HULL_MIN_Z };
    float dMax[3] = { LSAX_HULL_MAX_X, LSAX_HULL_MAX_Y, LSAX_HULL_MAX_Z };
    float oPos[3];
    GetClientAbsOrigin(client, oPos);

    for (int iy = 0; iy < 8; iy++)
    {
        for (int ip = 0; ip < 3; ip++)
        {
            float ang[3];
            ang[0] = refAng[0] + pitOffs[ip];
            ang[1] = refAng[1] + yawOffs[iy];
            ang[2] = 0.0;
            float dir[3];
            GetAngleVectors(ang, dir, NULL_VECTOR, NULL_VECTOR);

            float dEnd[3];
            dEnd[0] = oPos[0] + dir[0] * LSAX_DETOUR_RAY;
            dEnd[1] = oPos[1] + dir[1] * LSAX_DETOUR_RAY;
            dEnd[2] = oPos[2] + dir[2] * LSAX_DETOUR_RAY;
            float d = LSAX_DETOUR_RAY;
            Handle trace = TR_TraceHullFilterEx(oPos, dEnd, dMin, dMax, MASK_SOLID,
                                                 LSAX_TraceFilter, client);
            if (TR_DidHit(trace))
            {
                if (TR_StartSolid(trace)) d = 0.0;
                else
                {
                    float hitPos[3];
                    TR_GetEndPosition(hitPos, trace);
                    d = GetVectorDistance(oPos, hitPos);
                }
            }
            delete trace;

            if (d > bestDist)
            {
                bestDist = d;
                bestDir = dir;
                if (bestDist >= LSAX_DETOUR_RAY) break;
            }
        }
        if (bestDist >= LSAX_DETOUR_RAY) break;
    }
    g_vLSADetourDir[client] = bestDir;
}

// --- EL EPISODIO DE ATASCO (v6.51/52) ---
bool LSAX_StuckEpisode(int client, const float sPos[3], const float tPos[3], int victim, float now)
{
    g_fLSALastMove[client] = now;
    g_iLSAStuck[client]++;

    if (g_iLSAStuck[client] < LSAX_STUCK_MAX)
    {
        float toVic[3];
        MakeVectorFromPoints(sPos, tPos, toVic);
        NormalizeVector(toVic, toVic);
        LSAX_Detour(client, toVic);
        g_fLSADetourUntil[client] = now + LSAX_DETOUR_WIN;

        float kick[3];
        kick = g_vLSADetourDir[client];
        NormalizeVector(kick, kick);
        ScaleVector(kick, LSAX_DETOUR_KICK);
        TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, kick);

        PrintCenterText(client, "[LSA] ¡Atasco! rodeando...");
        return false;
    }

    float refDir[3], velH[3];
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", velH);
    refDir = velH;
    if (NormalizeVector(refDir, refDir) < 0.1)
    {
        float eyeAng[3];
        GetClientEyeAngles(client, eyeAng);
        GetAngleVectors(eyeAng, refDir, NULL_VECTOR, NULL_VECTOR);
    }
    int next = LSAX_ScanTarget(client, refDir, victim);
    if (next == -1)
    {
        LSAX_End(client, true);
        return true;
    }
    g_iLSATarget[client] = EntIndexToEntRef(next);
    g_iLSAStuck[client] = 0;
    g_iLSABounces[client] = 0;
    g_fLSABounceCd[client] = 0.0;
    g_fLSADeadline[client] = now + LSAX_HIT_T_MIN;
    g_fLSADetourUntil[client] = 0.0;
    PrintCenterText(client, "[LSA] ¡Inalcanzable! siguiente...");
    return true;
}

// --- EL VUELO DE RASTREO (guía #2 — textual del sonic.inc v6.57) ---
void LSAX_Think(int client, float now)
{
    float dt = now - g_fLSALastFrame[client];
    if (dt < LSAX_DT_MIN) dt = LSAX_DT_MIN;
    if (dt > LSAX_DT_MAX) dt = LSAX_DT_MAX;
    g_fLSALastFrame[client] = now;

    int maxHits = g_cvLSAMaxHits.IntValue;
    if (now > g_fLSAHardEnd[client]
        || (maxHits > 0 && g_iLSAHits[client] >= maxHits))
    {
        LSAX_End(client, true);
        return;
    }

    int victim = EntRefToEntIndex(g_iLSATarget[client]);
    bool valid = false;
    if (victim > 0 && IsValidEntity(victim))
    {
        if (victim <= MaxClients)
        {
            if (IsClientInGame(victim) && IsPlayerAlive(victim)) valid = true;
        }
        else valid = (GetEntProp(victim, Prop_Data, "m_iHealth") > 0);
    }
    if (!valid || now > g_fLSADeadline[client])
    {
        float refDir[3], velH[3];
        GetEntPropVector(client, Prop_Data, "m_vecVelocity", velH);
        refDir = velH;
        if (NormalizeVector(refDir, refDir) < 0.1)
        {
            float eyeAng[3];
            GetClientEyeAngles(client, eyeAng);
            GetAngleVectors(eyeAng, refDir, NULL_VECTOR, NULL_VECTOR);
        }
        int next = LSAX_ScanTarget(client, refDir, (valid ? victim : 0));
        if (next == -1 || now > g_fLSADeadline[client])
        {
            LSAX_End(client, true);
            return;
        }
        g_iLSATarget[client] = EntIndexToEntRef(next);
        victim = next;
        g_fLSADeadline[client] = now + LSAX_HIT_T_MIN;
        g_iLSAStuck[client] = 0;
        g_iLSABounces[client] = 0;
    }

    // ===== posición, anticipación y LOS =====
    float sPos[3], tPos[3];
    GetClientAbsOrigin(client, sPos);
    sPos[2] += 20.0;
    LSAX_GetVictimPos(victim, tPos);

    float vVel[3];
    LSAX_GetVictimVel(victim, vVel);
    float leadT = g_cvLSALead.FloatValue;
    if (leadT > LSAX_LEAD_MAX) leadT = LSAX_LEAD_MAX;
    float pred[3];
    pred = tPos;
    pred[0] += vVel[0] * leadT;
    pred[1] += vVel[1] * leadT;
    pred[2] += vVel[2] * leadT;

    float dist = GetVectorDistance(sPos, tPos);

    // ===== detector de atasco =====
    if (GetVectorDistance(sPos, g_vLSALastPos[client]) > LSAX_STUCK_MOVE)
    {
        g_vLSALastPos[client] = sPos;
        g_fLSALastMove[client] = now;
    }
    else if (now - g_fLSALastMove[client] > LSAX_STUCK_TIME)
    {
        if (LSAX_StuckEpisode(client, sPos, tPos, victim, now)) return;
    }

    bool visible = LSAX_HasLos(client, sPos, tPos);
    float base = visible ? LSAX_BASE_SEEN : LSAX_BASE_BLIND;

    float vel[3], heading[3];
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", vel);
    heading = vel;
    float toPred[3];
    MakeVectorFromPoints(sPos, pred, toPred);
    NormalizeVector(toPred, toPred);
    if (NormalizeVector(heading, heading) < 0.01)
        heading = toPred;

    float headingAng[3];
    GetVectorAngles(heading, headingAng);

    // ===== EL CAMPO DE 13 RAYOS + probe de hull + planos =====
    float vSum[3];
    vSum[0] = 0.0; vSum[1] = 0.0; vSum[2] = 0.0;
    float wallN[3]; wallN[0] = 0.0; wallN[1] = 0.0; wallN[2] = 0.0;
    float wallD = 999999.0;
    bool wallNear = false;
    float planes[LSAX_WALL_PLANES][3];
    int planeCount = 0;

    float hMin[3] = { LSAX_HULL_MIN_X, LSAX_HULL_MIN_Y, LSAX_HULL_MIN_Z };
    float hMax[3] = { LSAX_HULL_MAX_X, LSAX_HULL_MAX_Y, LSAX_HULL_MAX_Z };
    float oPos[3];
    GetClientAbsOrigin(client, oPos);
    float hEnd[3];
    hEnd[0] = oPos[0] + heading[0] * LSAX_WALL_PROBE;
    hEnd[1] = oPos[1] + heading[1] * LSAX_WALL_PROBE;
    hEnd[2] = oPos[2] + heading[2] * LSAX_WALL_PROBE;
    Handle htr = TR_TraceHullFilterEx(oPos, hEnd, hMin, hMax, MASK_SOLID,
                                      LSAX_TraceFilter, client);
    if (TR_DidHit(htr) && !TR_StartSolid(htr))
    {
        float hHit[3];
        TR_GetEndPosition(hHit, htr);
        float hd = GetVectorDistance(oPos, hHit);
        float hn[3];
        TR_GetPlaneNormal(htr, hn);
        wallN = hn;
        wallD = hd;
        if (hd < LSAX_WALL_NEAR) wallNear = true;
        if (hd <= LSAX_WALL_PLANE_R && planeCount < LSAX_WALL_PLANES)
            planes[planeCount++] = hn;
    }
    delete htr;

    for (int r = 0; r < 13; r++)
    {
        float ang[3];
        ang[0] = headingAng[0] + g_fLSARays[r][0];
        ang[1] = headingAng[1] + g_fLSARays[r][1];
        ang[2] = 0.0;
        float dir[3];
        GetAngleVectors(ang, dir, NULL_VECTOR, NULL_VECTOR);

        bool hit = false;
        float d = 999999.0;
        float pn[3]; pn[0] = 0.0; pn[1] = 0.0; pn[2] = 0.0;
        Handle trace = TR_TraceRayFilterEx(sPos, dir, MASK_SOLID, RayType_Infinite,
                                           LSAX_TraceFilter, client);
        if (TR_DidHit(trace))
        {
            hit = true;
            float hitPos[3];
            TR_GetEndPosition(hitPos, trace);
            d = GetVectorDistance(sPos, hitPos);
            TR_GetPlaneNormal(trace, pn);
            if (d < wallD)
            {
                wallN = pn;
                wallD = d;
            }
            if (d <= LSAX_WALL_PLANE_R && planeCount < LSAX_WALL_PLANES)
            {
                bool dup = false;
                for (int p = 0; p < planeCount; p++)
                    if (GetVectorDotProduct(pn, planes[p]) > 0.95) { dup = true; break; }
                if (!dup) { planes[planeCount] = pn; planeCount++; }
            }
        }
        delete trace;

        if (hit && d < LSAX_WALL_NEAR) wallNear = true;

        float rbase = wallNear ? base * LSAX_WALL_RANGE : base;
        if (d > rbase) d = rbase;

        float t = -1.0 * LSAX_REPULSION * (rbase - d) / rbase;
        vSum[0] += dir[0] * t;
        vSum[1] += dir[1] * t;
        vSum[2] += dir[2] * t;
    }

    // ===== atracción =====
    float distAttr = (dist < 500.0) ? dist : 500.0;
    float attrT = LSAX_ATTRACTION * (1000.0 - distAttr) / 500.0;
    float attrDir[3];
    if (now < g_fLSADetourUntil[client])
    {
        attrDir = g_vLSADetourDir[client];
        attrT *= 1.5;
    }
    else attrDir = toPred;
    NormalizeVector(attrDir, attrDir);
    vSum[0] += attrDir[0] * attrT;
    vSum[1] += attrDir[1] * attrT;
    vSum[2] += attrDir[2] * attrT;

    // ===== EL RIEL =====
    if (wallNear && g_cvLSAWall.BoolValue && NormalizeVector(wallN, wallN) > 0.5)
    {
        float vn = GetVectorDotProduct(vSum, wallN);
        if (vn < 0.0)
        {
            vn *= (1.0 + LSAX_WALL_MARGIN);
            vSum[0] -= wallN[0] * vn;
            vSum[1] -= wallN[1] * vn;
            vSum[2] -= wallN[2] * vn;
        }
    }

    if (NormalizeVector(vSum, vSum) < 0.001) vSum = toPred;

    // ===== giro acotado =====
    float dotH = GetVectorDotProduct(heading, vSum);
    if (dotH > 1.0) dotH = 1.0;
    if (dotH < -1.0) dotH = -1.0;
    float a = ArcCosine(dotH);
    float amax = LSAX_PI * dt * (wallNear ? LSAX_WALL_TURN : LSAX_TURN);
    if (a > amax) a = amax;
    ScaleVector(vSum, a);

    float newDir[3];
    AddVectors(heading, vSum, newDir);
    if (NormalizeVector(newDir, newDir) < 0.01) newDir = heading;

    // ===== capa de rebote (guía #3) =====
    bool bBounced = false;
    if (g_cvLSABounce.BoolValue && now >= g_fLSABounceCd[client])
    {
        float bDst[3];
        bDst[0] = oPos[0] + newDir[0] * LSAX_BOUNCE_DIST;
        bDst[1] = oPos[1] + newDir[1] * LSAX_BOUNCE_DIST;
        bDst[2] = oPos[2] + newDir[2] * LSAX_BOUNCE_DIST;
        Handle btr = TR_TraceHullFilterEx(oPos, bDst, hMin, hMax, MASK_SOLID,
                                          LSAX_TraceFilter, client);
        if (TR_DidHit(btr) && !TR_StartSolid(btr))
        {
            {
                float n[3];
                TR_GetPlaneNormal(btr, n);
                float nd = GetVectorDotProduct(n, newDir);
                if (nd < 0.0)
                {
                    n[0] *= 2.0 * nd;
                    n[1] *= 2.0 * nd;
                    n[2] *= 2.0 * nd;
                    SubtractVectors(newDir, n, newDir);
                    if (NormalizeVector(newDir, newDir) > 0.01)
                    {
                        g_iLSABounces[client]++;
                        g_fLSABounceCd[client] = now + LSAX_BOUNCE_CD;

                        if (g_iLSABounces[client] > LSAX_BOUNCE_MAX
                            && now >= g_fLSADetourUntil[client])
                        {
                            if (LSAX_StuckEpisode(client, sPos, tPos, victim, now))
                            {
                                delete btr;
                                return;
                            }
                            newDir = g_vLSADetourDir[client];
                            NormalizeVector(newDir, newDir);
                        }
                        else bBounced = true;
                    }
                }
            }
        }
        delete btr;
    }

    // ===== proyección de la velocidad final (v6.54) =====
    if (g_cvLSAWall.BoolValue && planeCount > 0)
    {
        float proj[3]; proj = newDir;
        for (int p = 0; p < planeCount; p++)
        {
            float vd = GetVectorDotProduct(proj, planes[p]);
            if (vd < 0.0)
            {
                vd *= (1.0 + LSAX_WALL_MARGIN);
                proj[0] -= planes[p][0] * vd;
                proj[1] -= planes[p][1] * vd;
                proj[2] -= planes[p][2] * vd;
            }
        }
        if (NormalizeVector(proj, proj) > 0.01) newDir = proj;
    }

    float flightSpeed = g_cvLSASpeed.FloatValue;
    if (flightSpeed < LSAX_SPEED_MIN) flightSpeed = LSAX_SPEED_MIN;
    flightSpeed += LSAX_COMBO_SPD * float(g_iLSACombo[client]);
    if (bBounced) flightSpeed *= LSAX_BOUNCE_KEEP;
    ScaleVector(newDir, flightSpeed);

    // ===== nudge de 5u (Silvers) =====
    bool nudged = false;
    if (g_cvLSAWall.BoolValue && wallD < LSAX_WALL_NUDGE
        && NormalizeVector(wallN, wallN) > 0.5)
    {
        float npos[3];
        npos[0] = sPos[0] + wallN[0] * LSAX_WALL_NUDGE_U;
        npos[1] = sPos[1] + wallN[1] * LSAX_WALL_NUDGE_U;
        npos[2] = sPos[2] + wallN[2] * LSAX_WALL_NUDGE_U;
        Handle ntr = TR_TraceRayFilterEx(sPos, npos, MASK_SOLID, RayType_EndPoint,
                                         LSAX_TraceFilter, client);
        if (!TR_DidHit(ntr))
        {
            TeleportEntity(client, npos, NULL_VECTOR, newDir);
            nudged = true;
        }
        delete ntr;
    }
    if (!nudged) TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, newDir);

    // la persecución de la cámara (ya movido Sonic)
    LSAX_CamThink(client);

    // ===== EL GOLPE =====
    float hitR = LSAX_HIT_R;
    if (victim <= MaxClients && GetEntProp(victim, Prop_Send, "m_zombieClass") == 8)
        hitR = LSAX_HIT_R_TANK;

    if (dist <= hitR)
        LSAX_ChainHit(client, victim, tPos, now);
}

// --- EL GOLPE Y LA CADENA (guía #1 §6) — hitPos se mantiene en la
// firma por fidelidad al sonic.inc (el suite lo usa para el FX) ---
void LSAX_ChainHit(int client, int victim, const float hitPos[3], float now)
{
    #pragma unused hitPos
    float dmg = g_cvLSADmg.FloatValue;
    if (dmg <= 0.0) dmg = 65.0;

    // aislado: daño DIRECTO por SDKHooks (sin tabla del manager;
    // witch x2 como el suite)
    if (victim > MaxClients)
    {
        char cls[16];
        GetEntityClassname(victim, cls, sizeof(cls));
        if (StrEqual(cls, "witch")) dmg *= 2.0;
    }

    // el "estatua" del suite era el OM_Stun del manager; aislado: el
    // congelado NATIVO corto (m_flFrozenTime) — el juggling visual
    // del objetivo clavado en el aire se mantiene para el experimento
    if (victim <= MaxClients)
    {
        if (HasEntProp(victim, Prop_Send, "m_frozen"))
            SetEntProp(victim, Prop_Send, "m_frozen", 1, 1);
    }

    SDKHooks_TakeDamage(victim, client, client, dmg, DMG_CLUB, -1);

    EmitSoundToClient(client, "ui/hit.wav", client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);

    g_iLSACombo[client]++;
    if (g_iLSACombo[client] > LSAX_COMBOMAX) g_iLSACombo[client] = LSAX_COMBOMAX;
    g_iLSAHits[client]++;
    float tHit = LSAX_HIT_T_MIN + LSAX_HIT_T_STEP * float(g_iLSACombo[client]);
    if (tHit > LSAX_HIT_T_MAX) tHit = LSAX_HIT_T_MAX;
    g_fLSADeadline[client] = now + tHit;

    // la estela por cadena (TE BeamFollow — NO fiable, temporal)
    if (g_iBeamSprite > 0)
    {
        int trailColor[4] = {255, 215, 0, 200};
        if (g_iLSACombo[client] >= 6)      { trailColor[0] = 255; trailColor[1] = 250; trailColor[2] = 210; }
        else if (g_iLSACombo[client] >= 3) { trailColor[0] = 255; trailColor[1] = 235; trailColor[2] = 120; }
        TE_SetupBeamFollow(client, g_iBeamSprite, 0, 0.5, 7.0, 7.0, 0, trailColor);
        TE_SendToAll();
    }

    PrintCenterText(client, "[*] LSA x%d! (aislado)", g_iLSAHits[client]);

    // EL SIGUIENTE
    float refDir[3], velH[3];
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", velH);
    refDir = velH;
    if (NormalizeVector(refDir, refDir) < 0.1)
    {
        float eyeAng[3];
        GetClientEyeAngles(client, eyeAng);
        GetAngleVectors(eyeAng, refDir, NULL_VECTOR, NULL_VECTOR);
    }
    int next = LSAX_ScanTarget(client, refDir, victim);
    if (next == -1)
    {
        LSAX_End(client, true);
        return;
    }
    g_iLSATarget[client] = EntIndexToEntRef(next);
    g_iLSAStuck[client] = 0;
    g_iLSABounces[client] = 0;
}

// --- LA SALIDA (guía #1 §9: TODA salida limpia TODO) — natural se
// mantiene por fidelidad al sonic.inc (el suite lo usa para el FX) ---
void LSAX_End(int client, bool natural)
{
    #pragma unused natural
    if (!g_bLSA[client]) return;

    // LA CÁMARA se restaura PRIMERO
    LSAX_CamEnd(client);

    g_bLSA[client] = false;
    g_iLSATarget[client] = -1;
    g_fLSADeadline[client] = 0.0;
    g_iLSAStuck[client] = 0;
    g_fLSADetourUntil[client] = 0.0;
    g_iLSABounces[client] = 0;
    g_fLSABounceCd[client] = 0.0;
    g_fLSAHardEnd[client] = 0.0;

    if (IsClientInGame(client))
    {
        SetEntityMoveType(client, MOVETYPE_WALK);
        SetEntProp(client, Prop_Data, "m_CollisionGroup", 5);
        SetEntProp(client, Prop_Send, "m_CollisionGroup", 5);

        if (g_bLSACollideSaved[client])
        {
            SetEntProp(client, Prop_Data, "m_MoveCollide", g_iLSAOldCollide[client]);
            g_bLSACollideSaved[client] = false;
        }

        if (IsPlayerAlive(client))
        {
            // el saltito de salida del SRB2
            float vel[3];
            GetEntPropVector(client, Prop_Data, "m_vecVelocity", vel);
            float eyeAng[3], fwd[3];
            GetClientEyeAngles(client, eyeAng);
            GetAngleVectors(eyeAng, fwd, NULL_VECTOR, NULL_VECTOR);
            vel[0] = -fwd[0] * 200.0;
            vel[1] = -fwd[1] * 200.0;
            vel[2] = LSAX_EXIT_LIFT;
            TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, vel);
        }
    }

    // el hook de vuelo se desmonta (la cadena murió)
    SDKUnhook(client, SDKHook_PreThink, LSAX_PreThink);
    g_bLSACamHooked[client] = false;
}

void LSAX_ClearState(int client)
{
    g_bLSA[client] = false;
    g_iLSATarget[client] = -1;
    g_iLSAHits[client] = 0;
    g_iLSACombo[client] = 0;
    g_fLSADeadline[client] = 0.0;
    g_fLSAHardEnd[client] = 0.0;
    g_iLSAStuck[client] = 0;
    g_fLSADetourUntil[client] = 0.0;
    g_iLSABounces[client] = 0;
    g_fLSABounceCd[client] = 0.0;
    g_bLSACollideSaved[client] = false;
    g_iLSACamEnt[client] = 0;
    if (g_bLSACamHooked[client])
    {
        SDKUnhook(client, SDKHook_PreThink, LSAX_PreThink);
        g_bLSACamHooked[client] = false;
    }
}

void LSAX_ForceEnd(int client)
{
    if (!g_bLSA[client]) return;
    LSAX_End(client, false);
}

// ============================================================================
//  LA CÁMARA v6.56/57 — EL CORAZÓN DEL EXPERIMENTO (textual del sonic.inc)
// ============================================================================

// v6.57: EL WRAPPER — 1 solo SetClientViewEntity REAL en este plugin.
// Cada llamada = 1 SVC_SetView FIABLE en el canal del cliente. Contadores:
// chain (se resetea por cadena, esperado 2) + writes (total desde load).
void LSAX_SetView(int client, int viewEnt)
{
    g_iLSAViewWrites++;
    g_iLSAViewChain++;
    SetClientViewEntity(client, viewEnt);
}

// el arranque: nace EN EL OJO del jugador y easea hacia afuera
void LSAX_CamStart(int client)
{
    if (!g_cvLSACam.BoolValue) return;

    // v6.57: hardening — cámara huérfana previa se mata ANTES
    if (g_iLSACamEnt[client] != 0)
    {
        int old = EntRefToEntIndex(g_iLSACamEnt[client]);
        if (old > 0 && IsValidEntity(old))
            AcceptEntityInput(old, "Kill");
        g_iLSACamEnt[client] = 0;
        if (IsClientInGame(client))
        {
            SetEntProp(client, Prop_Send, "m_bDrawViewmodel", g_bLSACamVM[client]);
            LSAX_SetView(client, client);
        }
    }

    g_bLSACamVM[client] = GetEntProp(client, Prop_Send, "m_bDrawViewmodel");
    if (g_bLSACamVM[client] != 0)
        SetEntProp(client, Prop_Send, "m_bDrawViewmodel", 0);

    int cam = CreateEntityByName("info_target");
    if (cam == -1) return;
    DispatchSpawn(cam);
    SetEdictFlags(cam, GetEdictFlags(cam) | FL_EDICT_ALWAYS);

    float eyePos[3], eyeAng[3];
    GetClientEyePosition(client, eyePos);
    GetClientEyeAngles(client, eyeAng);
    TeleportEntity(cam, eyePos, eyeAng, NULL_VECTOR);

    g_vLSACamPos[client] = eyePos;
    g_iLSACamEnt[client] = EntIndexToEntRef(cam);

    g_iLSAViewChain = 0;

    SetEntProp(client, Prop_Send, "m_iFOV", LSAX_CAM_FOV);
    SetEntProp(client, Prop_Send, "m_iFOVStart", LSAX_CAM_FOV);

    LSAX_SetView(client, cam);
}

// el think: persecución LENTA detrás del rumbo (TeleportEntity = delta
// NO fiable; el FOV solo si difiere — el fix v6.56 textual)
void LSAX_CamThink(int client)
{
    if (g_iLSACamEnt[client] == 0) return;
    int cam = EntRefToEntIndex(g_iLSACamEnt[client]);
    if (cam <= 0 || !IsValidEntity(cam)) return;

    float sPos[3], sVel[3];
    GetClientAbsOrigin(client, sPos);
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", sVel);

    float dir[3];
    dir = sVel;
    if (NormalizeVector(dir, dir) < 0.01) return;

    float want[3];
    want[0] = sPos[0] - dir[0] * LSAX_CAM_DIST;
    want[1] = sPos[1] - dir[1] * LSAX_CAM_DIST;
    want[2] = sPos[2] + LSAX_CAM_HEIGHT;

    g_vLSACamPos[client][0] += (want[0] - g_vLSACamPos[client][0]) * LSAX_CAM_LERP;
    g_vLSACamPos[client][1] += (want[1] - g_vLSACamPos[client][1]) * LSAX_CAM_LERP;
    g_vLSACamPos[client][2] += (want[2] - g_vLSACamPos[client][2]) * LSAX_CAM_LERP;

    float look[3];
    look[0] = sPos[0] + sVel[0] * LSAX_CAM_LEAD;
    look[1] = sPos[1] + sVel[1] * LSAX_CAM_LEAD;
    look[2] = sPos[2] + sVel[2] * LSAX_CAM_LEAD;

    float camDir[3];
    MakeVectorFromPoints(g_vLSACamPos[client], look, camDir);
    float camAng[3];
    GetVectorAngles(camDir, camAng);
    camAng[2] = 0.0;

    TeleportEntity(cam, g_vLSACamPos[client], camAng, NULL_VECTOR);

    if (GetEntProp(client, Prop_Send, "m_iFOV") != LSAX_CAM_FOV)
        SetEntProp(client, Prop_Send, "m_iFOV", LSAX_CAM_FOV);
    if (GetEntProp(client, Prop_Send, "m_iFOVStart") != LSAX_CAM_FOV)
        SetEntProp(client, Prop_Send, "m_iFOVStart", LSAX_CAM_FOV);
}

// la salida: restaura TODO — por el WRAPPER (contada)
void LSAX_CamEnd(int client)
{
    if (g_iLSACamEnt[client] == 0) return;

    int cam = EntRefToEntIndex(g_iLSACamEnt[client]);
    if (cam > 0 && IsValidEntity(cam))
        AcceptEntityInput(cam, "Kill");
    g_iLSACamEnt[client] = 0;

    g_vLSACamPos[client][0] = 0.0;
    g_vLSACamPos[client][1] = 0.0;
    g_vLSACamPos[client][2] = 0.0;

    if (IsClientInGame(client))
    {
        LSAX_SetView(client, client);

        SetEntProp(client, Prop_Send, "m_bDrawViewmodel", g_bLSACamVM[client]);

        SetEntProp(client, Prop_Send, "m_iFOV", 0);
        SetEntProp(client, Prop_Send, "m_iFOVStart", 0);
    }
    g_bLSACamVM[client] = 1;
}

// ============================================================================
//  NATIVES DEL BRIDGE (las que consume el manager 119-LB)
// ============================================================================
public int Native_TryAbility4(Handle plugin, int numParams)
{
    int client = GetNativeCell(1);
    if (client < 1 || client > MaxClients) return false;
    return LSAX_TryStart(client);
}

public int Native_ForceEnd(Handle plugin, int numParams)
{
    int client = GetNativeCell(1);
    if (client < 1 || client > MaxClients) return 0;
    LSAX_ForceEnd(client);
    return 0;
}

public int Native_IsActive(Handle plugin, int numParams)
{
    int client = GetNativeCell(1);
    if (client < 1 || client > MaxClients) return false;
    return g_bLSA[client];
}

public int Native_CamStat(Handle plugin, int numParams)
{
    SetNativeCellRef(1, g_iLSAViewWrites);
    SetNativeCellRef(2, g_iLSAViewChain);
    return 0;
}

// ============================================================================
//  COMANDOS: EL MEDIDOR
// ============================================================================
public Action Cmd_LSACamStat(int client, int args)
{
    ReplyToCommand(client, "[LSA-aislado] escrituras de vista (SVC_SetView FIABLE): total %d | cadena actual %d — VEREDICTO: %s (2 por cadena = SANA; >2 = algo escribe la vista por frame = bug v6.50 de vuelta)", g_iLSAViewWrites, g_iLSAViewChain,
        g_iLSAViewChain <= 1 ? "CADENA ABIERTA/EN VUELO (normal)" : (g_iLSAViewChain == 2 ? "SANA — ciclo exacto (1 montar + 1 devolver)" : "ALERTA — escrituras extra"));
    return Plugin_Handled;
}

public Action Cmd_LSATest(int client, int args)
{
    if (client < 1 || !IsClientInGame(client))
    {
        ReplyToCommand(client, "[LSA-aislado] solo desde el juego");
        return Plugin_Handled;
    }
    bool ok = LSAX_TryStart(client);
    ReplyToCommand(client, "[LSA-aislado] activación: %s", ok ? "ARRANCÓ" : "no pasó los gates (sin objetivo / CD / ya vuela)");
    return Plugin_Handled;
}
