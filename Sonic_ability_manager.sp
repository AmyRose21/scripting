#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <clientprefs>
#include <left4dhooks>
#include <sdktools_trace>

// v4.05.00 (2026-12-14) — LA PROTECCION DE CORNISA + LA PASIVA DE METAL:
// pedido del owner "nueva pasiva de metal (auto destruccion al morir 1
// sola vida) es decir metal solo tendra una vida si cae incapacitado Se
// auto destruira pero... debemos desactivar el agarre de corniza ya que
// el agarre de corniza lo deja incapacitado y podria autodestruirse por
// nada. tenemos la fuente podemos hacer una proteccion contra eso no? y
// para el resto de personajes avatares ya que es un fastidio que este se
// agarre de la corniza cuando no deberia hacerlo". DOS PIEZAS: [A] el
// forward L4D_OnLedgeGrabbed (left4dhooks, ya cargado en el server)
// devuelve Plugin_Handled para cualquier cliente con personaje del suite
// -> el agarre de cornisa queda BLOQUEADO para los 14 personajes
// (convar om_ledge_block, default 1, auto-guardado en Sonic_Suite.cfg);
// [B] Metal.inc v6.1-OM: la pasiva "UNA SOLA VIDA" — Metal no tiene
// estado de incapacitado, si el motor lo deja incap por cualquier camino
// se AUTO-DESTRUYE (muerte + explosion). La cornisa bloqueada es parte
// de esa pasiva: colgarse "por nada" y caer incapcitado dispararia la
// autodestruccion sin sentido. CERO cambios de movilidad, dano, FSM ni
// habilidades: solo el forward nuevo + el chequeo general de incap.
// v4.04.20 (2026-12-13) — EL ÁREA VIVA DEL LSA: reporte del owner
// "el LSA se detiene a veces prematuramente... literalmente tiene
// enemigos y se detiene prematuramente; se supone que después del 1
// golpe ya este detectaría a todos los que estén en el área". El
// diagnóstico encontró TRES causas actuando JUNTAS (todas en sonic.inc,
// LSA v6.58-OM): [1] LA CLÁUSULA ASESINA del re-enganche — el check
// "next == -1 || now > deadline" mataba la cadena AUNQUE la búsqueda
// ya hubiera encontrado al siguiente con línea de vista (el objetivo
// encontrado se tiraba a la basura); ahora deadline vencido = SIGUIENTE
// con presupuesto fresco, como el skip anti-stall; [2] EL CONO DURANTE
// LA CADENA — la búsqueda seguía filtrando por el cono de 56° con el
// RUMBO DE VUELO como referencia: todo objetivo lateral/trasero a >200u
// era INVISIBLE para la cadena viva (moría con la horda al lado); ahora
// el cono SOLO apunta la ACTIVACIÓN (la vista del jugador), con la
// cadena viva la búsqueda es EN EL ÁREA (rango + LOS filtran, el
// FRONT_BONUS mantiene el flujo); [3] EL HARD-END de 12s se armaba UNA
// vez en la activación — una racha viva en horda grande moría a los 12s
// con objetivos a la vista; ahora se paga POR GOLPE (12s SIN conectar =
// fin; sonicom_lsa_maxhits sigue acotando el total). El plugin aislado
// Sonic_LSA.sp lleva los mismos 3 fixes (v1.1-aislado) para que ambas
// copias queden sincronizadas.
// v4.04.10 (2026-12-13) — EL HIDE, VERIFICABLE: el owner instalo la
// 4.03.00-todos y pidio "la funcion de ocultar las armas cuando estoy
// en avatar — es lo unico que me falta". AUDITORIA COMPLETA: el modulo
// AvatarHide YA vive cableado en la 4.03.00 (include tras los
// personajes + Init antes del AutoExecConfig + OnCharSignal en
// FireCharSignal + latido 0.2s que lee el estado REAL de los props de
// avatar) y esta compilado dentro del smx (verificado forense -z0:
// avatarhide_enable / sm_avatarhide / AvatarHide_RefAlive presentes).
// LO QUE FALTABA ERA VERLO: el sm_sjsver de la 4.0 habia perdido TODAS
// las sondas del 3.77.x — el owner no tenia forma de confirmar que el
// modulo estaba vivo. ESTA BUILD: [1] SONDAS RESTAURADAS en sm_sjsver
// (AvatarHide + PathSense + CST-Guard + Music Director, el set
// completo del 3.77.129, patron v3.77.57/.66/.67); [2] "avatarhide_"
// agregado a g_sSuitePrefixes: avatarhide_enable / avatarhide_viewmodel
// ahora se AUTO-GUARDAN en Sonic_Suite.cfg (ni en el 3.77.x estaban:
// un cambio en caliente se perdia al reiniciar); [3] AVATARHIDE_VERSION
// v1.3 -> v1.4-OM: la sonda debe decir "v1.4-OM" (regla anti-smx-viejo).
// CERO logica del hide tocada: el include es byte a byte el que
// funcionaba en el 3.77.x (solo el string de version y su cabecera).
#define PLUGIN_VERSION "4.06.04-netlean"   // Task 90: LSA de martillo de verdad (Amy v114-OM: comunes alimentan la cadena + scan propio centrado en el martillo + banner 3 vías; sonic v6.61-OM: blindaje del scan del LSA)

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
    name = "Sonic Jump Survivors Manager",
    author = "OM Suite",
    description = "Sonic (EVA/anillos) + Amy + Metal Sonic + medidor de flow",
    version = PLUGIN_VERSION,
    url = ""
};

#define MAX_SOUNDS 4
#define INVALID_SOUND_INDEX -1
#define MAX_CHARS 14
#define INVALID_CHAR_INDEX -1
#define SONIC_INDEX       0
#define TAILS_INDEX       1
#define KNUCKLES_INDEX    2
#define AMY_INDEX         3
#define SALLY_INDEX       4
#define SHADOW_INDEX      5
#define ROUGE_INDEX       6
#define CREAM_INDEX       7
#define METALSONIC_INDEX  8
#define EGGMAN_INDEX      9
#define SAGE_INDEX        10
#define BLAZE_INDEX       11
#define SILVER_INDEX      12
#define KOLOSSOS_INDEX    13

// v3.60 (R28): sets prestados de Sage (clase ADM) — ANTES de los includes
// (Sage.inc/Rouge.inc/Cream.inc los usan en sus propios guards)
#define SAGESET_NONE  -1
#define SAGESET_AMY   0
#define SAGESET_CREAM 1
#define SAGESET_SALLY 2
#define SAGESET_ROUGE 3

public char g_SoundPaths[MAX_SOUNDS][PLATFORM_MAX_PATH] = {
    "mobius/sfx/saltos/jumpSonic1.mp3",
    "mobius/sfx/saltos/jumpSonic2.mp3",
    "mobius/sfx/saltos/jumpSonicCD.mp3",
    "mobius/sfx/saltos/jumpSonicSRB2.mp3"
};
public char g_SoundNames[MAX_SOUNDS][] = { "Sonic 1", "Sonic 2", "Sonic CD", "Sonic SRB2" };

public char g_CharNames[MAX_CHARS][] = {
    "Sonic", "Tails", "Knuckles", "Amy", "Sally", "Shadow", "Rouge", "Cream",
    "Metal Sonic", "Dr. Eggman", "Sage", "Blaze", "Silver", "Kolossos"
};
public const char g_sCstCharKeys[MAX_CHARS][] = {
    "sonic", "tails", "knuckles", "amy", "sally", "shadow", "rouge",
    "cream", "metal_sonic", "eggman", "sage", "blaze", "silver", "kolossos"
};

public int g_iPlayerCharIdx[MAXPLAYERS + 1];
public int g_iSageActiveSet[MAXPLAYERS + 1];
public bool  g_bSageGiftWater[MAXPLAYERS + 1];
public bool  g_bSageGiftFire[MAXPLAYERS + 1];
public float g_fSageGiftWaterEnd[MAXPLAYERS + 1];
public float g_fSageGiftFireEnd[MAXPLAYERS + 1];
int g_iCharTakenBy[MAX_CHARS];
ConVar g_cvOMGhostSweep;         // v4.06: barrido de survivors fantasma
bool   g_bOMGhostSweepDone;      // v4.06: un barrido por ronda
Handle g_hCharCookie;
StringMap g_mCharOwner;
char g_sOwnersFile[PLATFORM_MAX_PATH];
GlobalForward g_fwdOnCharacterChanged;
bool g_bSonicHeroMode[MAXPLAYERS + 1];

ConVar g_cvSJEnable, g_cvSJVolume, g_cvSJCooldown, g_cvSonicBoost, g_cvVelZMin;
ConVar g_cvOMAirControl, g_cvOMAirImpulse, g_cvOMAirAccel, g_cvOMAirMax;
float g_flNextAllowed[MAXPLAYERS + 1];
int g_iPlayerSoundIdx[MAXPLAYERS + 1];
Handle g_hSoundCookie;

int g_iOff_Incapacitated = -1;
int g_iOff_PounceAttacker = -1;
int g_iOff_TongueOwner = -1;
int g_iOff_JockeyAttacker = -1;
int g_iOff_PummelAttacker = -1;
int g_iOff_CarryAttacker = -1;
int g_iOff_LaggedMovement = -1;
int g_iOff_Velocity = -1;

ConVar g_cvCharSwitch[MAX_CHARS];
ConVar g_cvOMMaster;
ConVar g_cvOMFlowBudget;

ConVar g_cvOMHud;
ConVar g_cvOMHudInterval;
ConVar g_cvLedgeBlock;   // v4.05: PROTECCION DE CORNISA (om_ledge_block)
Handle g_hOMHudTimer = null;
char   g_sOMHudLast[MAXPLAYERS + 1][256];
int    g_iOMHudTick = 0;
bool   g_bOMHudSent[MAXPLAYERS + 1];

bool g_bOMSpawned[MAXPLAYERS + 1];
bool g_bOMMenuPending[MAXPLAYERS + 1];

ConVar g_cvSCPausa;
ConVar g_cvSCPausaSalida;
ConVar g_cvSCPausaConexion;
ConVar g_cvSCPausaMin;
ConVar g_cvSCPausaAviso;
bool   g_bSCLeftStart   = false;
float  g_fSCLastSCPulse = -100.0;
bool   g_bSCConnPulsed[MAXPLAYERS + 1];

bool SuiteCfg_IsOurs(const char[] name);

int g_iSoloHostClient = -1;
AdminId g_iSoloAdminId = INVALID_ADMIN_ID;

bool Sonic_AnyRealClient()
{
    for (int i = 1; i <= MaxClients; i++)
        if (IsClientInGame(i) && !IsFakeClient(i))
            return true;
    return false;
}

bool Sonic_IsSoloHost(int client)
{
    return (!IsDedicatedServer() && client > 0 && client <= MaxClients
            && client == g_iSoloHostClient && IsClientInGame(client));
}

int Sonic_FindLocalHostClient()
{
    if (IsDedicatedServer()) return -1;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || IsFakeClient(i)) continue;
        char ip[40];
        if (GetClientIP(i, ip, sizeof(ip))
            && (StrEqual(ip, "loopback") || StrEqual(ip, "local")
                || StrEqual(ip, "localhost") || StrContains(ip, "127.0.") == 0))
            return i;
        char auth[64];
        if (GetClientAuthId(i, AuthId_Engine, auth, sizeof(auth))
            && (StrEqual(auth, "LOOPBACK") || StrEqual(auth, "LOCAL")))
            return i;
    }

    if (g_iSoloHostClient > 0 && g_iSoloHostClient <= MaxClients
        && IsClientInGame(g_iSoloHostClient))
        return g_iSoloHostClient;

    int best = -1, bestUid = 0x7FFFFFFF;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || !IsFakeClient(i)) continue;
        if (GetClientTeam(i) != 2) continue;
        int uid = GetClientUserId(i);
        if (uid > 0 && uid < bestUid) { bestUid = uid; best = i; }
    }
    if (best > 0) return best;

    for (int i = 1; i <= MaxClients; i++)
        if (IsClientInGame(i) && IsFakeClient(i))
            return i;
    return -1;
}

int Sonic_SoloClient(int client)
{

    if (client > 0 && client <= MaxClients && IsClientInGame(client))
    {
        if (!IsFakeClient(client)) return client;

        if (!IsDedicatedServer() && !Sonic_AnyRealClient())
        {
            g_iSoloHostClient = client;
            return client;
        }
        return 0;
    }

    if (client == 0 && !IsDedicatedServer())
        return Sonic_FindLocalHostClient();
    return 0;
}

void Sonic_SoloGrantRoot(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)) return;
    AdminId aid = GetUserAdmin(client);
    if (aid != INVALID_ADMIN_ID)
    {
        if (!GetAdminFlag(aid, Admin_Root, Access_Effective))
            SetAdminFlag(aid, Admin_Root, true);
        return;
    }
    if (g_iSoloAdminId == INVALID_ADMIN_ID)
        g_iSoloAdminId = CreateAdmin("sonic_solohost");
    if (g_iSoloAdminId != INVALID_ADMIN_ID)
        SetUserAdmin(client, g_iSoloAdminId, true);
}

void Sonic_SafeSetCookie(int client, Handle cookie, const char[] value)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)) return;
    if (!AreClientCookiesCached(client)) return;
    SetClientCookie(client, cookie, value);
}

#define IsValidClient(%1) (%1 > 0 && %1 <= MaxClients && IsClientInGame(%1) && (!IsFakeClient(%1) || Sonic_IsSoloHost(%1)))
#define IsSurvivor(%1) (GetClientTeam(%1) == 2)

public Action T_SonicSoloWatchdog(Handle timer)
{
    if (IsDedicatedServer()) return Plugin_Stop;

    if (g_iSoloHostClient < 1 || g_iSoloHostClient > MaxClients
        || !IsClientInGame(g_iSoloHostClient))
        g_iSoloHostClient = Sonic_FindLocalHostClient();

    if (g_iSoloHostClient > 0) Sonic_SoloGrantRoot(g_iSoloHostClient);
    return Plugin_Continue;
}

public void Event_SoloPlayerBotReplace(Event event, const char[] name, bool dontBroadcast)
{
    if (IsDedicatedServer() || Sonic_AnyRealClient()) return;
    int pl = GetClientOfUserId(event.GetInt("player"));
    if (pl > 0 && pl <= MaxClients && IsClientInGame(pl) && IsFakeClient(pl))
    {
        g_iSoloHostClient = pl;
        Sonic_SoloGrantRoot(pl);
        return;
    }
    int bot = GetClientOfUserId(event.GetInt("bot"));
    if (bot > 0 && bot <= MaxClients && IsClientInGame(bot) && IsFakeClient(bot))
    {
        g_iSoloHostClient = bot;
        Sonic_SoloGrantRoot(bot);
    }
}

public void OnClientConnected(int client)
{

    if (g_iSoloHostClient == client) g_iSoloHostClient = -1;
}

public void OnClientPostAdminCheck(int client)
{

    if (!IsDedicatedServer() && IsFakeClient(client) && !Sonic_AnyRealClient())
    {
        if (g_iSoloHostClient < 1 || g_iSoloHostClient > MaxClients
            || !IsClientInGame(g_iSoloHostClient))
            g_iSoloHostClient = Sonic_FindLocalHostClient();
        if (g_iSoloHostClient > 0) Sonic_SoloGrantRoot(g_iSoloHostClient);
    }
}

#include <OM_Net>
#include <OM_Stun>
#include <colors>
#include <SBar>
#include <Speed_sonic>
#include <Tails>
#include <sonic>
#include <Metal>
#include <Witch_Flight>
#include <SI_Stagger>
#include <Knuckles>
#include <Amy>
#include <Sally>
#include <Shadow>
// v4.03: helper de vectores compartido por los kits (SourcePawn no trae
// CopyVector nativo; una sola definicion para Blaze/Silver/Cream/Eggman —
// ANTES de sus includes, la posicion del v3.77.71 restaurada)
stock void OM_KitCopyVector(const float src[3], float dst[3])
{
    dst[0] = src[0]; dst[1] = src[1]; dst[2] = src[2];
}
#define CopyVector OM_KitCopyVector

#include <Cream>
#include <Eggman>
#include <Blaze>
#include <Silver>
#include <Kolossos>
#include <Rouge>
#include <Sage>
#include <Doll_System>
#include <cstguard>
#include <PathSense>
#include <AvatarHide>

stock bool IsClientSageAllowed(int client) { return CheckCommandAccess(client, "sj_sage", ADMFLAG_GENERIC); }
// v4.03: implementacion REAL restaurada del 3.77.x (el 4.0 la tenia de
// stub vacio): el MODO IMPARABLE de Sonic (OnGameFrame, Amy en peligro)
// aparta a los comunes en radio 120 — la mitad fisica de la furia de Amy.
void Sonic_PushCommons(int client)
{
    float pos[3]; GetClientAbsOrigin(client, pos);
    float radius = 120.0;

    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "infected")) != -1)
    {
        if (!IsValidEntity(entity)) continue;
        float zPos[3]; GetEntPropVector(entity, Prop_Send, "m_vecOrigin", zPos);
        if (GetVectorDistance(pos, zPos) <= radius)
        {
            float push[3]; MakeVectorFromPoints(pos, zPos, push); NormalizeVector(push, push); ScaleVector(push, 300.0); push[2] = 150.0;
            TeleportEntity(entity, NULL_VECTOR, NULL_VECTOR, push);
        }
    }
}
stock bool OM_CharEnabled(int idx)
{
    if (g_cvOMMaster == null || !g_cvOMMaster.BoolValue) return false;
    if (idx < 0 || idx >= MAX_CHARS) return false;
    if (g_cvCharSwitch[idx] == null) return false;
    return g_cvCharSwitch[idx].BoolValue;
}
stock bool OM_CharSelectable(int idx)
{
    if (!OM_CharEnabled(idx)) return false;
    if (g_CharNames[idx][0] == '\0') return false;
    return true;
}

