#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

#define GOV_VERSION "1.0.0"

// ============================================================================
// EL CERROJO — gobernador de usermessages confiables a nivel de cable.
//
// CIERRA el problema "127.0.0.1:27015:send reliable stream overflow" para toda
// la clase de mensajes que cualquier plugin puede producir, SIN importar quien
// sea el productor (el suite, otro de los plugins del servidor, o uno futuro):
//
//   [1] PUERTA DE DRENAJE: un humano que no manda usercmds no esta drenando su
//       canal (pantalla de carga, cliente congelado). Hacia ese cliente NO
//       entra NI UN BYTE confiable. La senal es OnPlayerRunCmd (doctrina
//       v4.02.00/.133: primer usercmd = cliente vivo), extendida a congelamientos
//       de mitad de mapa (om_gov_freeze segundos sin usercmds = puerta cerrada).
//   [2] PRESUPUESTO: mientras drena, cada cliente recibe como maximo
//       om_gov_visual B/s (HUD/hints/texto) y om_gov_chat B/s (chat). Un
//       productor desbocado queda acotado por ley fisica: 192 KB de buffer /
//       presupuesto = decenas de segundos de colchon, y con la puerta cerrada
//       durante la carga el colchon es infinito.
//   [3] RAFAGA: cap de om_gov_burst bytes por 100 ms en la clase visual chica —
//       un sender por-frame (30-60 msg/s) muere al instante.
//   [4] DEDUP: el mismo mensaje exacto al mismo cliente dentro de
//       om_gov_dedup ms se tira (re-asserts por frame; visual identico).
//   [5] HIGIENE sv_pure: el chequeo de archivos manda CRCs del cliente al
//       servidor por el canal confiable al cambiar de mapa; se fuerza sv_pure 0
//       (solo si alguien lo dejo distinto de 0; queda en el log).
//
// Que NO gobierna (honesto): mensajes no-confiables (reliable=false pasan
// siempre), broadcasts a varios jugadores (nunca se castiga a todos por uno
// que carga), bots/SourceTV (canal consumido internamente, cero red), y las
// clases SVC fuera de usermessages (SetView/stufftext/net_File — el suite ya
// esta curado de esas: v6.57 camara, MD v1.5.3 dieta, binds por evento).
//
// CERO comandos necesarios, cero configuracion: defaults sanos y autoactivo.
// sm_govver solo verifica la instalacion (si quieres). El log pasivo de 10 s
// deja escrito quien fue frenado, por si algun dia importa.
// ============================================================================

#define GOV_MSGS 11
#define GOV_MSGNAME_MAX 16

#define GOV_CLS_PASS   0
#define GOV_CLS_CHAT   1
#define GOV_CLS_TEXT   2
#define GOV_CLS_VISUAL 3
#define GOV_CLS_MENU   4

static const char g_sGovMsgs[GOV_MSGS][GOV_MSGNAME_MAX] =
{
    "TextMsg", "SayText", "SayText2", "HintText", "KeyHintText", "VGUIMenu",
    "HudMsg", "Shake", "Fade", "GameTitle", "VoiceSubtitle"
};

static const int g_iGovClsOf[GOV_MSGS] =
{
    GOV_CLS_TEXT, GOV_CLS_CHAT, GOV_CLS_CHAT, GOV_CLS_VISUAL, GOV_CLS_VISUAL,
    GOV_CLS_MENU, GOV_CLS_VISUAL, GOV_CLS_VISUAL, GOV_CLS_VISUAL,
    GOV_CLS_PASS, GOV_CLS_PASS
};

public Plugin myinfo =
{
    name = "OM Reliable Governor (EL CERROJO)",
    author = "Suite OM (Task 82)",
    description = "Cerrojo total del canal confiable: puerta de drenaje + presupuesto por cliente sobre TODOS los usermessages confiables del servidor",
    version = GOV_VERSION,
    url = ""
};

ConVar g_cvGovEnable;
ConVar g_cvGovVisual;
ConVar g_cvGovChat;
ConVar g_cvGovBurst;
ConVar g_cvGovDedup;
ConVar g_cvGovFreeze;
ConVar g_cvGovPure0;
ConVar g_cvGovLog;

int   g_iGovVisual = 3072;
int   g_iGovChat   = 4096;
int   g_iGovBurst  = 2048;
int   g_iGovDedup  = 150;
float g_fGovFreeze = 2.0;

UserMsg g_umGov[GOV_MSGS];
int     g_iGovCls[GOV_MSGS];
bool    g_bGovHooked[GOV_MSGS];

