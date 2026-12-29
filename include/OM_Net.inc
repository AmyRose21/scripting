// =====================================================================
// OM_Net.inc — v1.0-OM: NETWORK HYGIENE HELPERS for the whole suite
// (Task 91, 2026-12-29). Tiny, dependency-free (only <sourcemod>).
//
// WHY THIS FILE EXISTS (owner's order: "menos tosco y mucho menos
// demandante para la red"): in stock SourceMod EVERY usermessage and
// every SetView travel on the RELIABLE channel (LEARNING §5tredecies /
// §5octodecies). A per-frame PrintCenterText / PrintHintText /
// SetClientViewEntity inside a PreThink or a 0.1 s timer is therefore a
// reliable message PER FRAME (60-100/s per client) even when the text did
// not change. The wire-level governor (om_reliable_governor) caps that
// from outside, but the clean fix is at the SOURCE: send only when the
// player can see a difference.
//
// WHAT IT PROVIDES:
//   OM_HintText(client, fmt, ...)    — PrintHintText, gated per client:
//                                      sends when the TEXT changed (max
//                                      10 Hz) or every OM_NET_REFRESH_H
//                                      seconds while unchanged (keeps a
//                                      static text alive on screen).
//                                      (OM_CenterText was dropped: no
//                                      per-tick center-text site needed it,
//                                      and an unused stock = warning 203.)
//   OM_SetView(client, ent)          — SetClientViewEntity only when the
//                                      target changed, plus a 1 Hz
//                                      re-assert while it stays the same
//                                      (recovers the view if the engine
//                                      moved it) instead of every frame.
//   OM_SetIntIfChanged(ent, prop, type, value) — write a netprop only when
//                                      the current value differs (no
//                                      redundant per-frame writes).
//   OM_Net_ResetClient(client)       — clear the per-client gates (call it
//                                      wherever g_bOMSpawned is reset).
//
// VISUAL CONTRACT: a text that today is re-sent every frame is seen by
// the player as "always there". The gate keeps sending it every
// OM_NET_REFRESH seconds (0.5 s center / 1.0 s hint — both far below the
// on-screen hold time of each channel), so it is still always there; a
// countdown text changes at most 10 times per second, which is the
// resolution the suite already prints ("%.1f").
// =====================================================================
#if defined _om_net_included
 #endinput
#endif
#define _om_net_included

#define OM_NET_VERSION "v1.0-OM"

#define OM_NET_CH_CENTER 0
#define OM_NET_CH_HINT   1
#define OM_NET_CHS       2

#define OM_NET_TEXT_MAX     192   // L4D2 center/hint lines are far shorter
#define OM_NET_CHANGED_GAP  0.10  // a CHANGING text is sent at most 10x/s
#define OM_NET_REFRESH_H    1.00  // unchanged hint text re-asserted every 1.0 s (hint lives ~7 s)
#define OM_NET_VIEW_REASSERT 1.00 // SetView re-asserted every 1 s while the target is unchanged

char  g_sOMNetLast[OM_NET_CHS][MAXPLAYERS + 1][OM_NET_TEXT_MAX];
float g_fOMNetLastAt[OM_NET_CHS][MAXPLAYERS + 1];
int   g_iOMNetViewEnt[MAXPLAYERS + 1];       // last entity index sent to SetClientViewEntity (-1 = none)
float g_fOMNetViewAt[MAXPLAYERS + 1];

// ---- reset (map start/end, put in server, disconnect) ----
void OM_Net_ResetClient(int client)
{
    if (client < 0 || client > MAXPLAYERS) return;
    for (int ch = 0; ch < OM_NET_CHS; ch++)
    {
        g_sOMNetLast[ch][client][0] = '\0';
        g_fOMNetLastAt[ch][client] = 0.0;
    }
    g_iOMNetViewEnt[client] = -1;
    g_fOMNetViewAt[client] = 0.0;
}

// the shared gate: true = SEND IT (and remember); false = nothing new for the player
bool OM_Net_TextGate(int client, int ch, const char[] text)
{
    float now = GetEngineTime();
    bool changed = !StrEqual(text, g_sOMNetLast[ch][client], false);
    float gap = changed ? OM_NET_CHANGED_GAP
                        : OM_NET_REFRESH_H;
    if (now - g_fOMNetLastAt[ch][client] < gap) return false;
    strcopy(g_sOMNetLast[ch][client], OM_NET_TEXT_MAX, text);
    g_fOMNetLastAt[ch][client] = now;
    return true;
}

// PrintHintText with the gate (drop-in: same arguments as PrintHintText)
void OM_HintText(int client, const char[] fmt, any ...)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client)) return;
    char buf[OM_NET_TEXT_MAX];
    VFormat(buf, sizeof(buf), fmt, 3);
    if (OM_Net_TextGate(client, OM_NET_CH_HINT, buf)) PrintHintText(client, "%s", buf);
}

// SetClientViewEntity without the per-frame reliable SetView: sends when the
// target changed, or every OM_NET_VIEW_REASSERT seconds as insurance
void OM_SetView(int client, int ent, bool force = false)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)) return;
    float now = GetEngineTime();
    if (!force && ent == g_iOMNetViewEnt[client] && (now - g_fOMNetViewAt[client]) < OM_NET_VIEW_REASSERT) return;
    SetClientViewEntity(client, ent);
    g_iOMNetViewEnt[client] = ent;
    g_fOMNetViewAt[client] = now;
}

// write an integer netprop only when the value differs (Prop_Send or Prop_Data)
void OM_SetIntIfChanged(int entity, PropType type, const char[] prop, int value)
{
    if (entity <= 0 || !IsValidEntity(entity)) return;
    if (GetEntProp(entity, type, prop) == value) return;
    SetEntProp(entity, type, prop, value);
}