public void AddSoundToDownloadsAndPrecache(const char[] soundPath)
{
    char fullPath[PLATFORM_MAX_PATH];
    Format(fullPath, sizeof(fullPath), "sound/%s", soundPath);
    if (FileExists(fullPath, true))
    {
        AddFileToDownloadsTable(fullPath);
    }
    PrecacheSound(soundPath, true);
}

#define OMFLOW_MSGS 12
#define OMFLOW_MSGNAME_MAX 24
#define OMFLOW_WINDOW 10.0

static const char g_sOMFlowMsgs[OMFLOW_MSGS][OMFLOW_MSGNAME_MAX] = {
    "SayText2", "SayText", "HintText", "KeyHintText", "VGUIMenu",
    "Shake", "Fade", "PrintCenterText", "HudMsg", "GeoVGUI", "VoiceSubtitle", "GameTitle"
};

int   g_iOMFlowBytes[OMFLOW_MSGS][MAXPLAYERS + 1];
int   g_iOMFlowCount[OMFLOW_MSGS][MAXPLAYERS + 1];
float g_fOMFlowLastWindow[MAXPLAYERS + 1];
int   g_iOMFlowWindowBytes[MAXPLAYERS + 1];

UserMsg g_umOMFlow[OMFLOW_MSGS];

public Action OM_FlowHook(UserMsg msg_id, BfRead msg, const int[] players, int playersNum, bool reliable, bool init)
{
    if (playersNum <= 0) return Plugin_Continue;
    int sz = 0;
    if (msg != INVALID_HANDLE) sz = BfGetNumBytesLeft(msg);
    for (int p = 0; p < playersNum; p++)
    {
        int c = players[p];
        if (c < 1 || c > MaxClients) continue;
        for (int m = 0; m < OMFLOW_MSGS; m++)
        {
            if (g_umOMFlow[m] == msg_id)
            {
                g_iOMFlowBytes[m][c] += sz;
                g_iOMFlowCount[m][c] += 1;
                g_iOMFlowWindowBytes[c] += sz;
                break;
            }
        }
    }
    return Plugin_Continue;
}

void OM_FlowInit()
{
    for (int m = 0; m < OMFLOW_MSGS; m++)
    {
        g_umOMFlow[m] = GetUserMessageId(g_sOMFlowMsgs[m]);
        if (g_umOMFlow[m] != INVALID_MESSAGE_ID)
            HookUserMessage(g_umOMFlow[m], OM_FlowHook);
    }
}
public Action Cmd_OMFlow(int client, int args)
{
    char buf[2048];
    int n = 0;
    n += Format(buf[n], sizeof(buf)-n, "[OM Flow] === MEDIDOR DE FLUJO (usermessages, %ds ventana) ===\n", OMFLOW_WINDOW);
    float now = GetEngineTime();
    float budget = (g_cvOMFlowBudget != null) ? g_cvOMFlowBudget.FloatValue : 2.0;
    int shown = 0;
    char nm[32];
    for (int c = 1; c <= MaxClients; c++)
    {
        if (!IsClientInGame(c)) continue;
        float win = now - g_fOMFlowLastWindow[c];
        if (win < 0.5) win = 0.5;
        int wb = g_iOMFlowWindowBytes[c];
        float bps = float(wb) / win;
        float kbps = bps / 1024.0;
        float pct = (budget > 0.0) ? (kbps / budget) * 100.0 : 0.0;
        int chatB = g_iOMFlowBytes[0][c] + g_iOMFlowBytes[1][c];
        int hudB  = g_iOMFlowBytes[2][c] + g_iOMFlowBytes[3][c];
        int fxB   = g_iOMFlowBytes[5][c] + g_iOMFlowBytes[6][c];
        GetClientName(c, nm, sizeof(nm));
        n += Format(buf[n], sizeof(buf)-n, "  %-18s : %7.2f KB/s  (%6.1f%% de %.1f KB/s) | chat %d B | hud %d B | fx %d B\n",
                    nm, kbps, pct, budget, chatB, hudB, fxB);
        shown++;
    }
    if (shown == 0) n += Format(buf[n], sizeof(buf)-n, "  (sin jugadores)\n");
    n += Format(buf[n], sizeof(buf)-n, "  Presupuesto de referencia: om_flow_budget (KB/s por cliente). El overflow del canal confiable ocurre cuando el stream (32 KB) se llena mas rapido de lo que drena.\n");
    ReplyToCommand(client, "%s", buf);
    return Plugin_Handled;
}

public Action Cmd_OMFlowTop(int client, int args)
{
    char buf[2048];
    int n = 0;
    n += Format(buf[n], sizeof(buf)-n, "[OM Flow] === TOP PRODUCTORES (bytes por usermessage, acumulado) ===\n");
    n += Format(buf[n], sizeof(buf)-n, "  clasificacion por canal: SayText2/SayText = chat (reliable) | HintText/KeyHintText = HUD (reliable) | Shake/Fade = FX (reliable)\n");
    for (int m = 0; m < OMFLOW_MSGS; m++)
    {
        int tot = 0, cnt = 0;
        for (int c = 1; c <= MaxClients; c++) { tot += g_iOMFlowBytes[m][c]; cnt += g_iOMFlowCount[m][c]; }
        if (tot == 0) continue;
        n += Format(buf[n], sizeof(buf)-n, "  %-14s %8d B  (%d mensajes)\n", g_sOMFlowMsgs[m], tot, cnt);
    }
    n += Format(buf[n], sizeof(buf)-n, "  (SayText2/HintText son USERMSG_RELIABLE — cuentan al canal confiable)\n");
    ReplyToCommand(client, "%s", buf);
    return Plugin_Handled;
}

public Action T_OMFlowTick(Handle timer)
{
    OM_FlowTick();
    return Plugin_Continue;
}

public void OM_FlowTick()
{
    float now = GetEngineTime();
    for (int c = 1; c <= MaxClients; c++)
    {
        if (now - g_fOMFlowLastWindow[c] >= OMFLOW_WINDOW)
        {
            g_iOMFlowWindowBytes[c] = 0;
            g_fOMFlowLastWindow[c] = now;
        }
    }
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    CreateNative("Sonic_GetPlayerCharIndex", Native_GetPlayerCharIndex);
    RegPluginLibrary("sonic_ability_manager");
    return APLRes_Success;
}

public int Native_GetPlayerCharIndex(Handle plugin, int numParams)
{
    int client = GetNativeCell(1);
    if (!IsValidClient(client)) return -1;
    return g_iPlayerCharIdx[client];
}