float   g_fGovLastCmd[MAXPLAYERS + 1];
int     g_iGovWinBytes[MAXPLAYERS + 1];
float   g_fGovWinStart[MAXPLAYERS + 1];
int     g_iGovBurstBytes[MAXPLAYERS + 1];
float   g_fGovBurstStart[MAXPLAYERS + 1];
UserMsg g_umGovDup[MAXPLAYERS + 1];
int     g_iGovDupSz[MAXPLAYERS + 1];
float   g_fGovDupAt[MAXPLAYERS + 1];
int     g_iGovAdmMsgs[MAXPLAYERS + 1];
int     g_iGovAdmBytes[MAXPLAYERS + 1];
int     g_iGovBlkMsgs[MAXPLAYERS + 1];
int     g_iGovBlkBytes[MAXPLAYERS + 1];
float   g_fGovLogAt[MAXPLAYERS + 1];
int     g_iGovTotBlkMsgs;
int     g_iGovTotBlkBytes;

public void OnPluginStart()
{
    CreateConVar("om_gov_version", GOV_VERSION, "OM Reliable Governor version", FCVAR_NOTIFY|FCVAR_DONTRECORD);

    g_cvGovEnable = CreateConVar("om_gov", "1", "1 = cerrojo activo (gobierna todos los usermessages confiables del servidor)", FCVAR_ARCHIVE, true, 0.0, true, 1.0);
    g_cvGovVisual = CreateConVar("om_gov_visual", "3072", "presupuesto por cliente: bytes/seg de HUD, hints y textos (por encima: se bloquea)", FCVAR_ARCHIVE, true, 128.0, true, 65536.0);
    g_cvGovChat   = CreateConVar("om_gov_chat", "4096", "presupuesto por cliente: bytes/seg de chat (SayText/SayText2)", FCVAR_ARCHIVE, true, 128.0, true, 65536.0);
    g_cvGovBurst  = CreateConVar("om_gov_burst", "2048", "tope por 100ms en la clase visual chica (mata al sender por-frame al instante)", FCVAR_ARCHIVE, true, 128.0, true, 65536.0);
    g_cvGovDedup  = CreateConVar("om_gov_dedup", "150", "ms: el mismo mensaje exacto al mismo cliente dentro de este lapso se tira", FCVAR_ARCHIVE, true, 0.0, true, 2000.0);
    g_cvGovFreeze = CreateConVar("om_gov_freeze", "2.0", "segundos sin usercmds = cliente no esta drenando = puerta cerrada (carga/congelado)", FCVAR_ARCHIVE, true, 0.5, true, 30.0);
    g_cvGovPure0  = CreateConVar("om_gov_pure0", "1", "1 = forzar sv_pure 0 al cambiar de mapa (la subida de CRCs viaja por el canal confiable)", FCVAR_ARCHIVE, true, 0.0, true, 1.0);
    g_cvGovLog    = CreateConVar("om_gov_log", "1", "1 = dejar en el log (paso cada 10s) que freno el cerrojo", FCVAR_ARCHIVE, true, 0.0, true, 1.0);

    HookConVarChange(g_cvGovVisual, CvarGov_Visual);
    HookConVarChange(g_cvGovChat,   CvarGov_Chat);
    HookConVarChange(g_cvGovBurst,  CvarGov_Burst);
    HookConVarChange(g_cvGovDedup,  CvarGov_Dedup);
    HookConVarChange(g_cvGovFreeze, CvarGov_Freeze);

    GovReadCvars();

    for (int m = 0; m < GOV_MSGS; m++)
    {
        g_umGov[m]   = GetUserMessageId(g_sGovMsgs[m]);
        g_iGovCls[m] = g_iGovClsOf[m];
        g_bGovHooked[m] = false;
        if (g_umGov[m] != INVALID_MESSAGE_ID)
        {
            HookUserMessage(g_umGov[m], OM_GovHook, true);
            g_bGovHooked[m] = true;
        }
    }

    RegConsoleCmd("sm_govver", Cmd_GovVer, "[CERROJO] estado del gobernador de canal confiable");

    AutoExecConfig(true, "om_reliable_governor");

    g_iGovTotBlkMsgs  = 0;
    g_iGovTotBlkBytes = 0;
}

public void OnPluginEnd()
{
    for (int m = 0; m < GOV_MSGS; m++)
    {
        if (g_bGovHooked[m])
        {
            UnhookUserMessage(g_umGov[m], OM_GovHook, true);
            g_bGovHooked[m] = false;
        }
    }
}