public void OnPluginStart()
{
    g_iOff_Incapacitated  = FindSendPropInfo("CTerrorPlayer", "m_isIncapacitated");
    g_iOff_PounceAttacker = FindSendPropInfo("CTerrorPlayer", "m_pounceAttacker");
    g_iOff_TongueOwner    = FindSendPropInfo("CTerrorPlayer", "m_tongueOwner");
    g_iOff_JockeyAttacker = FindSendPropInfo("CTerrorPlayer", "m_jockeyAttacker");
    g_iOff_PummelAttacker = FindSendPropInfo("CTerrorPlayer", "m_pummelAttacker");
    g_iOff_CarryAttacker  = FindSendPropInfo("CTerrorPlayer", "m_carryAttacker");
    g_iOff_LaggedMovement = FindSendPropInfo("CTerrorPlayer", "m_flLaggedMovementValue");
    g_iOff_Velocity       = FindSendPropInfo("CBasePlayer",   "m_vecVelocity[0]");

    g_cvSJEnable   = CreateConVar("sj_enable", "1", "Habilita el plugin", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvSJVolume   = CreateConVar("sj_volume", "1.0", "Volumen global", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvSJCooldown = CreateConVar("sj_cooldown", "0.15", "Cooldown salto", FCVAR_NOTIFY, true, 0.0, true, 10.0);
    g_cvSonicBoost = CreateConVar("sj_sonicboost", "1.0", "Multiplicador impulso", FCVAR_NOTIFY);
    g_cvVelZMin    = CreateConVar("sj_velzmin", "200.0", "Velocidad Z minima", FCVAR_NOTIFY);
    g_cvOMAirControl  = CreateConVar("om_aircontrol", "1", "impulso al saltar + steering aereo", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvOMAirImpulse  = CreateConVar("om_air_impulse", "160.0", "impulso hacia adelante al saltar (0 = off)", FCVAR_NOTIFY, true, 0.0, true, 1000.0);
    g_cvOMAirAccel    = CreateConVar("om_air_accel", "12.0", "aceleracion WASD en el aire", FCVAR_NOTIFY, true, 0.0, true, 100.0);
    g_cvOMAirMax      = CreateConVar("om_air_maxspeed", "300.0", "tope de velocidad del steering aereo", FCVAR_NOTIFY, true, 0.0, true, 1000.0);

    g_cvOMMaster = CreateConVar("om_master", "1", "master de personajes (0 = menu cerrado)", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    for (int i = 0; i < MAX_CHARS; i++)
    {
        char cvname[48], cvdesc[96];
        Format(cvname, sizeof(cvname), "om_char_%s", g_sCstCharKeys[i]);
        Format(cvdesc, sizeof(cvdesc), "personaje %s on/off", g_CharNames[i]);
        g_cvCharSwitch[i] = CreateConVar(cvname, "1", cvdesc, FCVAR_NOTIFY, true, 0.0, true, 1.0);   // v4.03: TODOS habilitados
    }

    g_cvOMHud = CreateConVar("sm_omhud", "1", "panel de estados siempre visible", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvOMHudInterval = CreateConVar("sm_omhud_interval", "0.5", "intervalo del panel de estados", FCVAR_NOTIFY, true, 0.25, true, 2.0);

    // v4.05: LA PROTECCION DE CORNISA — bloquea el agarre de cornisa para
    // cualquier cliente con personaje del suite (los 14). Para Metal es
    // parte de la pasiva "UNA SOLA VIDA" (Metal.inc v6.1): colgarse y caer
    // incapacitado dispararia la autodestruccion sin sentido; para el resto
    // es el fastidio que reporto el owner. 0 = comportamiento vanilla.
    g_cvLedgeBlock = CreateConVar("om_ledge_block", "1", "v4.05: bloquea el agarre de cornisa (ledge hang) para los personajes del suite — parte de la pasiva UNA SOLA VIDA de Metal (1 = bloqueado, 0 = vanilla)", FCVAR_NOTIFY, true, 0.0, true, 1.0);

    g_cvSCPausa         = CreateConVar("sc_pausa", "1", "sistema de peticiones de pausa de re-sincronizacion", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvSCPausaSalida   = CreateConVar("sc_pausa_salida", "1", "pulso de re-sincronizacion al salir del saferoom", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvSCPausaConexion = CreateConVar("sc_pausa_conexion", "1", "pulso en el primer spawn a mitad de ronda", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvSCPausaMin      = CreateConVar("sc_pausa_min", "6.0", "minimo de segundos entre pulsos", FCVAR_NOTIFY, true, 0.0, true, 60.0);
    g_cvSCPausaAviso    = CreateConVar("sc_pausa_aviso", "1", "linea de chat al pedir la pausa", FCVAR_NOTIFY, true, 0.0, true, 1.0);

    HookEvent("player_jump", Event_PlayerJump, EventHookMode_Post);
    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Pre);
    HookEvent("round_start", OnRoundStart);
    HookEvent("player_spawn", Event_PlayerSpawn);
    HookEvent("player_bot_replace", Event_SoloPlayerBotReplace, EventHookMode_Post);
    HookEvent("player_left_start_area", Event_SCLeftStart, EventHookMode_Post);
    HookEvent("player_left_checkpoint", Event_SCLeftStart, EventHookMode_Post);
    HookEvent("round_end", Event_SCRoundEnd);
    CreateTimer(2.0, T_SonicSoloWatchdog, _, TIMER_REPEAT);

    RegConsoleCmd("sm_sjs_ability1", Command_Ability1, "Habilidad Primaria (Tecla Z)");
    RegConsoleCmd("sm_sjs_ability2", Command_Ability2, "Habilidad Secundaria (Tecla X)");
    RegConsoleCmd("sm_sjs_ability3", Command_Ability3, "Habilidad 3 (Tecla C)");
    RegConsoleCmd("sm_sjs_ability4", Command_Ability4, "Habilidad 4 (Tecla B)");
    RegConsoleCmd("sm_defensas", Command_Defensas, "Cuadro de reduccion de dano del equipo");
    RegConsoleCmd("sm_reducciones", Command_Defensas, "Alias de sm_defensas");
    RegConsoleCmd("sm_scpausa", Cmd_SCPausa, "Pide una pausa de re-sincronizacion");
    RegConsoleCmd("sm_pausa", Cmd_SCPausa, "Alias de sm_scpausa");
    RegConsoleCmd("sm_omdiag", Cmd_OMDiag, "Diagnostico de rendimiento del suite");
    RegConsoleCmd("sm_sbarprobe", SBar_ProbeCmd, "Sonda del canal de la barra");
    RegConsoleCmd("js", Cmd_OpenSoundMenu);
    RegConsoleCmd("sc", Cmd_OpenCharMenu);
    RegConsoleCmd("cinfo", Cmd_ShowCharInfo);
    RegConsoleCmd("sm_sjsver", Cmd_ShowSuiteVersion, "Version del suite en memoria");
    RegConsoleCmd("sm_omflow", Cmd_OMFlow, "[OM Flow] reporte de banda por cliente");
    RegConsoleCmd("sm_omflowtop", Cmd_OMFlowTop, "[OM Flow] top productores");
    RegConsoleCmd("sm_forceragdoll", Cmd_CreateRagdoll);
    RegAdminCmd("sm_setsound", Cmd_OpenSoundMenu, ADMFLAG_GENERIC);
    RegAdminCmd("freechars", Cmd_FreeAllChars, ADMFLAG_GENERIC);

    g_hSoundCookie = RegClientCookie("sj_sound_choice", "Sonic Sound", CookieAccess_Public);
    g_hCharCookie  = RegClientCookie("sj_char_choice", "Sonic Char", CookieAccess_Public);
    for (int i = 0; i < MAX_CHARS; i++) g_iCharTakenBy[i] = 0;
    for (int i = 1; i <= MaxClients; i++) g_iPlayerCharIdx[i] = INVALID_CHAR_INDEX;

    g_mCharOwner = new StringMap();
    BuildPath(Path_SM, g_sOwnersFile, sizeof(g_sOwnersFile), "data/sonic_jump_survivors_owners.cfg");
    LoadOwnersFromFile();

    g_fwdOnCharacterChanged = new GlobalForward("Sonic_OnCharacterChanged", ET_Ignore, Param_Cell, Param_Cell);

    Speed_OnPluginStart();
    Sonic_OnPluginStart();
    Sonic_OnMapStart();   // late-load pristino: precache si carga a mitad de mapa
    Tails_OnPluginStart();
    Knuckles_OnPluginStart();
    Amy_OnPluginStart();
    Sally_OnPluginStart();
    Doll_OnPluginStart();
    RegConsoleCmd("sm_dollcontrol", Doll_CommandControl, "Amy controla a Sally (Doll)");
    RegConsoleCmd("sm_resize", Doll_CommandResize, "Cambiar tamano de Sally (Doll)");
    RegConsoleCmd("sm_dolldebug", Doll_CommandDebug, "Estado del sistema Doll (debug)");
    Shadow_OnPluginStart();
    Rouge_OnPluginStart();
    Cream_OnPluginStart();
    SBar_OnPluginStart();
    Blaze_OnPluginStart();    // v3.77.69: avatar espejo Blaze (10o, modelo CST)
    Silver_OnPluginStart();   // v3.77.69: avatar espejo Silver (11o, modelo CST)
    Kolossos_OnPluginStart(); // v3.77.94: el colosal de OM (14o avatar, kit de 4)
    Sage_OnPluginStart();     // v3.60 (R26): comandos de la clase ADM
    Metal_OnPluginStart();
    OM_Stun_OnPluginStart();
    Eggman_OnPluginStart();
    DollSys_OnPluginStart();

    // v3.77.65 PathSense + v3.77.54 AvatarHide: ANTES del AutoExecConfig
    // para que sus cvars nazcan dentro del Sonic_Suite.cfg auto-guardado,
    // y antes del bucle de late-load (FireCharSignal los necesita vivos).
    PathSense_Init();
    AvatarHide_Init();

    g_cvOMFlowBudget = CreateConVar("om_flow_budget", "2.0", "presupuesto de referencia KB/s por cliente", FCVAR_NOTIFY, true, 0.1, true, 64.0);
    OM_FlowInit();
    CreateTimer(5.0, T_OMFlowTick, _, TIMER_REPEAT);

    // v4.06.00: EL BARRIDO DE SURVIVORS FANTASMA (residuo de pet scripts)
    OM_GhostSweep_Register();

    CreateTimer(SBAR_REFRESH, T_SBarThink, _, TIMER_REPEAT);
    g_hOMHudTimer = CreateTimer(g_cvOMHudInterval.FloatValue, T_OMStatusHUD, _, TIMER_REPEAT);
    HookConVarChange(g_cvOMHudInterval, CvarChanged_OMHudInterval);

    AutoExecConfig(true, "Sonic_Suite");
    SuiteCfg_CollectAndHook();

    // v4.03 (patron v3.77.54): el guard arranca ANTES del bucle de
    // late-load — ese bucle llama LoadPlayerCharChoice -> FireCharSignal ->
    // CSTGuard_Signal, asi que el guard ya tiene que estar vivo aqui.
    CSTGuard_Init();

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && AreClientCookiesCached(i))
        {
            g_bOMSpawned[i] = true;
            LoadPlayerSoundChoice(i);
            LoadPlayerCharChoice(i);
        }
    }
}

static const char g_sSuitePrefixes[][] = {
    "sj_", "sm_sonic_", "sonicom_", "tails_", "knux_", "knu_", "amy_", "amyom_", "sally_",
    "sagesally_", "rouge_", "cream_", "eggman_", "om_stun_", "suite_",

    "shadow_", "metalom_", "om_air", "pathsense_",

    // v4.05: el prefijo de la PROTECCION DE CORNISA — om_ledge_block se
    // auto-guarda en Sonic_Suite.cfg como el resto del suite.
    "om_ledge_",

    // v4.04.10: el prefijo que FALTABA (ni en el 3.77.x estaba) — sin
    // el, los cambios en caliente de avatarhide_enable /
    // avatarhide_viewmodel jamas se auto-guardaban en el Sonic_Suite.cfg.
    "avatarhide_",

    "blaze_", "silver_", "kolossos_"
};

static const char g_SuiteCatTitles[][] = {
    "SONIC — Movilidad OM (spindash / peel out / homing / anillos / avatar)",
    "TAILS — Vuelo / Cañón omnidireccional / Avatar remoto",
    "KNUCKLES — Puño prop / Postura counter / Meteoro H3",
    "AMY — Martillo con física real / Parry / Tarot",
    "SALLY — Escudos de fuego y agua",
    "SHADOW — Avatar / Chaos Snap / Chaos Blast",
    "ROUGE — Vuelo con energía / Barrido / Counter / Bat Bomb / Onda",
    "CREAM — Curación / Dash / Revivir",
    "METAL SONIC — Embestida / Overdrive / Self Repair",
    "DR. EGGMAN — Minas / Láser / Jet",
    "SAGE — Sets prestados (clase ADM)",
    "BLAZE — Patada / Lanza Solar / Meteoro / Avatar",
    "SILVER — Rocas / Vuelo psíquico / Avatar",
    "KOLOSSOS — El Coloso de OM (Avalancha / Agarre ragdoll / Indicator / Bloqueo)",
    "PATHSENSE — «Sentido de la Ruta» (pasiva Path To Goal)",
    "UTILIDADES — Salto base / Stun OM unificado / menús y sistema"
};

static const char g_SuiteCatInfo[][] = {

    "Comandos: sm_sonicspindash | sm_sonicpeelout | sm_sonichoming |\nsm_sonicwind | sm_soniccd (teclas Z/X/C/V del manager) |\nsm_sonic (velocidad base) | sm_sonicmenu.\nSpindash y dropdash, peel out con pasajeros, homing, anillos, avatar R/L\na prueba de reinicio, trails, esquivas y control aéreo (om_air*).",

    "Comandos: sm_tailscannon (cañón, tecla X) | sm_tailslock | sm_tailscd.\nVuelo con SPACE, cañón omnidireccional de 4 modos, avatar remoto por TP,\ncongelado de SI (capa OM_Stun).",

    "Comandos: sm_knux_punch (puño) | sm_knux_counter (postura) |\nsm_knux_sky (meteoro H3).\nPuño y slam a props, postura = counter físico y de especiales (uppercut v77: la contra aplica stun +\nragdoll volador; la garra de la witch la congela), meteoro, planeo y\nagarre de pared, avatar\nknuckles.mdl con FSM.",

    "Comandos: sm_amythrow (martillo V) | sm_amymodo | sm_amycartas |\nsm_amyprop | sm_amyfisica | sm_amysupertank (depuración: sm_amydbg).\nMartillo con física real (lanzamiento V con impulso direccional GMod y\ntumble), B alterna bumerán <-> común por jugador (v108), parry en pose,\ntarot, AOE de la Z, prop-wake. Reducciones del equipo: sm_defensas.",

    "Sin comando directo (teclas del manager; Sage los regala con +5 s).\nEscudo de fuego (aura + explosión) y de agua (burbuja que refleja,\nabsorbe y cura).",

    "Sin comando directo (Z/X/C del manager + SPACE para el hover).\nChaos Snap (Z), Chaos Blast (X), hover con Anillos Inhibidores; avatar\nshadow.mdl espejo R/L + ragdoll de muerte.",

    "Comandos: sm_rouge_kick (patada baja) | sm_rouge_bomb (bat bomb) |\nsm_rouge_wave (onda negra) | sm_rouge_sweep (barrido) |\nsm_rouge_counter (contragolpe).\nVuelo real con energía, planeo, agarre de pared, counter con\ndevoluciones (patada baja v10.5: la contra aplica stun + ragdoll\nvolador), cebo + flash, avatar rouge.mdl con FSM.",

    "Comandos: sm_cream_heal | sm_cream_dash | sm_cream_revive.\nCuración en área, dash y revivir (1 por ronda).",

    "Comandos: sm_metal_charge (embestida Z) | sm_metal_overdrive (C) |\nsm_metal_heal (Self Repair X).\nEmbestida por suelo con anti-atasco y liberación de agarres, overdrive\ncon levitación, self repair con aura de soporte; vida máx. 175.",

    "Comandos: sm_eggman_mines (minas) | sm_eggman_laser (láser).\nJet integrado (eggman_jet_*).",

    "Comando: sm_sageset (cicla los sets prestados: Amy | Cream | Sally |\nRouge; clase exclusiva ADM).\nLos sagesally_* ajustan los escudos que Sage regala con el set SALLY.",

    "Sin comando directo (Z patada / X lanza solar / C dash / B meteoro).\nPatada empinada con carga de sol (barra SBar), lanza solar, dash\nde fuego, meteoro H3; avatar blaze.mdl espejo R/L. blaze_cd_scale\nescala TODOS los cooldowns.",

    "Sin comando directo (Z rocas / X agarre psíquico / C vuelo).\nLas rocas psíquicas (daño por roca + cantidad), el vuelo con control\naéreo y el avatar silver.mdl espejo R/L; silver_rocks_* ajustan la\nlluvia de rocas del meteoro.",

    "Comando: sm_kolossos (estado del kit en consola).\nZ = Avalancha empaladora (kolossos_charge_*), X = Agarre con la\nvíctima en ragdoll colgada del puño (kolossos_grab_*: ragdoll, tilt,\npuños, tank/witch), C = Indicator (glow rojo), B = Bloqueo con\ncontragolpe de roca (kolossos_rock_*), click izq = puño básico\n(kolossos_m1) con el arma congelada. kolossos_grab_ragdoll y\nkolossos_charge_carry son los switches del sistema de ragdolls.",

    "Comandos: sm_pathall [0|1] (la pasiva para TODOS) |\nsm_pathpassive <jugador> [0|1] (concesión manual).\nLa pasiva «Sentido de la Ruta» traza SIEMPRE el camino al refugio u\nobjetivo (plugin independiente l4d_path_to_goal). Nativos por defecto:\nAmy, Sage, Metal Sonic y Tails (pathsense_chars); los admins la llevan\ncon pathsense_admins 1. Requiere l4d_path_to_goal.smx instalado.",

    "Comandos: js | sc (binds) | sm_setsound | freechars | sm_sjsver\n(diagnóstico) | sm_dollcontrol | sm_resize (muñecas).\nsj_* = salto sónico base + sonidos; om_stun_* = el congelado unificado\n(capas de freeze, estrellas, iframes, BOOMER FUSE); suite_dmg_* = el\namplificador híbrido de daño del suite (OM_Stun v2.2)."
};

static const char g_SuiteCatPrefixes[][] = {
    "sonicom_", "sm_sonic_", "om_air",
    "tails_",
    "knux_", "knu_",
    "amy_", "amyom_",
    "sally_",
    "shadow_",
    "rouge_",
    "cream_",
    "metalom_",
    "eggman_",
    "sagesally_",
    "blaze_",
    "silver_",
    "kolossos_",
    "pathsense_",
    "sj_", "om_stun_", "suite_"
};
static const int g_SuiteCatOf[] = {
    0, 0, 0,
    1,
    2, 2,
    3, 3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15, 15, 15
};

int SuiteCfg_CategoryOf(const char[] name)
{
    for (int i = 0; i < sizeof(g_SuiteCatPrefixes); i++)
    {
        int len = strlen(g_SuiteCatPrefixes[i]);
        if (strncmp(name, g_SuiteCatPrefixes[i], len) == 0)
            return g_SuiteCatOf[i];
    }
    return -1;
}

bool   g_bSuiteCfgLoading   = true;
Handle g_hSuiteCfgSaveTimer = null;

public bool SuiteCfg_IsOurs(const char[] name)
{
    for (int i = 0; i < sizeof(g_sSuitePrefixes); i++)
    {
        int len = strlen(g_sSuitePrefixes[i]);
        if (strncmp(name, g_sSuitePrefixes[i], len) == 0)
            return true;
    }
    return false;
}

public void OnSuiteCvarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{

    if (g_bSuiteCfgLoading) return;

    if (g_hSuiteCfgSaveTimer == null)
        g_hSuiteCfgSaveTimer = CreateTimer(1.0, T_SuiteCfgSave);
}

public Action T_SuiteCfgSave(Handle timer)
{
    g_hSuiteCfgSaveTimer = null;
    SuiteCfg_Save();
    return Plugin_Stop;
}

void SuiteCfg_Save()
{
    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), "../../cfg/sourcemod/Sonic_Suite.cfg");

    File f = OpenFile(path, "w");
    if (f == null)
    {
        LogMessage("[Suite] ERROR: no pude escribir %s (auto-guardado omitido)", path);
        return;
    }

    f.WriteLine("// ==================================================================");
    f.WriteLine("//  SONIC SUITE - CONFIG UNICA (v3.77.65: organizada por categorias)");
    f.WriteLine("//  - Cada seccion agrupa los cvars de un personaje o sistema; la");
    f.WriteLine("//    cabecera dice a quien pertenece, que hace y sus comandos.");
    f.WriteLine("//  - Cambiar algo EN EL SERVER (ej: sm_cvar tails_laser_cooldown 10)");
    f.WriteLine("//    se guarda SOLO en este archivo ~1 segundo despues (misma seccion).");
    f.WriteLine("//  - Editar un valor AQUI -> aplica en el proximo mapa.");
    f.WriteLine("//  - Este archivo gana a server.cfg (se ejecuta despues).");
    f.WriteLine("//  - La ultima seccion recoge cvars de prefijos nuevos que todavia");
    f.WriteLine("//    no tienen categoria asignada (nunca se pierden).");
    f.WriteLine("// ==================================================================");

    char name[64], value[96], desc[96];
    bool isCmd; int flags;

    for (int cat = 0; cat < sizeof(g_SuiteCatTitles); cat++)
    {
        Handle search = FindFirstConCommand(name, sizeof(name), isCmd, flags);
        if (search == INVALID_HANDLE) continue;

        int written = 0;
        do {
            if (isCmd) continue;
            if (!SuiteCfg_IsOurs(name)) continue;
            if (SuiteCfg_CategoryOf(name) != cat) continue;

            if (written == 0)
            {
                f.WriteLine("");
                f.WriteLine("// ==================================================================");
                f.WriteLine("//  [%d] %s", cat + 1, g_SuiteCatTitles[cat]);

                char line[176];
                int len = strlen(g_SuiteCatInfo[cat]);
                int li = 0;
                for (int p = 0; p <= len; p++)
                {
                    int ch = 10;
                    if (p < len) ch = g_SuiteCatInfo[cat][p];
                    if (ch == '\n')
                    {
                        line[li] = '\0';
                        if (li > 0) f.WriteLine("//  %s", line);
                        li = 0;
                    }
                    else if (li < sizeof(line) - 1) { line[li] = ch; li++; }
                }

                f.WriteLine("// ==================================================================");
            }

            ConVar cv = FindConVar(name);
            if (cv == null) continue;

            cv.GetString(value, sizeof(value));
            cv.GetDescription(desc, sizeof(desc));

            int nl = FindCharInString(desc, '\n');
            if (nl >= 0) desc[nl] = 0;

            if (desc[0] != 0)
                f.WriteLine("// %s", desc);
            f.WriteLine("%s \"%s\"", name, value);
            written++;
        } while (FindNextConCommand(search, name, sizeof(name), isCmd, flags));
        CloseHandle(search);
    }

    Handle search = FindFirstConCommand(name, sizeof(name), isCmd, flags);
    if (search != INVALID_HANDLE)
    {
        int extra = 0;
        do {
            if (isCmd) continue;
            if (!SuiteCfg_IsOurs(name)) continue;
            if (SuiteCfg_CategoryOf(name) != -1) continue;

            if (extra == 0)
            {
                f.WriteLine("");
                f.WriteLine("// ==================================================================");
                f.WriteLine("//  [?] SIN CATEGORIA — cvars de prefijos nuevos sin seccion asignada");
                f.WriteLine("// ==================================================================");
            }

            ConVar cv = FindConVar(name);
            if (cv == null) continue;

            cv.GetString(value, sizeof(value));
            cv.GetDescription(desc, sizeof(desc));
            int nl = FindCharInString(desc, '\n');
            if (nl >= 0) desc[nl] = 0;

            if (desc[0] != 0)
                f.WriteLine("// %s", desc);
            f.WriteLine("%s \"%s\"", name, value);
            extra++;
        } while (FindNextConCommand(search, name, sizeof(name), isCmd, flags));
        CloseHandle(search);
    }

    delete f;
}

void SuiteCfg_Reconcile()
{
    SuiteCfg_Save();
    LogMessage("[Suite] v3.77.65: Sonic_Suite.cfg reescrito organizado por categorias (%d secciones)", sizeof(g_SuiteCatTitles));
}
public void OnPluginEnd()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (i <= MaxClients && IsClientInGame(i))
        {
            Speed_OnPlayerDeath(i);
            Metal_OnPlayerDeath(i);
            Rouge_OnPlayerDeath(i);
            Shadow_OnPlayerDeath(i);   // v3.77.49: mata el avatar y devuelve el cuerpo
            Amy_OnPlayerDeath(i);
            Cream_OnPluginEnd(i);   // v3.77.68: avatar fuera + restore del cuerpo
            Eggman_OnPluginEnd(i);
            Blaze_OnPluginEnd(i);
            Silver_OnPluginEnd(i);
            Sally_OnPlayerDeath(i);
        }
    }
    if (g_hSuiteCfgSaveTimer != null)
    {
        KillTimer(g_hSuiteCfgSaveTimer);
        g_hSuiteCfgSaveTimer = null;
        SuiteCfg_Save();
    }
    SaveOwnersToFile();
}
void OM_JumpImpulse(int client)
{
    if (g_cvOMAirControl == null || !g_cvOMAirControl.BoolValue) return;
    if (!IsSurvivor(client)) return;

    int c = g_iPlayerCharIdx[client];
    if (c != ROUGE_INDEX && c != KNUCKLES_INDEX && c != AMY_INDEX
        && c != SONIC_INDEX && c != METALSONIC_INDEX
        && c != SHADOW_INDEX) return;

    float imp = g_cvOMAirImpulse.FloatValue;
    if (imp <= 0.0) return;

    if (GetEntityFlags(client) & FL_INWATER) return;

    float a[3], fwd[3], vel[3];
    GetClientEyeAngles(client, a); a[0] = 0.0; a[2] = 0.0;
    GetAngleVectors(a, fwd, NULL_VECTOR, NULL_VECTOR);
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", vel);
    vel[0] += fwd[0] * imp;
    vel[1] += fwd[1] * imp;

    float s2 = SquareRoot(vel[0] * vel[0] + vel[1] * vel[1]);
    if (s2 > 420.0) { float k = 420.0 / s2; vel[0] *= k; vel[1] *= k; }

    TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, vel);
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon, int &subtype, int &cmdnum, int &tickcount, int &seed, int mouse[2])
{
    if (!IsFakeClient(client) && !g_bOMSpawned[client])
    {
        g_bOMSpawned[client] = true;
        OM_OpenPendingMenus(client);
    }
    if (!IsValidClient(client) || !IsPlayerAlive(client)) return Plugin_Continue;
    OM_Stun_OnPlayerRunCmd(client, buttons);
    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx >= 0 && charIdx < MAX_CHARS)
    {
        if (charIdx == AMY_INDEX)
        {
            Amy_OnPlayerRunCmd(client, buttons);
        }
        else if (charIdx == SALLY_INDEX)
        {
            Sally_OnPlayerRunCmd(client, buttons);
            Doll_OnPlayerRunCmd(client, buttons);
            Doll_PreThink(client);
        }
        else if (charIdx == SHADOW_INDEX)
        {
            Shadow_OnPlayerRunCmd_Proxy(client, buttons);
        }
        else if (charIdx == METALSONIC_INDEX)
        {
            if (Metal_OnPlayerRunCmd(client, buttons, vel))
                return Plugin_Changed;
        }
        else if (charIdx == EGGMAN_INDEX)
        {
            Eggman_OnPlayerRunCmd(client, buttons);
        }
        else if (charIdx == KOLOSSOS_INDEX)
        {
            // v3.77.94: auto-forward de la AVALANCHA (vel[0] saturado —
            // la misma receta del Destructive Charge de Metal)
            if (Kolossos_OnPlayerRunCmd(client, buttons, vel))
                return Plugin_Changed;
        }

        // v3.62 (R28): escudos REGALADOS por Sage (set SALLY) — cualquier
        // personaje que haya recibido un escudo entra a la logica de Sally
        // (dash aereo con fuego / caida rebotona con agua).
        if (charIdx != SALLY_INDEX && (g_bSageGiftWater[client] || g_bSageGiftFire[client]))
        {
            Sally_OnPlayerRunCmd(client, buttons);
        }
    }
    OM_AirSteer(client, buttons);
    if (g_bIsBoneBroken[client])
    {
        Amy_OnPlayerRunCmd_Victim(client, buttons);
    }

    // Sistema Doll Modular (por SteamID + menu de poderes) — para
    // cualquier player autorizado, independiente del personaje
    DollSys_PreThink(client);
    DollSys_OnPlayerRunCmd(client, buttons);
    return Plugin_Continue;
}
public Action Cmd_ShowSuiteVersion(int client, int args)
{
    client = Sonic_SoloClient(client);   // v3.77.79 MODO SOLO: consola/fake -> tu jugador
    ReplyToCommand(client, "[SonicJump] Manager %s — todos: 14 personajes habilitados (Sonic/Tails/Knuckles/Amy/Sally/Shadow/Rouge/Cream/Metal/Eggman/Sage/Blaze/Silver/Kolossos) + medidor de flow (CONFIG UNICA: cfg/sourcemod/Sonic_Suite.cfg, auto-guardada)", PLUGIN_VERSION);

    // v4.06.03 (Task 90): SONDA DEL MODULO AMY — actualizada al LSA de
    // martillo DE VERDAD. Si esta linea NO dice "v114-OM", el smx del
    // server es VIEJO (regla anti-smx-viejo): el modo LSA de la B seguiria
    // comportandose como tiro comun contra hordas.
    ReplyToCommand(client, "[Sonic Suite] Amy %s (martillo OM: golpe/lanza/bumeran/LSA — v114: el modo LSA ENCADENA tambien con COMUNES, el scan vive en el martillo y el banner ya no dice (lanzamiento normal); mods del martillo con la B)", AMY_INC_VERSION);

    // v4.04.10: SONDA DEL AVATARHIDE (modulo embebido) — patron v3.77.66
    // del 3.77.x. LA forma del owner de confirmar que EL HIDE vive en el
    // smx: si esta linea NO dice "v1.4-OM", el smx del server es VIEJO.
    // Que hace el modulo: oculta TODO el equipo del cuerpo (armas de la
    // espalda/cinturon via m_iAddonBits + arma en mano via
    // m_iWorldModelIndex) SOLO con avatar OM real montado; al soltar el
    // personaje, morir o cambiar a CST el equipo vuelve solo.
    ReplyToCommand(client, "[Sonic Suite] AvatarHide %s (equipo del cuerpo oculto SOLO con avatar OM real: espalda/cinturon via m_iAddonBits + arma en mano via m_iWorldModelIndex | avatarhide_enable / avatarhide_viewmodel ahora se AUTO-GUARDAN en Sonic_Suite.cfg | tabla de estado en vivo: sm_avatarhide)", AVATARHIDE_VERSION);

    // v4.04.10: SONDA DEL PATHSENSE (modulo embebido) — patron v3.77.67.
    ReplyToCommand(client, "[Sonic Suite] PathSense %s (Sentido de la Ruta: el camino al refugio/objetivo SIEMPRE visible — nativos [pathsense_chars] + admins [pathsense_admins] + TODOS [sm_pathall])", PATHSENSE_VERSION);

    // v4.04.10: SONDA DEL CST-GUARD EMBEBIDO — patron v3.77.57: si NO
    // dice "3.2.1 (build 2026-12-16b)", el smx cargado es VIEJO
    // (regla de oro anti-smx-viejo). CST montado = el probe responde.
    ConVar wd  = FindConVar("cstguard_watchdog_sec");
    ConVar sw  = FindConVar("cstguard_sweepmode");
    ConVar cga = FindConVar("cstguard_auto");   // v3.2.1: el INTERRUPTOR MAESTRO en vivo
    ReplyToCommand(client, "[Sonic Suite] CST-Guard %s (build %s) EMBEBIDO en el manager v%s — 4 COMANDOS: sm_cst | sm_cstmenu | sm_cstapply | sm_cstcheck (v3.2.1) — MAPA OFICIAL de 14 perfiles CST | AUTO %s (cstguard_auto %d: 0 = elegir personaje NO aplica .cfg, solo manual) | barrido %s | watchdog %.0fs | listo: %s",
        CSTG_VERSION, CSTG_BUILD, PLUGIN_VERSION,
        (cga != null && cga.BoolValue) ? "ON" : "OFF",
        (cga != null) ? cga.IntValue : 1,
        (sw != null && sw.IntValue == 1) ? "INTELIGENTE" : "clasico",
        (wd != null) ? wd.FloatValue : 30.0,
        CSTGuard_IsReady() ? "SI" : "todavia no (espera el arranque)");

    // v4.04.10: SONDA DEL MUSIC DIRECTOR (plugin aparte) — lee la version
    // REAL cargada en memoria (patron v3.77.61 del 3.77.x).
    ConVar mdver = FindConVar("l4d_musicdirector_version");
    char mdbuf[64];
    if (mdver != null) mdver.GetString(mdbuf, sizeof(mdbuf));
    else strcopy(mdbuf, sizeof(mdbuf), "NO CARGADO (falta l4d_MusicDirector.smx)");
    ReplyToCommand(client, "[Sonic Suite] Music Director: %s (esperado 1.6.x-unificado)", mdbuf);

    // v4.05: SONDA DE LA PROTECCION DE CORNISA — patron v4.04.10: si esta
    // linea NO aparece, el smx del server es VIEJO. om_ledge_block 1 =
    // bloqueado para los 14 personajes (parte de la pasiva UNA SOLA VIDA
    // de Metal); 0 = vanilla. El bloqueo real lo hace L4D_OnLedgeGrabbed.
    ReplyToCommand(client, "[Sonic Suite] Cornisa: %s (om_ledge_block %s — agarre de cornisa BLOQUEADO para los personajes del suite; parte de la pasiva UNA SOLA VIDA de Metal)",
        (g_cvLedgeBlock != null && g_cvLedgeBlock.BoolValue) ? "PROTEGIDA" : "VANILLA",
        (g_cvLedgeBlock != null) ? (g_cvLedgeBlock.BoolValue ? "1" : "0") : "?");

    return Plugin_Handled;
}

public int DefensasPanelHandler(Menu menu, MenuAction action, int param1, int param2)
{
    return 0;
}

public Action Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    int inflictor = 0;

    Speed_Event_PlayerDeath(event, name, dontBroadcast);

    if (victim > 0 && IsClientInGame(victim))
    {
        Metal_Event_PlayerDeath(victim);
    }
    if (victim > 0 && IsClientInGame(victim))
    {
        Amy_OnPlayerDeath(victim);
    }

    // v3.12: limpieza al morir de los modulos restaurados (Sonic y Rouge
    // usan sus PROPIOS hooks POST — leccion v3.76.2/v3.77.49, no tocarlos)
    if (victim > 0 && IsClientInGame(victim))
    {
        Cream_OnPlayerDeath(victim);
        Sage_OnPlayerDeath(victim);
        Sally_OnPlayerDeath(victim);
        Eggman_OnPlayerDeath(victim);
    }

    if (!IsValidClient(victim)) return Plugin_Continue;

    float damage = 9999.0;
    int dmgType = 0;
    return Sonic_OnPlayerDeath(victim, attacker, inflictor, damage, dmgType);
}

public void OnMapStart()
{
    OM_SweepOrphanAvatars();
    SC_Pause_RoundReset();

    for (int i = 1; i <= MaxClients; i++)
    {
        g_bOMSpawned[i] = false;
        g_bOMMenuPending[i] = false;
        OM_Net_ResetClient(i);
    }

    g_bSuiteCfgLoading = true;

    PrecacheAndAddToDownloads();
    LoadOwnersFromFile();
    RebuildCharOccupancyFromPlayers();

    WitchFlight_OnMapStart();
    Sonic_OnMapStart();
    Tails_OnMapStart();
    Knuckles_OnMapStart();
    Amy_OnMapStart();
    Sally_OnMapStart();
    Shadow_OnMapStart();
    Rouge_OnMapStart();
    Cream_OnMapStart();
    Blaze_OnMapStart();    // v3.77.69: avatar Blaze (10o)
    Silver_OnMapStart();   // v3.77.69: avatar Silver (11o)
    Kolossos_OnMapStart(); // v3.77.94: modelo/avatar + sonidos om/kolossos
    Sage_OnMapStart();     // v3.60 (R26): reset de sets/CDs de cambio
    Metal_OnMapStart();
    OM_Stun_OnMapStart();
    Eggman_OnMapStart();
    PathSense_OnMapStart();   // v3.77.65: reset de sellos de tiempo
    Speed_OnMapStart();   // AL FINAL (blindaje v3.30): si un modulo lanza, los demas ya corrieron
}

public void OnMapEnd()
{
    WitchFlight_OnMapEnd();
    Eggman_OnMapEnd();      // v3.36: ArrayLists de minas/fuegos sin refs del mapa viejo
    Sally_OnMapEnd();
    Amy_OnMapEnd();
    Rouge_OnMapEnd();
    Shadow_OnMapEnd();
    Cream_OnMapEnd();       // v3.77.68: idem Cream (8o avatar)
    Blaze_OnMapEnd();       // v3.77.69: idem Blaze (10o avatar)
    Silver_OnMapEnd();      // v3.77.69: idem Silver (11o avatar)
    Kolossos_OnMapEnd();    // v3.77.96: suelta el handle del FSM de 10Hz
    OM_Stun_OnMapEnd();
    Sonic_OM_StunOnMapEnd();
    Speed_OnMapEnd();

    if (g_hSuiteCfgSaveTimer != null)
    {
        KillTimer(g_hSuiteCfgSaveTimer);
        g_hSuiteCfgSaveTimer = null;
        SuiteCfg_Save();
    }
}

public void OnConfigsExecuted()
{

    g_bSuiteCfgLoading = false;

    SuiteCfg_Reconcile();
}

public void OnRoundStart(Event event, const char[] name, bool dontBroadcast)
{
    Sonic_OnRoundStart();
    Tails_Event_RoundStart(event, name, dontBroadcast);
    Knux_Event_RoundEnd(event, name, dontBroadcast);
    Amy_Event_RoundEnd(event, name, dontBroadcast);
    Cream_Event_RoundEnd(event, name, dontBroadcast);   // v3.12: reset del uso de Resurreccion
    SC_Pause_RoundReset();

    // v4.06.00: barrido de survivors fantasma (residuo de pet scripts viejos)
    g_bOMGhostSweepDone = false;
    OM_GhostSweep_RoundStart();
}

public void OnClientPutInServer(int client)
{
    g_flNextAllowed[client] = 0.0;
    g_iPlayerSoundIdx[client] = INVALID_SOUND_INDEX;
    g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX;
    g_bSonicHeroMode[client] = false;
    g_bOMSpawned[client] = false;
    g_bOMMenuPending[client] = false;
    OM_Net_ResetClient(client);

    Sonic_OnClientPutInServer(client);
    Tails_OnClientPutInServer(client);
    Knuckles_OnClientPutInServer(client);
    Sally_OnClientPutInServer(client);
    Shadow_OnClientPutInServer(client);
    Rouge_OnClientPutInServer(client);
    Cream_OnClientPutInServer(client);
    Sage_OnClientPutInServer(client);    // v3.60 (R26): reset del slot
    Metal_OnClientPutInServer(client);
    Eggman_OnClientPutInServer(client);

    if (AreClientCookiesCached(client))
    {
        LoadPlayerSoundChoice(client);
        LoadPlayerCharChoice(client);
        MaybePromptMenus(client);
    }
}

public void OnClientCookiesCached(int client)
{
    LoadPlayerSoundChoice(client);
    LoadPlayerCharChoice(client);
    RebuildCharOccupancyFromPlayers();
    MaybePromptMenus(client);
    Speed_OnClientCookiesCached(client);
    DollSys_OnClientCookiesCached(client);   // v4.03: preferencias de poderes Mastery
}

public void OnClientDisconnect(int client)
{
    if (client < 1 || client > MaxClients) return;

    if (g_iSoloHostClient == client) g_iSoloHostClient = -1;

    DollSys_OnClientDisconnect(client);      // v4.03: limpiar estado de poderes del slot
    SIStagger_OnClientDisconnect(client);
    OM_Stun_OnClientDisconnect(client);
    PathSense_OnClientDisconnect(client);    // v4.03: la concesion manual de la pasiva muere con el slot

    int cur = g_iPlayerCharIdx[client];
    if (cur >= 0 && cur < MAX_CHARS && g_iCharTakenBy[cur] == client)
        g_iCharTakenBy[cur] = 0;

    CleanupCharModuleState(client, cur);

    Speed_OnPlayerDeath(client);

    g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX;
    g_bSonicHeroMode[client] = false;
    g_iPlayerSoundIdx[client] = INVALID_SOUND_INDEX;
    g_flNextAllowed[client] = 0.0;
    g_bOMSpawned[client] = false;
    g_bOMMenuPending[client] = false;
    OM_Net_ResetClient(client);
}

public void Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0 && client <= MaxClients && IsClientInGame(client))
    {
        char clientName[64]; GetClientName(client, clientName, sizeof(clientName));

        Speed_Event_PlayerSpawn(event, clientName, view_as<bool>(client));
        Knux_Event_PlayerSpawn(event, clientName, view_as<bool>(client));
        Shadow_Event_PlayerSpawn(event, clientName, view_as<bool>(client));
        Rouge_Event_PlayerSpawn(event, clientName, view_as<bool>(client));
        Cream_Event_PlayerSpawn(event, clientName, client);
        Sage_Event_PlayerSpawn(client);          // v3.60 (R26): set + aura + idx vscript
        Amy_Event_PlayerSpawn(event, name, client);
        Metal_Event_PlayerSpawn(event, clientName, client);
        Sonic_Event_PlayerSpawn(event, name, client);

        // v3.15: hook de Eggman spawn (invoca avion de Air Support)
        if (g_iPlayerCharIdx[client] == EGGMAN_INDEX)
        {
            Eggman_OnPlayerSpawn(client);
        }

        // v3.70 (OM-TAILS): avatar espejo OM de Tails
        if (g_iPlayerCharIdx[client] == TAILS_INDEX)
        {
            Tails_Event_PlayerSpawn(client);
        }

        if (g_cvSCPausaConexion != null && g_cvSCPausaConexion.BoolValue
            && g_bSCLeftStart && !g_bSCConnPulsed[client] && !IsFakeClient(client))
        {
            g_bSCConnPulsed[client] = true;
            SC_Pause_Request(client, "spawn a mitad de ronda", false);
        }
    }
}

void PrecacheAndAddToDownloads()
{
    for (int i = 0; i < MAX_SOUNDS; i++)
    {
        AddSoundToDownloadsAndPrecache(g_SoundPaths[i]);
    }
}

public Action Event_PlayerJump(Event event, const char[] name, bool dontBroadcast)
{
    if (g_cvSJEnable == null || !g_cvSJEnable.BoolValue) return Plugin_Continue;

    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client) || !IsSurvivor(client)) return Plugin_Continue;

    if (g_iPlayerCharIdx[client] == TAILS_INDEX)
    {
        if (g_bTailsFlying[client]) return Plugin_Continue;
    }

    PlayJumpSound(client);
    TryApplySonicBoostOnJump(client);
    OM_JumpImpulse(client);
    return Plugin_Continue;
}

void PlayJumpSound(int client)
{
    if (client < 1 || client > MaxClients) return;

    int idx = g_iPlayerSoundIdx[client];
    if (idx < 0 || idx >= MAX_SOUNDS) return;

    if (g_cvSJCooldown == null || g_cvSJVolume == null) return;

    float now = GetEngineTime();
    if (now < g_flNextAllowed[client]) return;

    g_flNextAllowed[client] = now + g_cvSJCooldown.FloatValue;
    EmitSoundToAll(g_SoundPaths[idx], client, SNDCHAN_AUTO, SNDLEVEL_NORMAL, _, g_cvSJVolume.FloatValue);
}

void TryApplySonicBoostOnJump(int client)
{
    if (client < 1 || client > MaxClients) return;
    if (!IsClientInGame(client) || !IsPlayerAlive(client)) return;

    if (g_iOff_Velocity == -1) return;
    if (g_cvVelZMin == null || g_cvSonicBoost == null) return;

    float vel[3];
    GetEntDataVector(client, g_iOff_Velocity, vel);

    if (vel[2] >= g_cvVelZMin.FloatValue)
    {
        float mult = g_cvSonicBoost.FloatValue;
        if (mult != 1.0)
        {
            vel[0] *= mult; vel[1] *= mult;
            SetEntDataVector(client, g_iOff_Velocity, vel, true);
        }
    }
}

public Action Cmd_OpenSoundMenu(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client)) return Plugin_Handled;
    ShowJumpSoundMenu(client);
    return Plugin_Handled;
}