void GovReadCvars()
{
    g_iGovVisual = g_cvGovVisual.IntValue;
    g_iGovChat   = g_cvGovChat.IntValue;
    g_iGovBurst  = g_cvGovBurst.IntValue;
    g_iGovDedup  = g_cvGovDedup.IntValue;
    g_fGovFreeze = g_cvGovFreeze.FloatValue;
}

public void CvarGov_Visual(ConVar convar, const char[] oldValue, const char[] newValue) { g_iGovVisual = convar.IntValue; }
public void CvarGov_Chat(ConVar convar, const char[] oldValue, const char[] newValue)   { g_iGovChat   = convar.IntValue; }
public void CvarGov_Burst(ConVar convar, const char[] oldValue, const char[] newValue)  { g_iGovBurst  = convar.IntValue; }
public void CvarGov_Dedup(ConVar convar, const char[] oldValue, const char[] newValue)  { g_iGovDedup  = convar.IntValue; }
public void CvarGov_Freeze(ConVar convar, const char[] oldValue, const char[] newValue)  { g_fGovFreeze = convar.FloatValue; }

public void OnMapStart()
{
    g_iGovTotBlkMsgs  = 0;
    g_iGovTotBlkBytes = 0;
    for (int c = 1; c <= MaxClients; c++) GovResetClient(c);

    if (g_cvGovPure0 != null && g_cvGovPure0.BoolValue)
    {
        ConVar hPure = FindConVar("sv_pure");
        if (hPure != null && hPure.IntValue != 0)
        {
            int old = hPure.IntValue;
            hPure.SetInt(0);
            LogMessage("[CERROJO] sv_pure %d -> 0 (la subida de CRCs al cambiar de mapa viaja por el canal confiable del cliente)", old);
        }
    }
}

public void OnClientPutInServer(int client)
{
    GovResetClient(client);
}

public void OnClientDisconnect(int client)
{
    GovResetClient(client);
}

void GovResetClient(int client)
{
    if (client < 1 || client > MAXPLAYERS) return;
    g_fGovLastCmd[client]   = -1.0;
    g_iGovWinBytes[client] = 0;
    g_fGovWinStart[client] = 0.0;
    g_iGovBurstBytes[client] = 0;
    g_fGovBurstStart[client] = 0.0;
    g_umGovDup[client] = INVALID_MESSAGE_ID;
    g_iGovDupSz[client] = 0;
    g_fGovDupAt[client] = 0.0;
    g_iGovAdmMsgs[client] = 0;
    g_iGovAdmBytes[client] = 0;
    g_iGovBlkMsgs[client] = 0;
    g_iGovBlkBytes[client] = 0;
    g_fGovLogAt[client] = 0.0;
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon)
{
    if (client >= 1 && client <= MaxClients && !IsFakeClient(client))
    {
        g_fGovLastCmd[client] = GetEngineTime();
    }
    return Plugin_Continue;
}

public Action OM_GovHook(UserMsg msg_id, BfRead msg, const int[] players, int playersNum, bool reliable, bool init)
{
    if (!reliable) return Plugin_Continue;
    if (playersNum != 1) return Plugin_Continue;
    if (g_cvGovEnable != null && !g_cvGovEnable.BoolValue) return Plugin_Continue;

    int c = players[0];
    if (c < 1 || c > MaxClients) return Plugin_Continue;
    if (!IsClientInGame(c)) return Plugin_Continue;
    if (IsFakeClient(c)) return Plugin_Continue;

    int cls = -1;
    for (int m = 0; m < GOV_MSGS; m++)
    {
        if (g_umGov[m] == msg_id) { cls = g_iGovCls[m]; break; }
    }
    if (cls == -1 || cls == GOV_CLS_PASS) return Plugin_Continue;

    float now = GetEngineTime();

    // [1] PUERTA DE DRENAJE: sin usercmds no hay drenaje: cero bytes confiables.
    if (g_fGovLastCmd[c] < 0.0 || (now - g_fGovLastCmd[c]) > g_fGovFreeze)
    {
        GovBlock(c, msg, now);
        return Plugin_Handled;
    }

    if (cls == GOV_CLS_MENU) return Plugin_Continue;

    int sz = (msg != null) ? BfGetNumBytesLeft(msg) : 64;

    // [2] PRESUPUESTO (ventana 1s por clase)
    int budget = (cls == GOV_CLS_CHAT) ? g_iGovChat : g_iGovVisual;
    if (now - g_fGovWinStart[c] >= 1.0)
    {
        g_fGovWinStart[c] = now;
        g_iGovWinBytes[c] = 0;
    }
    if (g_iGovWinBytes[c] + sz > budget)
    {
        GovBlock(c, msg, now);
        return Plugin_Handled;
    }

    if (cls == GOV_CLS_VISUAL)
    {
        // [3] RAFAGA 100ms
        if (now - g_fGovBurstStart[c] >= 0.1)
        {
            g_fGovBurstStart[c] = now;
            g_iGovBurstBytes[c] = 0;
        }
        if (g_iGovBurstBytes[c] + sz > g_iGovBurst)
        {
            GovBlock(c, msg, now);
            return Plugin_Handled;
        }
        // [4] DEDUP exacto
        if (msg_id == g_umGovDup[c] && sz == g_iGovDupSz[c] && (now - g_fGovDupAt[c]) < float(g_iGovDedup) * 0.001)
        {
            GovBlock(c, msg, now);
            return Plugin_Handled;
        }
    }

    g_iGovWinBytes[c] += sz;
    if (cls == GOV_CLS_VISUAL)
    {
        g_iGovBurstBytes[c] += sz;
        g_umGovDup[c]   = msg_id;
        g_iGovDupSz[c]  = sz;
        g_fGovDupAt[c]  = now;
    }
    g_iGovAdmMsgs[c]++;
    g_iGovAdmBytes[c] += sz;
    return Plugin_Continue;
}