void ShowJumpSoundMenu(int client)
{
    Menu menu = new Menu(MenuHandler_JumpSound);
    menu.SetTitle("Selecciona sonido de salto");
    char info[8], display[64];
    for (int i = 0; i < MAX_SOUNDS; i++) {
        IntToString(i, info, sizeof(info));
        Format(display, sizeof(display), "%s%s", g_SoundNames[i], (g_iPlayerSoundIdx[client] == i) ? " [Actual]" : "");
        menu.AddItem(info, display);
    }
    menu.AddItem("nosound", "Sin sonido");
    menu.ExitButton = true;
    menu.Display(client, 15);
}

public int MenuHandler_JumpSound(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_End) delete menu;
    else if (action == MenuAction_Select) {
        char info[16]; menu.GetItem(item, info, sizeof(info));
        if (StrEqual(info, "nosound")) {
            g_iPlayerSoundIdx[client] = INVALID_SOUND_INDEX;
            Sonic_SafeSetCookie(client, g_hSoundCookie, "");
            PrintToChat(client, "[SonicJump] Sonido desactivado.");
            ShowJumpSoundMenu(client); return 0;
        }
        int idx = StringToInt(info);
        g_iPlayerSoundIdx[client] = idx;
        char cookieVal[8]; IntToString(idx, cookieVal, sizeof(cookieVal));
        Sonic_SafeSetCookie(client, g_hSoundCookie, cookieVal);
        PrintToChat(client, "[SonicJump] Sonido: %s", g_SoundNames[idx]);
    }
    return 0;
}

void LoadPlayerSoundChoice(int client)
{
    if (!IsValidClient(client)) return;
    char buf[8]; GetClientCookie(client, g_hSoundCookie, buf, sizeof(buf));
    if (!buf[0]) return;
    int idx = StringToInt(buf);
    g_iPlayerSoundIdx[client] = (0 <= idx < MAX_SOUNDS) ? idx : INVALID_SOUND_INDEX;
}

bool OM_Send_Clnt(int client)
{
    if (client < 1 || client > MaxClients) return false;
    if (!IsClientInGame(client)) return false;
    if (IsFakeClient(client) && !Sonic_IsSoloHost(client)) return false;
    if (IsFakeClient(client)) return true;
    return g_bOMSpawned[client];
}

void OM_OpenPendingMenus(int client)
{
    if (!g_bOMMenuPending[client]) return;
    g_bOMMenuPending[client] = false;
    if (g_iPlayerCharIdx[client] == INVALID_CHAR_INDEX) { ShowCharMenu(client); return; }
    if (g_iPlayerSoundIdx[client] == INVALID_SOUND_INDEX) ShowJumpSoundMenu(client);
}

void OM_SendKeyHint(int client, const char[] text)
{
    if (!OM_Send_Clnt(client)) return;
    Handle msg = StartMessageOne("KeyHintText", client);
    if (msg == null) return;
    BfWriteString(msg, text);
    EndMessage();
}

void OM_HudSonic(int client, char[] out, int maxlen, float now)
{
    int n = 0;
    bool rings = (g_cvSonicRings != null && g_cvSonicRings.BoolValue);
    bool dodge = (g_cvSonicDodge != null && g_cvSonicDodge.BoolValue);

    if (rings)
    {
        int mx = (g_cvSonicRingsMax != null) ? g_cvSonicRingsMax.IntValue : 50;
        n += Format(out[n], maxlen - n, "SONIC  EVA — Anillos %d/%d", g_iSonicRings[client], mx);
    }
    else
        n += Format(out[n], maxlen - n, "SONIC  EVA");

    if (dodge && n < maxlen - 14)
        n += Format(out[n], maxlen - n, "  [dodge ON]");
    if (now < g_fSonicDodgeGraceUntil[client] && n < maxlen - 34)
        n += Format(out[n], maxlen - n, "\nGRACIA DE ESQUIVA: %.1fs", g_fSonicDodgeGraceUntil[client] - now);
    if (n < maxlen - 60)
        n += Format(out[n], maxlen - n, "\nCon anillos: el dano golpea los anillos primero");
}

public Action T_OMStatusHUD(Handle timer)
{

    static bool sHudWasOn = true;
    bool hudOn = (g_cvOMHud != null && g_cvOMHud.BoolValue);
    if (!hudOn && sHudWasOn)
    {
        for (int i = 1; i <= MaxClients; i++)
        {

            if (IsClientInGame(i) && (!IsFakeClient(i) || Sonic_IsSoloHost(i)) && g_bOMHudSent[i])
            {
                OM_SendKeyHint(i, "");
                g_bOMHudSent[i] = false;
            }
        }
    }
    sHudWasOn = hudOn;
    if (!hudOn) return Plugin_Continue;
    g_iOMHudTick++;

    float now = GetEngineTime();
    for (int i = 1; i <= MaxClients; i++)
    {

        if (!IsClientInGame(i) || (IsFakeClient(i) && !Sonic_IsSoloHost(i))) continue;
        if (!IsFakeClient(i) && !g_bOMSpawned[i]) continue;

        char txt[256];
        txt[0] = '\0';
        int idx = g_iPlayerCharIdx[i];

        if (IsPlayerAlive(i) && idx >= 0 && idx < MAX_CHARS)
        {
            switch (idx)
            {
                case SONIC_INDEX:   OM_HudSonic(i, txt, sizeof(txt), now);
                case BLAZE_INDEX:   Blaze_HUDLine(i, txt, sizeof(txt), now);
                case SILVER_INDEX:  Silver_HUDLine(i, txt, sizeof(txt), now);
                case CREAM_INDEX:   Cream_HUDLine(i, txt, sizeof(txt), now);
                case EGGMAN_INDEX:  Eggman_HUDLine(i, txt, sizeof(txt), now);
            }
        }

        if (txt[0] != '\0')
        {

            if (strcmp(g_sOMHudLast[i], txt) != 0 || (g_iOMHudTick % 6) == 0)
            {
                OM_SendKeyHint(i, txt);
                strcopy(g_sOMHudLast[i], sizeof(g_sOMHudLast[]), txt);
            }
            g_bOMHudSent[i] = true;
        }
        else if (g_bOMHudSent[i])
        {

            OM_SendKeyHint(i, "");
            g_bOMHudSent[i] = false;
            g_sOMHudLast[i][0] = '\0';
        }
    }
    return Plugin_Continue;
}

bool SBar_Resolve(int client)
{
    if (Blaze_PlayerIs(client))
    {
        if (!IsPlayerAlive(client)) return false;
        return Blaze_BarState(client);
    }
    if (Silver_PlayerIs(client))
    {
        if (!IsPlayerAlive(client)) return false;
        return Silver_BarState(client);
    }
    if (Sonic_PlayerIs(client))
    {
        if (!IsPlayerAlive(client)) return false;
        return Sonic_BarState(client);
    }

    if (Rouge_PlayerIs(client))
    {
        if (!IsPlayerAlive(client)) return false;
        return Rouge_BarState(client);
    }
    return false;
}

public Action T_SBarThink(Handle timer)
{
    bool on = (g_cvSBarOn != null && g_cvSBarOn.BoolValue);
    float now = GetEngineTime();
    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i))
        {
            g_bSBarShown[i] = false;
            g_sSBarLastSig[i][0] = '\0';
            g_sSBarLastTag[i][0] = '\0';
            g_fSBarLastPr[i] = 0.0;
            continue;
        }

        if (now < g_fSBarProbeUntil[i] && g_iSBarProbeMode[i] >= 1 && g_iSBarProbeMode[i] <= 5)
        {
            SBar_SendProbe(i);
            continue;
        }
        if (!IsFakeClient(i) && !g_bOMSpawned[i]) { SBar_Paint(i, false); continue; }
        if (on && SBar_Resolve(i)) SBar_Paint(i, true);
        else                       SBar_Paint(i, false);
    }
    return Plugin_Continue;
}

void SC_Pause_Request(int client, const char[] reason, bool manual)
{
    if (g_cvSCPausa == null || !g_cvSCPausa.BoolValue) return;
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client)) return;

    float now = GetEngineTime();
    float smin = (g_cvSCPausaMin != null) ? g_cvSCPausaMin.FloatValue : 6.0;
    if (now - g_fSCLastSCPulse < smin)
    {
        if (manual)
            PrintToChat(client, "\x01[\x04SC\x01] Pausa pedida hace poco (minimo %.0fs entre peticiones).", smin);
        return;
    }
    g_fSCLastSCPulse = now;

    if (manual && g_cvSCPausaAviso != null && g_cvSCPausaAviso.BoolValue)
        PrintToChatAll("\x01[\x04SC\x01] Pausa de re-sincronizacion pedida (\x03%s\x01)...", reason);

    LogMessage("[SC-PAUSA] peticion: %s (cliente %d, %s)", reason, client, manual ? "manual" : "automatica");
    Tails_PF_RequestPulse(client, reason);
}

void SC_Pause_RoundReset()
{
    g_bSCLeftStart = false;
    for (int i = 1; i <= MaxClients; i++)
        g_bSCConnPulsed[i] = false;
}

public void Event_SCLeftStart(Event event, const char[] name, bool dontBroadcast)
{
    g_bSCLeftStart = true;
    if (g_cvSCPausaSalida == null || !g_cvSCPausaSalida.BoolValue) return;

    int target = GetClientOfUserId(event.GetInt("userid"));
    if (target < 1 || target > MaxClients || !IsClientInGame(target) || IsFakeClient(target))
    {
        for (int i = 1; i <= MaxClients; i++)
            if (IsClientInGame(i) && !IsFakeClient(i)) { target = i; break; }
    }
    if (target > 0)
        SC_Pause_Request(target, "salida del saferoom", false);
}

public void Event_SCRoundEnd(Event event, const char[] name, bool dontBroadcast)
{
    SC_Pause_RoundReset();
}

public Action Cmd_SCPausa(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
    {
        ReplyToCommand(client, "[SC] No hay jugador para pedir la pausa.");
        return Plugin_Handled;
    }
    SC_Pause_Request(client, "manual (sm_scpausa)", true);
    return Plugin_Handled;
}

public Action Cmd_OMDiag(int client, int args)
{
    client = Sonic_SoloClient(client);

    int ent = GetEntityCount();
    ReplyToCommand(client, "[OM-DIAG] entidades activas: %d%s", ent,
                   ent > 1800 ? "  (!) CERCA DEL TOPE: el spawn de props/avatares puede fallar" : "");

    int avatars = 0;
    int e = -1;
    char tn[64];
    while ((e = FindEntityByClassname(e, "prop_dynamic_override")) != -1)
    {
        GetEntPropString(e, Prop_Data, "m_iName", tn, sizeof(tn));
        if (StrContains(tn, "avatar") != -1)
            avatars++;
    }

    char pf[192], cg[192];
    Tails_PF_Diag(pf, sizeof(pf));
    CSTGuard_Diag(cg, sizeof(cg));

    ReplyToCommand(client, "[OM-DIAG] avatares OM vivos: %d (copias R + L de todos los personajes)", avatars);
    ReplyToCommand(client, "[OM-DIAG] motor de pulsos (Tails v5.21): %s", pf);
    ReplyToCommand(client, "[OM-DIAG] CST-Guard v3.2.0 (4 comandos: sm_cst / sm_cstmenu / sm_cstapply / sm_cstcheck): %s", cg);
    ReplyToCommand(client, "[OM-DIAG] HUD: %s | intervalo %.2fs (sm_omhud_interval)",
                   (g_cvOMHud != null && g_cvOMHud.BoolValue) ? "ON" : "OFF",
                   (g_cvOMHudInterval != null) ? g_cvOMHudInterval.FloatValue : 0.5);
    ReplyToCommand(client, "[OM-DIAG] SC pausa: %s | salida=%s | conexion=%s | min=%.0fs",
                   (g_cvSCPausa != null && g_cvSCPausa.BoolValue) ? "ON" : "OFF",
                   (g_cvSCPausaSalida != null && g_cvSCPausaSalida.BoolValue) ? "ON" : "OFF",
                   (g_cvSCPausaConexion != null && g_cvSCPausaConexion.BoolValue) ? "ON" : "OFF",
                   (g_cvSCPausaMin != null) ? g_cvSCPausaMin.FloatValue : 6.0);
    ReplyToCommand(client, "[OM-DIAG] tips: sm_omhud 0 apaga el panel | sm_omhud_interval 1.0 reduce a la mitad los refrescos | sc_pausa_min mas alto = menos pausas | sv_pausable 1 es NECESARIO para que el pulso exista");
    return Plugin_Handled;
}

void OM_AirSteer(int client, int buttons)
{
    if (g_cvOMAirControl == null || !g_cvOMAirControl.BoolValue) return;
    if (buttons == 0) return;

    int c = g_iPlayerCharIdx[client];

    if (c != ROUGE_INDEX && c != AMY_INDEX && c != SONIC_INDEX && c != METALSONIC_INDEX
        && c != SHADOW_INDEX) return;

    int flags = GetEntityFlags(client);
    if (flags & FL_ONGROUND) return;
    if (flags & FL_INWATER) return;
    if (GetEntityMoveType(client) != MOVETYPE_WALK) return;
    if (GetEntProp(client, Prop_Send, "m_isIncapacitated") > 0) return;
    if (GetEntPropEnt(client, Prop_Send, "m_pounceAttacker") > 0
        || GetEntPropEnt(client, Prop_Send, "m_jockeyAttacker") > 0
        || GetEntPropEnt(client, Prop_Send, "m_tongueOwner") > 0
        || GetEntPropEnt(client, Prop_Send, "m_carryAttacker") > 0
        || GetEntPropEnt(client, Prop_Send, "m_pummelAttacker") > 0) return;
    if (OM_IsStunned(client)) return;

    if (c == ROUGE_INDEX)
    {
        if (g_bRougeGliding[client] || g_bRougeLatched[client]
            || g_iRougeKickPhase[client] != ROUGE_KICK_NONE) return;

    }
    else if (c == SONIC_INDEX)
    {
        if (g_iSonicSpinPhase[client] != SONIC_SPIN_NONE) return;
        if (g_bSonicHoming[client]) return;
        if (GetEngineTime() < g_fSonicDodgeEnd[client]) return;
    }
    else if (c == METALSONIC_INDEX)
    {
        if (Metal_ControlImmune(client)) return;
    }
    else if (c == AMY_INDEX)
    {
        if (Amy_IsImpulseImmune(client)) return;
    }
    else if (c == SHADOW_INDEX)
    {

        if (buttons & IN_JUMP) return;
    }

    float vel[3];
    GetEntPropVector(client, Prop_Data, "m_vecVelocity", vel);

    float fwdAng[3], fwd[3], right[3];
    GetClientEyeAngles(client, fwdAng); fwdAng[0] = 0.0;
    GetAngleVectors(fwdAng, fwd, right, NULL_VECTOR);

    float accel = g_cvOMAirAccel.FloatValue;
    float maxSpeed = g_cvOMAirMax.FloatValue;
    bool apply = false;

    if (buttons & IN_FORWARD)   { vel[0] += fwd[0]*accel;   vel[1] += fwd[1]*accel;   apply = true; }
    if (buttons & IN_BACK)      { vel[0] -= fwd[0]*accel;   vel[1] -= fwd[1]*accel;   apply = true; }
    if (buttons & IN_MOVELEFT)  { vel[0] -= right[0]*accel; vel[1] -= right[1]*accel; apply = true; }
    if (buttons & IN_MOVERIGHT) { vel[0] += right[0]*accel; vel[1] += right[1]*accel; apply = true; }

    if (apply)
    {
        float speed2D = SquareRoot(vel[0]*vel[0] + vel[1]*vel[1]);
        if (speed2D > maxSpeed)
        {
            vel[0] = (vel[0]/speed2D) * maxSpeed;
            vel[1] = (vel[1]/speed2D) * maxSpeed;
        }
        TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, vel);
    }
}

public void OnGameFrame()
{

    Tails_PausePulse_Frame();

    if (g_cvSJEnable == null || !g_cvSJEnable.BoolValue) return;

    if (g_iOff_Incapacitated == -1 || g_iOff_LaggedMovement == -1) return;

    bool amyInDanger = false;
    bool amyExists = false;
    if (g_iCharTakenBy[AMY_INDEX] != 0 && g_iCharTakenBy[AMY_INDEX] > 0
        && g_iCharTakenBy[AMY_INDEX] <= MaxClients
        && IsClientInGame(g_iCharTakenBy[AMY_INDEX]))
    {
        amyExists = true;
    }

    if (amyExists)
    {
        int i = g_iCharTakenBy[AMY_INDEX];
        if (IsPlayerAlive(i))
        {
            if (GetEntData(i, g_iOff_Incapacitated, 1) > 0 ||
                SafeGetEntDataEnt(i, g_iOff_PounceAttacker) > 0 ||
                SafeGetEntDataEnt(i, g_iOff_TongueOwner) > 0 ||
                SafeGetEntDataEnt(i, g_iOff_JockeyAttacker) > 0 ||
                SafeGetEntDataEnt(i, g_iOff_PummelAttacker) > 0 ||
                SafeGetEntDataEnt(i, g_iOff_CarryAttacker) > 0)
            {
                amyInDanger = true;
            }
        }
    }

    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || !IsPlayerAlive(i) || !IsSurvivor(i)) continue;

        int charIdx = g_iPlayerCharIdx[i];

        if (charIdx == SONIC_INDEX)
        {
            if (amyInDanger)
            {
                if (!g_bSonicHeroMode[i])
                {
                    g_bSonicHeroMode[i] = true;
                    PrintCenterText(i, "[+] AMY ESTA EN PELIGRO! MODO IMPARABLE ACTIVADO!");
                    EmitSoundToClient(i, "mobius/sfx/boost.mp3");
                }
                Sonic_PushCommons(i);
                float currentLag = GetEntDataFloat(i, g_iOff_LaggedMovement);
                if (currentLag < 1.5) SetEntDataFloat(i, g_iOff_LaggedMovement, 1.5);
            }
            else
            {
                if (g_bSonicHeroMode[i])
                {
                    g_bSonicHeroMode[i] = false;
                    SetEntDataFloat(i, g_iOff_LaggedMovement, 1.0);
                    PrintCenterText(i, "Peligro neutralizado. Modo normal.");
                }
            }
        }

        if (charIdx == SHADOW_INDEX)
        {
            int buttons = GetClientButtons(i);
            Shadow_OnPlayerRunCmd_Proxy(i, buttons);
        }
    }
}

public Action L4D_TankClaw_OnPlayerHit_Pre(int tank, int claw, int player)
{
    if (IsValidClient(player))
    {

        if (g_iPlayerCharIdx[player] == METALSONIC_INDEX && Metal_ControlImmune(player)) return Plugin_Handled;
        if (g_iPlayerCharIdx[player] == KNUCKLES_INDEX && Knuckles_CheckTankCounter(tank, player)) return Plugin_Handled;

        if (g_iPlayerCharIdx[player] == KOLOSSOS_INDEX && Kolossos_BlockTankClaw(tank, player)) return Plugin_Handled;

        if (g_iPlayerCharIdx[player] == KOLOSSOS_INDEX && Kolossos_ControlImmune(player)) return Plugin_Handled;
        if (g_iPlayerCharIdx[player] == AMY_INDEX && Amy_TankClawCounter(tank, player)) return Plugin_Handled;

        if (g_iPlayerCharIdx[player] == ROUGE_INDEX && Rouge_CheckTankCounter(tank, player)) return Plugin_Handled;
        if (g_iPlayerCharIdx[player] == SONIC_INDEX && g_bSonicHeroMode[player]) return Plugin_Handled;
        if (g_iPlayerCharIdx[player] == SALLY_INDEX && Sally_IsBubbleActive(player)) return Plugin_Handled;

        if (g_bSageGiftWater[player]) return Plugin_Handled;
    }
    return Plugin_Continue;
}

// v4.05: LA PROTECCION DE CORNISA — pedido del owner 2026-12-14: "debemos
// desactivar el agarre de corniza ya que el agarre de corniza lo deja
// incapacitado y podria autodestruirse por nada... y para el resto de
// personajes avatares ya que es un fastidio que este se agarre de la
// corniza cuando no deberia hacerlo". El forward pre de left4dhooks
// (CTerrorPlayer::OnLedgeGrabbed) devuelve Plugin_Handled = el agarre NO
// ocurre: el jugador cae normal (Metal es inmune al dano de caida; el
// resto recibe el dano de caida vanilla). Solo aplica a clientes con
// personaje del suite: sin personaje = comportamiento vanilla. El convar
// om_ledge_block (default 1, auto-guardado en Sonic_Suite.cfg) es el
// kill-switch; Metal.inc v6.1-OM explica por que la pasiva lo necesita.
public Action L4D_OnLedgeGrabbed(int client)
{
    if (client <= 0 || client > MaxClients) return Plugin_Continue;
    if (!IsClientInGame(client) || !IsPlayerAlive(client)) return Plugin_Continue;
    if (g_iPlayerCharIdx[client] == INVALID_CHAR_INDEX) return Plugin_Continue;   // vanilla
    if (g_cvLedgeBlock != null && !g_cvLedgeBlock.BoolValue) return Plugin_Continue;
    return Plugin_Handled;
}

public Action L4D_OnKnockedDown(int client, int reason)
{
    if (IsValidClient(client))
    {

        if (g_iPlayerCharIdx[client] == METALSONIC_INDEX && Metal_ControlImmune(client)) return Plugin_Handled;
        if (g_iPlayerCharIdx[client] == KNUCKLES_INDEX && Knuckles_IsPhysicsImmune(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX && Kolossos_ControlImmune(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX && Kolossos_BlockGuard(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX) Kolossos_NativeStunMark(client, 2.0);
        if (g_iPlayerCharIdx[client] == AMY_INDEX && Amy_IsImpulseImmune(client)) return Plugin_Handled;
        if (g_iPlayerCharIdx[client] == SALLY_INDEX && Sally_IsBubbleActive(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == ROUGE_INDEX && g_bRougeCountering[client]) return Plugin_Handled;

        if (g_bSageGiftWater[client]) return Plugin_Handled;

        if (reason == KNOCKDOWN_TANK
            && g_iPlayerCharIdx[client] == SONIC_INDEX
            && Sonic_TankKnockImmune(client)) return Plugin_Handled;
    }
    return Plugin_Continue;
}

public Action L4D2_OnStagger(int client, int source)
{

    if (IsValidClient(client))
    {
        if (g_iPlayerCharIdx[client] == METALSONIC_INDEX && Metal_ControlImmune(client)) return Plugin_Handled;
        if (g_iPlayerCharIdx[client] == KNUCKLES_INDEX && Knuckles_IsPhysicsImmune(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX && Kolossos_ControlImmune(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX && Kolossos_BlockGuard(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == KOLOSSOS_INDEX) Kolossos_NativeStunMark(client, 1.5);
        if (g_iPlayerCharIdx[client] == AMY_INDEX && Amy_IsImpulseImmune(client)) return Plugin_Handled;

        if (g_iPlayerCharIdx[client] == ROUGE_INDEX && g_bRougeCountering[client]) return Plugin_Handled;
    }
    return Plugin_Continue;
}

public Action L4D_OnEntityKilled(int victim, int attacker, int inflictor)
{
    if (attacker > 0 && attacker <= MaxClients && IsClientInGame(attacker)) {
        if (g_iPlayerCharIdx[attacker] == SONIC_INDEX) Sonic_OnKillInfected_Explosion(attacker, victim);
    }
    return Plugin_Continue;
}

bool OM_IsTrackedAvatarRef(int ref)
{

    if (ref == 0 || ref == INVALID_ENT_REFERENCE) return false;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (g_iKnuxAvatar[i]  == ref || g_iKnuxAvatarL[i]  == ref) return true;
        if (g_iSonicAvatar[i] == ref || g_iSonicAvatarL[i] == ref) return true;
        if (g_iSonicBall[i]   == ref) return true;
        if (g_iAmyOMAvatar[i] == ref || g_iAmyOMAvatarL[i] == ref) return true;
        if (g_iMetalAvatar[i] == ref || g_iMetalAvatarL[i] == ref) return true;
        if (g_iTailsAvatar[i] == ref || g_iTailsAvatarL[i] == ref) return true;
        if (g_iRougeAvatar[i] == ref || g_iRougeAvatarL[i] == ref) return true;
        if (g_iShadowAvatar[i] == ref || g_iShadowAvatarL[i] == ref) return true;
        if (g_iCreamAvatar[i] == ref || g_iCreamAvatarL[i] == ref) return true;
        if (g_iEggmanAvatar[i] == ref || g_iEggmanAvatarL[i] == ref) return true;
        if (g_iBlazeAvatar[i] == ref || g_iBlazeAvatarL[i] == ref) return true;
        if (g_iSilverAvatar[i] == ref || g_iSilverAvatarL[i] == ref) return true;
    }
    return false;
}

void OM_SweepOrphanAvatars()
{

    static const char sAvatarNames[][] = {
        "knuckles_avatar_om",   "knuckles_avatar_om_l",
        "sonic_avatar_om",      "sonic_avatar_om_l",
        "sonic_ball_om",
        "amy_avatar_om",        "amy_avatar_om_l",
        "metal_avatar_om",      "metal_avatar_om_l",
        "tails_avatar_om",      "tails_avatar_om_l",
        "rouge_avatar_om",      "rouge_avatar_om_l",
        "shadow_avatar_om",     "shadow_avatar_om_l",
        "cream_avatar_om",      "cream_avatar_om_l",
        "eggman_avatar_om",     "eggman_avatar_om_l",
        "blaze_avatar_om",      "blaze_avatar_om_l",
        "silver_avatar_om",     "silver_avatar_om_l",
        "tails_avatar",         "tails_avatar_tp",
        "knux_avatar",          "sonicom_avatar",
        "metalom_avatar",       "amyom_avatar"
    };
    static const char sPropClasses[][] = {
        "prop_dynamic_override", "prop_dynamic"
    };

    int ghosts[32];
    int ng = 0;
    char nameBuf[64];

    for (int c = 0; c < sizeof(sPropClasses); c++)
    {
        int ent = -1;
        while ((ent = FindEntityByClassname(ent, sPropClasses[c])) != -1)
        {
            if (!IsValidEntity(ent)) continue;
            GetEntPropString(ent, Prop_Data, "m_iName", nameBuf, sizeof(nameBuf));
            if (nameBuf[0] == '\0') continue;

            for (int n = 0; n < sizeof(sAvatarNames); n++)
            {
                if (!StrEqual(nameBuf, sAvatarNames[n], false)) continue;

                if (OM_IsTrackedAvatarRef(EntIndexToEntRef(ent))) break;

                if (ng < sizeof(ghosts)) ghosts[ng++] = EntIndexToEntRef(ent);
                break;
            }
        }
    }

    for (int g = 0; g < ng; g++)
    {
        int e = EntRefToEntIndex(ghosts[g]);
        if (e > 0 && IsValidEntity(e)) AcceptEntityInput(e, "Kill");
    }

    if (ng > 0)
        PrintToServer("[Suite 3.77.43] Barrido del ARRANQUE DE MAPA: %d huerfano(s) eliminado(s) (en caliente YA NO hay barrido: reemplazo limpio + adopcion en cada montaje).", ng);
}

// ============================================================================
// v4.06.00-ghostsweeper: EL BARRIDO DE SURVIVORS FANTASMA (pedido del owner
// 2026-12-16: "Puedes arreglar xq aparece un (Survivor) invisible en el
// mapa? osea literalmente su nombre es survivor y no se puede ver literal-
// mente esta hay pero no hace nada").
// AUTOPSIA: los pet scripts viejos (l4d2_pet_fusion / om_survivors) usan el
// patron "senuelo": TOMAN PRESTADO un bot de los 4 supervivientes y lo
// esconden (SetEntityRenderMode(RENDER_TRANSALPHA) + SetEntityRenderColor
// alpha 0 + nombre re-escrito). Si el plugin se descarga a mitad de sesion
// (crash de plugin, sm plugins unload, actualizacion) o la devolucion
// (DecoyRestoreBot) no corre, el bot queda INVISIBLE para siempre: el juego
// lo lista como "Survivor" (el nombre stock tras perder el renombrado),
// no ataca ni camina (lagged 0 / botones vanilla OFF / melee fantasma) y
// ocupa un slot del equipo. ESTE watchdog lo detecta y lo RESTAURA.
// DETECTOR: bot del equipo 2, vivo, con render alpha 0 (m_GetRenderMode
// TRANSALPHA + m_clrRender alpha <= 2) que NO es un avatar/entidad
// rastreada del suite. Los avatares del suite son PROPS (no clients), asi
// que un CLIENT con alpha 0 solo puede ser un senuelo abandonado.
// (convar om_ghost_sweep 1 = on; 0 = off)
// ============================================================================
void OM_GhostSweep_Register()
{
    g_cvOMGhostSweep = CreateConVar("om_ghost_sweep", "1",
        "v4.06: barrido de SURVIVORS FANTASMA al inicio de ronda: detecta bots del equipo invisibles (alpha 0, residuo de pet scripts viejos) y los restaura a la normalidad (visible + IA viva)",
        FCVAR_NOTIFY, true, 0.0, true, 1.0);
}

// un barrido en cada round_start (el residuo solo aparece al arrancar ronda,
// cuando los sistemas de pet viejos re-spawnean bots que ya no controlan)
void OM_GhostSweep_RoundStart()
{
    if (g_cvOMGhostSweep == null || !g_cvOMGhostSweep.BoolValue) return;
    if (g_bOMGhostSweepDone) return;
    g_bOMGhostSweepDone = true;

    // retraso corto: los bots del equipo nacen unos ticks despues del
    // round_start (el 5.o bot del senuelo aparece ~1s despues)
    CreateTimer(3.0, T_OMGhostSweep, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action T_OMGhostSweep(Handle timer)
{
    int fixed = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || !IsFakeClient(i)) continue;
        if (GetClientTeam(i) != 2) continue;
        if (!IsPlayerAlive(i)) continue;

        // su propio jugador tiene el cuerpo via AvatarHide (esto es para
        // BOTS, nunca el host de modo solo)
        if (i == g_iSoloHostClient) continue;

        // render alpha: m_clrRender es RGBA byte-packed en m_nRender + 3
        int alpha = GetEntProp(i, Prop_Send, "m_clrRender") >> 24;
        if (alpha > 2) continue;   // visible: sano

        // senuelo fantasma detectado -> RESTAURAR LA IDENTIDAD COMPLETA
        // (receta DecoyRestoreBot del pet_fusion, sin su estado privado:
        // lo que el juego puede re-derivar por si mismo)
        SetEntityRenderMode(i, RENDER_NORMAL);
        SetEntityRenderColor(i, 255, 255, 255, 255);
        if (HasEntProp(i, Prop_Send, "m_bGlowEnabled"))
            SetEntProp(i, Prop_Send, "m_bGlowEnabled", 0);
        SetEntPropFloat(i, Prop_Data, "m_flLaggedMovementValue", 1.0);
        SetEntityMoveType(i, MOVETYPE_WALK);
        if (GetEntityFlags(i) & FL_FROZEN)
            SetEntityFlags(i, GetEntityFlags(i) & ~FL_FROZEN);

        // nombre/arma: el juego se encarga al re-spawnear; si quedo con la
        // melee fantasma del senuelo la limpiamos (slot 1 y 2 visibles)
        if (GetEntPropEnt(i, Prop_Send, "m_hActiveWeapon") != -1)
        {
            // nada forzado: con la IA desclavada el propio bot re-equipa
        }

        fixed++;
    }

    if (fixed > 0)
    {
        PrintToServer("[Suite 4.06] GHOST-SWEEP: %d survivor(s) fantasma restaurado(s) (bot invisible con alpha 0 — residuo de pet script viejo)", fixed);
        PrintToChatAll("\x04[Sonic Suite]\x01 Limpieza de survivors fantasma: %d restaurado(s).", fixed);
    }
    return Plugin_Stop;
}

int SafeGetEntDataEnt(int entity, int offset)
{
    if (offset == -1) return -1;
    return GetEntDataEnt2(entity, offset);
}

float Suite_GetDmgMult(int i, int charIdx, char fuente[64], int maxlen)
{
    switch (charIdx)
    {
        case AMY_INDEX:
        {
            float mult = Amy_OM_TarotDmgMult(i);
            fuente[0] = '\0';
            if (mult != 1.0)
                Format(fuente, maxlen, "cartas x%.2f", mult);
            if (g_bAmyFuryActive[i])
            {
                mult *= AMY_FURY_RESIST_MULT;
                if (fuente[0] != '\0') Format(fuente, maxlen, "%s + Furia -30%%", fuente);
                else                   Format(fuente, maxlen, "Furia -30%%");
            }
            if (fuente[0] == '\0') Format(fuente, maxlen, "sin cartas activas");
            return mult;
        }
        case METALSONIC_INDEX:
        {
            if (g_iMetalChargeState[i] == METAL_STATE_DASH
                || g_iMetalChargeState[i] == METAL_STATE_DRAGGING
                || g_iMetalChargeState[i] == METAL_STATE_WALL_SLAM
                || g_iMetalChargeState[i] == METAL_STATE_BOUNCE)
            {
                Format(fuente, maxlen, "embestida en curso");
                return 0.0;
            }
            Format(fuente, maxlen, "pasiva de Metal");
            return 0.5;
        }
        case ROUGE_INDEX:
        {
            float hpMax = 100.0;
            if (HasEntProp(i, Prop_Send, "m_iMaxHealth"))
                hpMax = float(GetEntProp(i, Prop_Send, "m_iMaxHealth"));
            if (hpMax <= 0.0) hpMax = 100.0;
            float frac = float(GetClientHealth(i)) / hpMax;
            if (frac <= 0.25)
            {
                Format(fuente, maxlen, "pasiva vida<=25%%");
                return (g_cvRougePassiveRedLow != null) ? g_cvRougePassiveRedLow.FloatValue : 0.50;
            }
            if (frac <= 0.50)
            {
                Format(fuente, maxlen, "pasiva vida<=50%%");
                return (g_cvRougePassiveRedMid != null) ? g_cvRougePassiveRedMid.FloatValue : 0.65;
            }
            Format(fuente, maxlen, "pasiva vida alta");
            return (g_cvRougePassiveRed != null) ? g_cvRougePassiveRed.FloatValue : 0.80;
        }
        case SHADOW_INDEX:
        {
            if (g_bInhibitorActive[i])
            {
                Format(fuente, maxlen, "anillos inhibidores");
                return 0.5;
            }
            Format(fuente, maxlen, "inhibidores en recarga");
            return 1.0;
        }
        case KNUCKLES_INDEX:
        {
            if (g_bKnuxCharging[i])
            {
                Format(fuente, maxlen, "cargando el puno");
                return (g_cvKnuxDamageReduc != null) ? g_cvKnuxDamageReduc.FloatValue : 0.25;
            }
            Format(fuente, maxlen, "sin reduccion");
            return 1.0;
        }
        case SONIC_INDEX:
        {

            Format(fuente, maxlen, "anillos");
            return 1.0;
        }
        default:
        {
            Format(fuente, maxlen, "sin reduccion");
            return 1.0;
        }
    }
}

public Action Command_Defensas(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (client <= 0 || !IsClientInGame(client)) return Plugin_Handled;

    Panel panel = new Panel();
    panel.SetTitle("DEFENSAS DEL EQUIPO");
    panel.DrawText("Dano que recibe cada superviviente");
    panel.DrawText("------------------------");

    int vivos = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || !IsPlayerAlive(i)) continue;
        if (GetClientTeam(i) != 2) continue;
        vivos++;

        char nombre[MAX_NAME_LENGTH];
        GetClientName(i, nombre, sizeof(nombre));
        int charIdx = g_iPlayerCharIdx[i];

        char linea[96];
        char fuente[64];
        float mult = Suite_GetDmgMult(i, charIdx, fuente, sizeof(fuente));

        if (mult <= 0.0)
            Format(linea, sizeof(linea), "%s: INMUNE (%s)", nombre, fuente);
        else if (mult < 1.0)
            Format(linea, sizeof(linea), "%s: -%.0f%% (%s)", nombre, (1.0 - mult) * 100.0, fuente);
        else if (charIdx == SONIC_INDEX && g_iSonicRings[i] > 0)
            Format(linea, sizeof(linea), "%s: %d anillos (absorben)", nombre, g_iSonicRings[i]);
        else
            Format(linea, sizeof(linea), "%s: sin reduccion", nombre);

        panel.DrawText(linea);

        PrintToConsole(client, "[Defensas] %s (%s): %s", nombre,
                       (charIdx >= 0 && charIdx < sizeof(g_CharNames)) ? g_CharNames[charIdx] : "superviviente",
                       linea);
    }

    if (vivos == 0)
        panel.DrawText("(nadie vivo)");

    panel.DrawText("------------------------");
    panel.DrawText("Cartas de Amy: solo a ella.");
    panel.DrawText("Detalle completo en consola.");
    panel.DrawItem("Cerrar");
    panel.Send(client, DefensasPanelHandler, 20);
    delete panel;

    return Plugin_Handled;
}

public Action Command_Ability1(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client) || !IsPlayerAlive(client)) return Plugin_Handled;
    if (!g_cvSJEnable.BoolValue) return Plugin_Handled;

    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx < 0 || charIdx >= MAX_CHARS) return Plugin_Handled;

    switch (charIdx)
    {
        case SONIC_INDEX:      Sonic_OM_Spindash(client);
        case TAILS_INDEX:      Command_TailsLaser(client, 0);
        case KNUCKLES_INDEX:   Command_KnuxPunch(client, 0);
        case AMY_INDEX:        Command_ImpulseCharge(client, 0);
        case SALLY_INDEX:      Cmd_ToggleShield(client, 0);
        case SHADOW_INDEX:     Command_ShadowAbility(client, 0);
        case ROUGE_INDEX:      Command_RougeSweepKick(client, 0);
        case CREAM_INDEX:      Command_CreamHeal(client, 0);
        case METALSONIC_INDEX: Command_MetalCharge(client, 0);
        case EGGMAN_INDEX:     Command_EggmanMines(client, 0);

        case BLAZE_INDEX:      Blaze_Ability1(client);
        case SILVER_INDEX:     Silver_Ability1(client);

        case KOLOSSOS_INDEX:   Kolossos_Ability1(client);

        case SAGE_INDEX:
        {
            if (g_iSageActiveSet[client] == SAGESET_CREAM)      Command_CreamHeal(client, 0);
            else if (g_iSageActiveSet[client] == SAGESET_SALLY) Sage_CastTeamShield(client, false);
            else if (g_iSageActiveSet[client] == SAGESET_ROUGE) Command_RougeKick(client, 0);
            else                                                 Command_ImpulseCharge(client, 0);
        }
        default: PrintCenterText(client, "[X] Personaje sin Habilidad 1 definida");
    }
    return Plugin_Handled;
}

public Action Command_Ability2(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client) || !IsPlayerAlive(client)) return Plugin_Handled;
    if (!g_cvSJEnable.BoolValue) return Plugin_Handled;

    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx < 0 || charIdx >= MAX_CHARS) return Plugin_Handled;

    switch (charIdx)
    {
        case SONIC_INDEX:      Sonic_OM_PeelOut(client);
        case TAILS_INDEX:      Command_TailsFly(client, 0);
        case KNUCKLES_INDEX:   Command_KnuxCounter(client, 0);
        case AMY_INDEX:        Amy_OM_CmdTarot(client, 0);
        case SALLY_INDEX:      Cmd_ToggleBubble(client, 0);
        case SHADOW_INDEX:     Command_ShadowDash(client, 0);
        case ROUGE_INDEX:      Command_RougeCounter(client, 0);
        case CREAM_INDEX:      Command_CreamRevive(client, 0);
        case METALSONIC_INDEX: Command_MetalHeal(client, 0);
        case EGGMAN_INDEX:     Command_EggmanLaser(client, 0);

        case BLAZE_INDEX:      Blaze_Ability2(client);
        case SILVER_INDEX:     Silver_Ability2(client);

        case KOLOSSOS_INDEX:   Kolossos_Ability2(client);

        case SAGE_INDEX:
        {
            if (g_iSageActiveSet[client] == SAGESET_CREAM)      Command_CreamRevive(client, 0);
            else if (g_iSageActiveSet[client] == SAGESET_SALLY) Sage_CastTeamShield(client, true);
            else if (g_iSageActiveSet[client] == SAGESET_ROUGE) Command_RougeBomb(client, 0);
            else                                                 Command_RandomPower(client, 0);
        }
        default: PrintCenterText(client, "[X] Personaje sin Habilidad 2 definida");
    }
    return Plugin_Handled;
}