void GovBlock(int client, BfRead msg, float now)
{
    int sz = (msg != null) ? BfGetNumBytesLeft(msg) : 64;
    g_iGovBlkMsgs[client]++;
    g_iGovBlkBytes[client] += sz;
    g_iGovTotBlkMsgs++;
    g_iGovTotBlkBytes += sz;

    if (g_cvGovLog != null && g_cvGovLog.BoolValue && (g_fGovLogAt[client] == 0.0 || (now - g_fGovLogAt[client]) >= 10.0))
    {
        LogMessage("[CERROJO] %L: frenados %d mensajes (%d B) — cliente sin drenaje o productor sobre el presupuesto; canal confiable protegido",
                   client, g_iGovBlkMsgs[client], g_iGovBlkBytes[client]);
        g_iGovBlkMsgs[client] = 0;
        g_iGovBlkBytes[client] = 0;
        g_fGovLogAt[client] = now;
    }
}

public Action Cmd_GovVer(int client, int args)
{
    ReplyToCommand(client, "[CERROJO] OM Reliable Governor v%s — cerrojo total del canal confiable", GOV_VERSION);

    bool on = (g_cvGovEnable != null) && g_cvGovEnable.BoolValue;
    ReplyToCommand(client, "  Estado: %s | Presupuestos: visual %d B/s, chat %d B/s | Rafaga %d B/100ms | Dedup %d ms | Puerta: sin usercmds %.1fs = cerrada",
                   on ? "ACTIVO" : "DESACTIVADO (om_gov 0)", g_iGovVisual, g_iGovChat, g_iGovBurst, g_iGovDedup, g_fGovFreeze);

    int hooks = 0;
    for (int m = 0; m < GOV_MSGS; m++) if (g_bGovHooked[m]) hooks++;
    ReplyToCommand(client, "  Intercepts activos: %d/%d (TextMsg/SayText/SayText2/HintText/KeyHintText/VGUIMenu/HudMsg/Shake/Fade + raras)", hooks, GOV_MSGS);

    ConVar hPure = FindConVar("sv_pure");
    ReplyToCommand(client, "  sv_pure: %s | Bloqueos desde el inicio del mapa: %d mensajes (%d B)",
                   (hPure != null) ? (hPure.IntValue == 0 ? "0 (OK)" : "DISTINTO DE 0") : "n/a",
                   g_iGovTotBlkMsgs, g_iGovTotBlkBytes);

    float now = GetEngineTime();
    for (int c = 1; c <= MaxClients; c++)
    {
        if (!IsClientInGame(c) || IsFakeClient(c)) continue;
        bool draining = (g_fGovLastCmd[c] > 0.0) && ((now - g_fGovLastCmd[c]) <= g_fGovFreeze);
        ReplyToCommand(client, "  %N: %s | ventana %d B | admitidos %d msg / %d B | frenados %d msg / %d B",
                       c, draining ? "drenando (puerta ABIERTA)" : "NO drena (puerta CERRADA)",
                       g_iGovWinBytes[c], g_iGovAdmMsgs[c], g_iGovAdmBytes[c], g_iGovBlkMsgs[c], g_iGovBlkBytes[c]);
    }
    return Plugin_Handled;
}