public Action Command_Ability3(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client) || !IsPlayerAlive(client)) return Plugin_Handled;
    if (!g_cvSJEnable.BoolValue) return Plugin_Handled;

    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx < 0 || charIdx >= MAX_CHARS) return Plugin_Handled;

    if (charIdx == SONIC_INDEX) { HabilidadSonicSuperJump(client); return Plugin_Handled; }

    if (charIdx == TAILS_INDEX) return Command_TailsCannon(client, args);

    if (charIdx == AMY_INDEX) return Amy_OM_HammerThrow(client, args);

    if (charIdx == SAGE_INDEX) return Sage_SwapSet(client);

    if (charIdx == ROUGE_INDEX) return Command_RougeBomb(client, args);

    if (charIdx == KNUCKLES_INDEX) return Command_KnuxSkyStrike(client, args);

    if (charIdx == METALSONIC_INDEX) return Command_MetalOverdrive(client, args);

    if (charIdx == SILVER_INDEX)  { Silver_Ability3(client); return Plugin_Handled; }

    if (charIdx == KOLOSSOS_INDEX) { Kolossos_Ability3(client); return Plugin_Handled; }
    if (charIdx == CREAM_INDEX)   { Cream_Ability3(client);  return Plugin_Handled; }
    if (charIdx == EGGMAN_INDEX)  { Eggman_Ability3(client); return Plugin_Handled; }
    if (charIdx == BLAZE_INDEX)
    {
        PrintCenterText(client, "[Blaze] Z = Kick (suelo) / Sol Dash (aire) | X = Javelin / Sol Flame (según el meter SolFlame)");
        return Plugin_Handled;
    }

    PrintCenterText(client, "[X] Habilidad 3: solo Sonic (Homing Attack), Tails (modo del cañón), Amy (Lanzamiento — tecla V), Sage (cambio de set), Rouge (Bat Bomb), Knuckles (Meteoro) y Metal (Overdrive). Tu personaje sigue con 2 (Z/X)");
    return Plugin_Handled;
}

public Action Command_Ability4(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client) || !IsPlayerAlive(client)) return Plugin_Handled;
    if (!g_cvSJEnable.BoolValue) return Plugin_Handled;

    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx == AMY_INDEX)
        return Amy_OM_CmdPower4(client, args);

    if (charIdx == EGGMAN_INDEX)
        { Eggman_Ability4(client); return Plugin_Handled; }

    if (charIdx == KOLOSSOS_INDEX)
        { Kolossos_Ability4(client); return Plugin_Handled; }

    if (charIdx == SONIC_INDEX)
        { Sonic_LSA_Ability4(client); return Plugin_Handled; }

    if (charIdx == ROUGE_INDEX)
        return Command_RougeBlackWave(client, args);
    if (charIdx == SAGE_INDEX)
        PrintCenterText(client, "[SAGE] Habilidad 4: CARTAS DEL SUPER TANK (set AMY prestado)");
    else
        PrintCenterText(client, "[X] Habilidad 4: Sonic (B = Light Speed Attack), Amy (B = cicla modo del martillo: comun -> bumeran -> LSA), Rouge (Onda Negra) y Kolossos (Bloqueo)");
    return Plugin_Handled;
}

void CharIdxToKey(int idx, char key[8]) { IntToString(idx, key, sizeof(key)); }

bool GetClientSteamID(int client, char steam[32])
{
    if (!IsClientAuthorized(client)) return false;
    return GetClientAuthId(client, AuthId_Steam2, steam, sizeof(steam), true);
}

bool GetCharOwnerSteam(int idx, char steam[32])
{
    char key[8]; CharIdxToKey(idx, key);
    return g_mCharOwner.GetString(key, steam, sizeof(steam));
}

void SetCharOwnerSteam(int idx, int client)
{
    char steam[32];
    if (!GetClientSteamID(client, steam)) return;
    char key[8]; CharIdxToKey(idx, key);
    g_mCharOwner.SetString(key, steam);
}

void RemoveCharOwner(int idx)
{
    char key[8]; CharIdxToKey(idx, key);
    g_mCharOwner.Remove(key);
}

void ClearAllCharOwners()
{
    g_mCharOwner.Clear();
}

void LoadOwnersFromFile()
{
    KeyValues kv = new KeyValues("SonicJumpOwners");
    if (!kv.ImportFromFile(g_sOwnersFile)) { delete kv; return; }

    ClearAllCharOwners();

    if (kv.GotoFirstSubKey(false)) {
        do {
            char key[8]; kv.GetSectionName(key, sizeof(key));
            char steam[32]; kv.GetString("steam64", steam, sizeof(steam), "");
            if (steam[0]) g_mCharOwner.SetString(key, steam);
        } while (kv.GotoNextKey(false));
    }
    delete kv;
}

void SaveOwnersToFile()
{
    KeyValues kv = new KeyValues("SonicJumpOwners");
    for (int i = 0; i < MAX_CHARS; i++) {
        char key[8], steam[32]; CharIdxToKey(i, key);
        if (g_mCharOwner.GetString(key, steam, sizeof(steam))) {
            kv.JumpToKey(key, true); kv.SetString("steam64", steam); kv.GoBack();
        }
    }
    kv.ExportToFile(g_sOwnersFile);
    delete kv;
}

bool IsCharAvailableForClient(int idx, int client)
{

    if (Sonic_IsSoloGame()) return true;
    if (g_iCharTakenBy[idx] != 0 && g_iCharTakenBy[idx] != client) return false;
    char ownerSteam[32], clientSteam[32];
    if (GetCharOwnerSteam(idx, ownerSteam)) {
        if (!GetClientSteamID(client, clientSteam)) return false;
        if (!StrEqual(ownerSteam, clientSteam)) return false;
    }
    return true;
}

bool IsClientAmyAllowed(int client) { return CheckCommandAccess(client, "sj_amy", ADMFLAG_GENERIC, true); }

void AssignCharacterToClient(int charIdx, int client) { if (!(0 <= charIdx < MAX_CHARS)) return; g_iCharTakenBy[charIdx] = client; }

void RebuildCharOccupancyFromPlayers()
{
    for (int client = 1; client <= MaxClients; client++) {
        if (!IsValidClient(client)) continue;
        int idx = g_iPlayerCharIdx[client];

        if (!(0 <= idx < MAX_CHARS) && AreClientCookiesCached(client)) {
            LoadPlayerCharChoice(client); idx = g_iPlayerCharIdx[client];
        }

        if (!(0 <= idx < MAX_CHARS)) continue;

        if (g_iCharTakenBy[idx] == client) continue;

        if (IsCharAvailableForClient(idx, client)) {
            AssignCharacterToClient(idx, client); SetCharOwnerSteam(idx, client);
        } else {
            if (g_iCharTakenBy[idx] != 0 && IsClientInGame(g_iCharTakenBy[idx])) {
                g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX;
                FireCharSignal(client, INVALID_CHAR_INDEX);
            } else {
                AssignCharacterToClient(idx, client); SetCharOwnerSteam(idx, client);
            }
        }
    }
    SaveOwnersToFile();
}

public void CSTGuard_OnResyncRequested()
{
    int count = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i)) continue;
        int idx = g_iPlayerCharIdx[i];
        if (!(0 <= idx < MAX_CHARS)) continue;
        FireCharSignal(i, idx);
        count++;
    }
    LogMessage("[Sonic Manager] re-anuncio CST: %d personaje(s) re-señalado(s) al guard embebido", count);
}

void CleanupCharModuleState(int client, int charIdx)
{
    switch (charIdx)
    {

        case SONIC_INDEX:      Sonic_CleanupState(client);
        case TAILS_INDEX:      Tails_OnPlayerDeath(client);
        case KNUCKLES_INDEX:   Knuckles_OnPlayerDeath(client);
        case METALSONIC_INDEX: Metal_OnPlayerDeath(client);
        case ROUGE_INDEX:      Rouge_OnPlayerDeath(client);
        case AMY_INDEX:        Amy_OM_CleanupState(client);
        case CREAM_INDEX:      Cream_OnPlayerDeath(client);
        case SALLY_INDEX:      Sally_OnPlayerDeath(client);
        case EGGMAN_INDEX:     Eggman_OnClientDisconnect(client);
        case SAGE_INDEX:       Sage_ResetState(client);

        case BLAZE_INDEX:      { Blaze_ResetGameplay(client, true); Blaze_KillAvatar(client); }
        case SILVER_INDEX:     { Silver_ResetGameplay(client, true); Silver_KillAvatar(client); }

        case KOLOSSOS_INDEX:   Kolossos_CleanupState(client);
    }
}

public void OnPlayerSelectCharacter(int client)
{
    if (!IsClientInGame(client)) return;

    int charIdx = g_iPlayerCharIdx[client];
    if (charIdx < 0 || charIdx >= MAX_CHARS) return;

    FireCharSignal(client, charIdx);

    ClientCommand(client, "bind z sm_sjs_ability1");
    ClientCommand(client, "bind x sm_sjs_ability2");
    if (charIdx == AMY_INDEX)
    {
        ClientCommand(client, "bind c sm_amymodo");
        ClientCommand(client, "bind v sm_sjs_ability3");
        ClientCommand(client, "bind b sm_sjs_ability4");
    }
    else
    {
        ClientCommand(client, "bind c sm_sjs_ability3");
        ClientCommand(client, "unbind v");

        if (charIdx == ROUGE_INDEX || charIdx == KOLOSSOS_INDEX || charIdx == SONIC_INDEX)
            ClientCommand(client, "bind b sm_sjs_ability4");
        else
            ClientCommand(client, "unbind b");
    }

    char ability1[32], ability2[32];

    switch (charIdx)
    {
        case SONIC_INDEX:      { ability1 = "Spindash / DropDash"; ability2 = "Peel Out"; }
        case TAILS_INDEX:      { ability1 = "Laser";         ability2 = "Vuelo"; }
        case KNUCKLES_INDEX:   { ability1 = "Puno";          ability2 = "Counter"; }
        case AMY_INDEX:        { ability1 = "Golpe AOE + Defensa / Dash"; ability2 = "Cartas del Tarot"; }
        case SALLY_INDEX:      { ability1 = "Escudo Fuego";  ability2 = "Escudo Burbuja"; }
        case SHADOW_INDEX:     { ability1 = "Chaos Snap";    ability2 = "Chaos Blast"; }
        case ROUGE_INDEX:      { ability1 = "Barrido";       ability2 = "Contragolpe"; }
        case CREAM_INDEX:      { ability1 = "Curar";         ability2 = "Revivir"; }
        case METALSONIC_INDEX: { ability1 = "Destructive Charge"; ability2 = "V. Maximum Overdrive"; }
        case EGGMAN_INDEX:     { ability1 = "Badnik Mines";  ability2 = "Death Egg Laser"; }
        case SAGE_INDEX:       { ability1 = "Set activo (Z)"; ability2 = "Set activo (X)"; }

        case BLAZE_INDEX:      { ability1 = "(modelo CST)";  ability2 = "(sin habilidades)"; }
        case SILVER_INDEX:     { ability1 = "(modelo CST)";  ability2 = "(sin habilidades)"; }

        case KOLOSSOS_INDEX:   { ability1 = "Avalancha";     ability2 = "Agarre"; }
    }

    PrintToChat(client, "[SonicJump] Personaje: %s", g_CharNames[charIdx]);
    PrintToChat(client, "[Controles] Z: %s | X: %s", ability1, ability2);

    if (charIdx == METALSONIC_INDEX)
        Metal_ApplyMaxHealth(client);

    if (charIdx == ROUGE_INDEX)
        Rouge_ApplyMaxHealth(client);
    else if (g_bRougeMaxHpApplied[client])
        Rouge_RestoreMaxHealth(client);

    if (charIdx == SONIC_INDEX)
    {
        PrintToChat(client, "[Sonic] Z = SPINDASH en suelo (bola que arrasa) / DROPDASH en el aire (picoada que aterriza en bola). X = PEEL OUT (carga 3s -> carrera turbo; toca a un caidor para levantarlo). C = HOMING ATTACK encadenable.");
        PrintToChat(client, "[Sonic] Anillos: el dano se gasta en anillos antes que en vida (se recargan golpeando con la bola). Ajustes: sm_soniccd");
    }

    if (charIdx == AMY_INDEX)
    {
        PrintToChat(client, "[Amy OM] Z = GOLPE EN AREA + DEFENSA (el que te toque en %.1fs queda aturdido sin ragdoll) | C = alterna AREA <-> DASH | V = LANZAR MARTILLO (2 veces: arma y lanza) | B = CICLA MODO DEL MARTILLO: COMUN -> BUMERAN -> LSA DE MARTILLO (el lanzado ENCADENA solo entre enemigos y vuelve a tu mano)", 2.0);
        PrintToChat(client, "[Amy OM] X = CARTAS DEL TAROT (2 de 6 — la X en cooldown te re-muestra la mano y sus efectos exactos) | BUMERAN: gira de verdad, alcance %.0fu, dano tipo CORTE, golpea en ida y vuelta | COMUN: tiro recto clasico | Cartas del super tank: sm_amysupertank | Reducciones del equipo: sm_defensas", 2325.0);
    }

    if (charIdx == TAILS_INDEX)
    {
        PrintToChat(client, "[Tails] C (habilidad 3) = CAMBIAR EL MODO DEL CAÑÓN: Laser -> Burst -> Orbs -> Shockwave. Sin cooldown (tambien: sm_tailscannon). El disparo sigue en la Z.");
    }

    if (charIdx == SAGE_INDEX)
    {
        PrintToChat(client, "[Sage] C = CAMBIAR DE SET (tambien: sm_sageset). Slot 4 reservado para tu modo propio.");
        Sage_AnnounceSet(client);
    }

    if (charIdx == KNUCKLES_INDEX)
    {
        PrintToChat(client, "[Knuckles] C (habilidad 3) = METEOR STRIKE: en el AIRE te elevas, apuntas y con la 2a pulsacion de C te lanzas en picada con MEGA EXPLOSION; EN TIERRA lanzas la ESFERA DE FUEGO. Z = carga del puno (suelta con CLICK, [R] cancela). X = POSTURA DEFENSIVA (contra). En el aire planeas y te agarras de las paredes (salto para soltarte).");
        PrintToChat(client, "[Knuckles OM] Avatar knuckles.mdl activo (knux_avatar 1): te ves como el Knuckles real, con planeo, agarre de pared, tintes de carga/bloqueo y ragdoll al morir.");
    }

    if (charIdx == METALSONIC_INDEX)
        PrintToChat(client, "[Metal] C (habilidad 3) = V. MAXIMUM OVERDRIVE (aura electrica + velocidad; Espacio = levitar). Z = embestida | X = Self Repair.");
    if (charIdx == ROUGE_INDEX)
    {
        PrintToChat(client, "[Rouge v11.0] Z = BARRIDO en AREA (cd 6s, stun 2.5s apilable) | X = CONTRAGOLPE 6s (= al de Knuckles: tank, agarres, vomito, proyectiles) | C = BAT BOMB (cd 13s) | B = ONDA NEGRA (reintegrada).");
        PrintToChat(client, "[Rouge v11.0] VUELO estilo KNUCKLES: tap de SPACE EN EL AIRE = planeo que se queda SOLO (nada de mantener), cada tap nuevo = ALETEO que la SUBE (energía), WASD dirige, SHIFT frena en el aire, pared = agarrarse (SPACE = lanzarse y sigue planeando). Moviéndose usa la anim glide nueva (modelo v15). Vida 125 + reducción 20/35/50%% + evasión de agarres y vómitos.");
    }

    if (charIdx == SHADOW_INDEX)
    {
        PrintToChat(client, "[Shadow] Z = CHAOS SNAP (teleport; golpea al especial en la trayectoria) | X = CHAOS BLAST (explosión devastadora) | bajo 50 HP = ANILLOS INHIBIDORES (daño -50%%, velocidad +30%%).");
        PrintToChat(client, "[Shadow] Movilidad: salto con IMPULSO hacia adelante + steering aéreo WASD; mantén SPACE en el aire = HOVER SHOES (caída lenta + deslizamiento con chispas).");
        if (g_bShadowModelOK && g_cvShadowAvatar != null && g_cvShadowAvatar.BoolValue)
            PrintToChat(client, "[Shadow] Avatar shadow.mdl activo (shadow_avatar 1): te ves como el Shadow real, con FSM de anims, tinte rojo en rage y ragdoll al morir.");
    }

    if (charIdx == EGGMAN_INDEX)
    {
        PrintToChat(client, "[Eggman] Pasiva EGGMOBILE JET: salta de nuevo en el aire para propulsarte. Inmune a caidas y acido.");
    }

    if (charIdx == BLAZE_INDEX || charIdx == SILVER_INDEX)
    {
        PrintToChat(client, "[%s] El guard aplica tu modelo \x05%s.cfg\x01 al instante y tu avatar espejo se monta solo (blaze.mdl / silver.mdl del VPK OM).", g_CharNames[charIdx], g_sCstCharKeys[charIdx]);
        PrintToChat(client, "[%s] \x04Z\x01 kick/sol dash + \x04X\x01 javelin/solflame (Blaze) | \x04Z\x01 suspension + \x04X\x01 rocas + \x04C\x01 rebobinado + \x04SPACE\x01 levitacion (Silver) — el kit del GMod. Dano de caida 0 con el avatar montado (Anti caida v3.3).", g_CharNames[charIdx]);
    }
}

void FireCharSignal(int client, int charIdx)
{

    if (charIdx < 0 || charIdx >= MAX_CHARS)
        CSTGuard_Clear(client);
    else
        CSTGuard_Signal(client, g_sCstCharKeys[charIdx]);

    PathSense_OnCharSignal(client, charIdx);

    AvatarHide_OnCharSignal(client, charIdx);

    if (g_fwdOnCharacterChanged == null) return;
    Call_StartForward(g_fwdOnCharacterChanged);
    Call_PushCell(client);
    Call_PushCell(charIdx);
    Call_Finish();
}

public Action Cmd_OpenCharMenu(int client, int args)
{
    client = Sonic_SoloClient(client);
    if (!IsValidClient(client)) return Plugin_Handled;
    ShowCharMenu(client);
    return Plugin_Handled;
}

void ShowCharMenu(int client)
{
    Menu menu = new Menu(MenuHandler_Char);
    menu.SetTitle("Selecciona tu personaje");
    char info[8], display[96];
    char ownerSteam[32], clientSteam[32]; GetClientSteamID(client, clientSteam);

    for (int i = 0; i < MAX_CHARS; i++) {
        IntToString(i, info, sizeof(info));
        bool amy = (i == AMY_INDEX), allowedAmy = IsClientAmyAllowed(client);
        bool sage = (i == SAGE_INDEX), allowedSage = IsClientSageAllowed(client);
        bool takenByOther = (g_iCharTakenBy[i] != 0 && g_iCharTakenBy[i] != client);
        bool ownedByOther = false;

        if (!Sonic_IsSoloGame() && GetCharOwnerSteam(i, ownerSteam)) {
            if (!clientSteam[0] || !StrEqual(ownerSteam, clientSteam)) ownedByOther = true;
        }
        bool off = !OM_CharSelectable(i);
        bool disabled = off || takenByOther || ownedByOther || (amy && !allowedAmy) || (sage && !allowedSage);
        char status[48] = "";
        if (off) strcopy(status, sizeof(status), " (Apagado om_char)");
        else if (disabled) strcopy(status, sizeof(status), " (No disponible)");
        else if (g_iPlayerCharIdx[client] == i) strcopy(status, sizeof(status), " [Actual]");
        Format(display, sizeof(display), "%s%s", g_CharNames[i], status);
        menu.AddItem(info, display, disabled ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    }
    menu.AddItem("nochar", "Sin personaje");
    menu.ExitButton = true;
    menu.Display(client, 20);
}

public int MenuHandler_Char(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_End) delete menu;
    else if (action == MenuAction_Select) {
        char info[16]; menu.GetItem(item, info, sizeof(info));
        if (StrEqual(info, "nochar")) {
            int prev = g_iPlayerCharIdx[client];
            if (0 <= prev < MAX_CHARS) {
                if (g_iCharTakenBy[prev] == client) g_iCharTakenBy[prev] = 0;
                char ownerSteam[32], clientSteam[32];
                if (GetCharOwnerSteam(prev, ownerSteam) && GetClientSteamID(client, clientSteam) && StrEqual(ownerSteam, clientSteam)) {
                    RemoveCharOwner(prev); SaveOwnersToFile();
                }
            }
            g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX;
            Sonic_SafeSetCookie(client, g_hCharCookie, "");
            FireCharSignal(client, INVALID_CHAR_INDEX);
            PrintToChat(client, "[SonicJump] Personaje desactivado.");
            if (g_iPlayerSoundIdx[client] == INVALID_SOUND_INDEX) ShowJumpSoundMenu(client);
            else ShowCharMenu(client);
            return 0;
        }
        int idx = StringToInt(info);

        if (!OM_CharEnabled(idx)) {
            PrintToChat(client, "[SonicJump] %s esta apagado (om_char).", g_CharNames[idx]);
            ShowCharMenu(client);
            return 0;
        }
        if (idx == AMY_INDEX && !IsClientAmyAllowed(client)) {
            PrintToChat(client, "[SonicJump] Amy es exclusiva."); ShowCharMenu(client); return 0;
        }

        if (idx == SAGE_INDEX && !IsClientSageAllowed(client)) {
            PrintToChat(client, "[SonicJump] Sage es exclusiva de administradores."); ShowCharMenu(client); return 0;
        }
        if (!IsCharAvailableForClient(idx, client)) {
            PrintToChat(client, "[SonicJump] %s no disponible.", g_CharNames[idx]); ShowCharMenu(client); return 0;
        }
        int prev = g_iPlayerCharIdx[client];
        if (0 <= prev < MAX_CHARS && g_iCharTakenBy[prev] == client) g_iCharTakenBy[prev] = 0;

        CleanupCharModuleState(client, prev);

        AssignCharacterToClient(idx, client);
        g_iPlayerCharIdx[client] = idx;
        char cookie[8]; IntToString(idx, cookie, sizeof(cookie));
        Sonic_SafeSetCookie(client, g_hCharCookie, cookie);
        SetCharOwnerSteam(idx, client); SaveOwnersToFile();

        OnPlayerSelectCharacter(client);

        if (g_iPlayerSoundIdx[client] == INVALID_SOUND_INDEX) ShowJumpSoundMenu(client);
        else ShowCharMenu(client);
    }
    return 0;
}

void LoadPlayerCharChoice(int client)
{
    if (!IsValidClient(client)) return;
    char buf[8]; GetClientCookie(client, g_hCharCookie, buf, sizeof(buf));
    if (!buf[0]) return;
    int idx = StringToInt(buf);
    if (!(0 <= idx < MAX_CHARS)) { g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX; return; }

    if (!OM_CharEnabled(idx)) {
        g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX;
        SetClientCookie(client, g_hCharCookie, "");
        ShowCharMenu(client);
        return;
    }
    if (idx == AMY_INDEX && !IsClientAmyAllowed(client)) {
        g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX; SetClientCookie(client, g_hCharCookie, ""); return;
    }

    if (idx == SAGE_INDEX && !IsClientSageAllowed(client)) {
        g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX; SetClientCookie(client, g_hCharCookie, ""); return;
    }
    if (!IsCharAvailableForClient(idx, client)) {
        g_iPlayerCharIdx[client] = INVALID_CHAR_INDEX; return;
    }
    AssignCharacterToClient(idx, client);
    g_iPlayerCharIdx[client] = idx;
    SetCharOwnerSteam(idx, client); SaveOwnersToFile();

    FireCharSignal(client, idx);
}

public Action Cmd_ShowCharInfo(int client, int args)
{
    client = Sonic_SoloClient(client);
    char steam[32]; GetClientSteamID(client, steam);
    PrintToChat(client, "[SonicJump] ID: %s | Snd: %d | Char: %d", steam, g_iPlayerSoundIdx[client], g_iPlayerCharIdx[client]);
    return Plugin_Handled;
}

public Action Cmd_FreeAllChars(int client, int args)
{
    client = Sonic_SoloClient(client);
    ClearAllCharOwners(); SaveOwnersToFile();
    for (int i = 0; i < MAX_CHARS; i++) g_iCharTakenBy[i] = 0;
    for (int i = 1; i <= MaxClients; i++) {

        if (!IsClientInGame(i) || (IsFakeClient(i) && !Sonic_IsSoloHost(i))) continue;
        g_iPlayerCharIdx[i] = INVALID_CHAR_INDEX;
        FireCharSignal(i, INVALID_CHAR_INDEX);
    }
    PrintToChatAll("[SonicJump] Personajes liberados.");
    return Plugin_Handled;
}

static const char g_sSuiteLegacyCfgs[][] = {
    "cfg/sourcemod/Tails_Abilities.cfg",
    "cfg/sourcemod/Speed_Sonic.cfg",
    "cfg/sourcemod/sonic_jump_survivors.cfg",
    "cfg/sourcemod/Knuckles_Abilities.cfg",
    "cfg/sourcemod/Amy_Abilities.cfg",
    "cfg/sourcemod/Sally_Abilities.cfg",
    "cfg/sourcemod/Rouge_Abilities.cfg",
    "cfg/sourcemod/Cream_Abilities.cfg",
    "cfg/sourcemod/Eggman_Abilities.cfg"
};

void SuiteCfg_CollectAndHook()
{
    char name[64];
    bool isCmd; int flags;

    Handle search = FindFirstConCommand(name, sizeof(name), isCmd, flags);
    if (search == INVALID_HANDLE) return;

    int hooked = 0;
    do {
        if (isCmd) continue;
        if (!SuiteCfg_IsOurs(name)) continue;

        ConVar cv = FindConVar(name);
        if (cv != null)
        {
            HookConVarChange(cv, OnSuiteCvarChanged);
            hooked++;
        }
    } while (FindNextConCommand(search, name, sizeof(name), isCmd, flags));
    CloseHandle(search);

    LogMessage("[Suite] Config unica Sonic_Suite.cfg: %d cvars bajo auto-guardado", hooked);
}

void SuiteCfg_DeleteLegacyFiles()
{
    int removed = 0;
    char first[128];
    for (int i = 0; i < sizeof(g_sSuiteLegacyCfgs); i++)
    {
        if (!FileExists(g_sSuiteLegacyCfgs[i]))
            continue;

        if (DeleteFile(g_sSuiteLegacyCfgs[i]))
        {
            if (removed == 0)
                strcopy(first, sizeof(first), g_sSuiteLegacyCfgs[i]);
            removed++;
        }
        else
        {
            LogMessage("[Suite] v3.77.8 WARNING: no se pudo borrar %s (permisos? abierto?)", g_sSuiteLegacyCfgs[i]);
        }
    }

    if (removed > 0)
        LogMessage("[Suite] v3.77.8: %d cfg individuales residuales BORRADOS del server (ej. %s). Unica config: Sonic_Suite.cfg", removed, first);
}

public Action Cmd_CreateRagdoll(int client, int args)
{
    client = Sonic_SoloClient(client);
    CreateSonicRagdoll(client);
    return Plugin_Handled;
}

bool Sonic_IsSoloGame()
{
    return !IsDedicatedServer() && !Sonic_AnyRealClient();
}

public void CvarChanged_OMHudInterval(ConVar convar, const char[] oldValue, const char[] newValue)
{
    if (g_hOMHudTimer != null)
    {
        KillTimer(g_hOMHudTimer);
        g_hOMHudTimer = null;
    }

    for (int i = 1; i <= MaxClients; i++)
        g_sOMHudLast[i][0] = '\0';
    g_hOMHudTimer = CreateTimer(g_cvOMHudInterval.FloatValue, T_OMStatusHUD, _, TIMER_REPEAT);
}

public void CreateSonicRagdoll(int client)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client)) return;
    float pos[3], ang[3], vel[3];
    GetClientAbsOrigin(client, pos); GetClientAbsAngles(client, ang); GetEntPropVector(client, Prop_Data, "m_vecVelocity", vel);
    char model[PLATFORM_MAX_PATH]; GetClientModel(client, model, sizeof(model));
    int ent = CreateEntityByName("prop_ragdoll");
    if (ent == -1) return;
    DispatchKeyValue(ent, "model", model); DispatchKeyValue(ent, "spawnflags", "4");
    DispatchSpawn(ent); TeleportEntity(ent, pos, ang, vel);
    SetEntityRenderColor(ent, 255, 255, 255, 255); SetEntityMoveType(ent, MOVETYPE_VPHYSICS);
    SetEntPropEnt(ent, Prop_Send, "m_hOwnerEntity", client);
    SetVariantString("OnUser1 !self:kill::15.0:1"); AcceptEntityInput(ent, "AddOutput"); AcceptEntityInput(ent, "FireUser1");
}

void MaybePromptMenus(int client)
{
    if (!IsValidClient(client)) return;
    if (!IsFakeClient(client) && !g_bOMSpawned[client])
    {
        g_bOMMenuPending[client] = true;
        return;
    }
    OM_OpenPendingMenus(client);
}
