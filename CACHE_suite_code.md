# SUITE CODE CACHE — safety cache (what each file does and how it connects)

Last updated: 2026-12-29 (Task 91, NET LEAN: manager 4.06.04-netlean + sonic v6.62-OM + OM_Net v1.0-OM — see §0ter). Previous: 2026-12-14 (Task 86, LA PROTECCIÓN DE CORNISA + LA MÚSICA PARA TODOS SOBRE EL TANK) · repo history: owner single-commit
re-init then our pushes; the ledgers (worklog/LEARNING) are the history. CURRENT DELIVERED:
manager **v4.05.00-cornisa** (sonic.inc v6.58-OM inside + Metal.inc v6.1-OM + the ledge-hang
protection; MusicDirector **v1.6.0-unificado** ships as its own plugin) — previous delivery
manager v4.04.20-lsaarea (sonic.inc v6.58-OM inside; Sonic_LSA.sp v1.1-aislado synced).
PREVIOUS DELIVERY (Task 84, v4.04.10-elhide): the avatar weapon-hide proven ALIVE in the
4.03 build (AvatarHide v1.4-OM embedded, forensics-verified) and made VISIBLE: sm_sjsver
probes restored (AvatarHide + PathSense + CST-Guard + Music Director), avatarhide_* cvars
auto-saved. CURRENT BASE LINEAGE: 4.02.00-trio (Task 80, the TRIO: sonic + Amy + Metal
+ supports, char menu back, LA PUERTA gate, flow meter) -> 4.03.00-todos (Task 83, all 14
characters, left4dhooks v1.174 shipped) -> 4.04.10-elhide (Task 84) -> 4.04.20-lsaarea.
THIS DELIVERY (Task 85, EL ÁREA VIVA DEL LSA, in sonic.inc v6.58-OM + Sonic_LSA.sp v1.1):
three stacked fixes to the LSA chain that "died with enemies in the area" — [1] the
re-engage check "next == -1 || now > deadline" killed the chain even when the scan HAD
found the next target (deadline expiry now switches to the found target with a fresh
budget, anti-stall-skip doctrine); [2] the 56° candidate cone kept applying during the
chain with the FLIGHT HEADING as reference (lateral/rear targets >200u invisible) — the
cone now aims ONLY the activation (hits==0), hits>0 = AREA search (range+LOS filter,
FRONT_BONUS keeps forward flow); [3] the 12s hard-end armed once at activation — now
paid PER HIT (12s without connecting = end; sonicom_lsa_maxhits still caps totals).
Build: manager 0 err / 2 pre-existing baseline warnings; Sonic_LSA 0 err / 1
pre-existing SDK warning. Forensics -z0: '4.04.20-lsaarea' x3 + 'v6.58-OM' x1 in the
manager; '1.1-aislado' x2 in Sonic_LSA. STANDALONE DELIVERIES still current:
`om_cvar_census.sp/.smx` v1.0.0 (Task 81, sm_omcensus) and
`om_reliable_governor.sp/.smx` v1.0.0 (Task 82, EL CERROJO — the definitive wire-level
reliable-channel lock for the WHOLE server, see §10). KEY ENGINE FACT (owner's
finding, Task 77): in stock SourceMod EVERY usermessage
is reliable (Print*/HintText/KeyHintText/SayText2/VGUIMenu hard-code USERMSG_RELIABLE in
core/HalfLife2.cpp) — only TE_*, EmitSound and entity deltas are unreliable. Full task context in
LEARNING.md §5quindecies/§5sexdecies/§5septendecies/§5octodecies. Function index:
`CACHE_function_index.txt` (manager + sonic.inc + census + governor). Anything
not listed here has not been read: read it before editing it.

## 0bis. THE SONIC-OFF SWITCH (new in Task 78 — where it lives and how to read it)

| What | Where | Note |
|---|---|---|
| The switch | manager, `#define SONIC_TEST_DISABLE 1` right before `#include <sonic>` | ONE line; delete + recompile = full revert to v6.57-OM |
| The wrap | sonic.inc ~line 434 `#if !defined SONIC_TEST_DISABLE` ... EOF `#else` stubs `#endif` | body INTACT (shifted +102); never edit the body while testing |
| The stubs | sonic.inc EOF block | 44 fns (guards false, WitchStunSlotOf -1, ConVars null, events noop) + 12 globals + SONIC_OM_VERSION "v6.57-OM-OFF" |
| Verify build | `scripts/sonicoff_verify.py` | IN {3.77.139-sonicoff, v6.57-OM-OFF}; OUT {8 real-body symbols}; exit 1 on violation |
| Readout | `sm_sjsver` in server console | must say 3.77.139-sonicoff + v6.57-OM-OFF; if it says .138, the stale smx is still loaded |

## 0. THE SEND GATE (new in v3.77.138 — where it lives and who consumes it)

| Symbol | Line (manager) | What it does |
|---|---|---|
| `g_bOMSpawned[]` | 3956 | per-client door: false from map load until that client's FIRST USERCMD in the map (the real drain signal — player_spawn fires too early, IsClientInGame is true while loading) |
| `g_bOMMenuPending[]` | 3957 | deferred char/sound menu set by MaybePromptMenus while the door is closed |
| `OM_Send_Clnt(client)` | 3961 | the bridge: false while the client cannot drain (loading window); fakes pass as true; consumed by OM_SendKeyHint (KeyHintText panel) and T_SBarThink (hint/chat bars) |
| `OM_OpenPendingMenus(client)` | 3970 | called by OnPlayerRunCmd when the door opens; delivers the deferred menu |
| door resets | OnMapStart/OnMapEnd (all slots), OnClientPutInServer, OnClientDisconnect | the loading AND level-download windows are no-send zones |

## 1. `Sonic_ability_manager.sp` — the core plugin

**(Task 61 found the owner's revert in commit `b843478`: the OM_NETWATCH section that Task 60 added is
GONE — the live manager is the reverted 3.77.119 plus the 3.77.122 version note. NetWatch only exists
in git history and in LEARNING.md §6 if the owner ever wants it back.)**

| Lines | What it is |
|---|---|
| 3458 | `#define PLUGIN_VERSION "3.77.138"` + the full changelog notes (one giant line: v3.77.129 tree cure + MusicDirector fix first, then v3.77.128 anti-glue, v3.77.127 rail doctrine, v3.77.126 bounce layer, v3.77.125 anti-stuck, v3.77.124 LSA camera, v3.77.123 LSA ability 4, v3.77.122 tank combo, then the v3.77.119/v3.77.118 notes; 3.77.120/121 were the reverted LSA versions) |
| ~2093-3890 | Includes (30): `sourcemod`, `sdktools`, `sdkhooks`, `clientprefs`, `left4dhooks`, `sdktools_trace`, then the suite in dependency order: `OM_Stun`, `colors`, `SBar`, `Speed_sonic`, `Tails`, `sonic`, `Metal`, `Witch_Flight`, `SI_Stagger`, `Knuckles`, `Amy`, `Sally`, `Shadow`, `Cream`, `Eggman`, `Blaze`, `Silver`, `Kolossos`, `Rouge`, `Sage`, `Doll_System`, `cstguard`, `PathSense`, `AvatarHide`. Order matters (comments give the reasons) |
| 4290 | `public void OnPluginStart()` (creates every convar of the suite, registers the commands) |
| 5125 | `Cmd_ShowSuiteVersion` (version reply) |
| 5530 | `OnGameFrame` |
| 5914 / 5971 / 6033 | `OnMapStart` / `OnMapEnd` / `OnRoundStart` |
| 6052 | `OnClientPutInServer` |
| 6182 | `Event_PlayerSpawn` |
| 6341 | the 9 `ClientCommand` calls: `bind z sm_sjs_ability1`, `bind x sm_sjs_ability2`; Amy: `bind c sm_amymodo`, `bind v sm_sjs_ability3`, `bind b sm_sjs_ability4`; other characters: `bind c sm_sjs_ability3`, `unbind v`; Rouge/Kolossos/**Sonic (v3.77.123: the LSA)**: `bind b sm_sjs_ability4`, else `unbind b` |

Connections: each bound key press makes the host client forward one small reliable `NET_StringCmd`
(`sm_sjs_ability*` / `sm_amymodo`) to the server, received by the `RegConsoleCmd` handlers.

## 1bis. `include/sonic.inc` v6.48 — the homing chain + THE TANK COMBO (how it connects)

Key entry points (full per-function lines in `CACHE_function_index.txt`):

| Lines | What it is |
|---|---|
| 7708 | `Sonic_PerformHomingImpact` — the C-key homing impact. Order of tries: `Sonic_HomTankComboTryStart` (v6.48 tank combo) → `Sonic_HomChainTryStart` (v6.44/45 aerial chain) → normal impact. vs TANK the normal impact NO LONGER staggers: it lifts + pushes (`sonicom_homtank_lift/_push`), and its damage never kills (capped to leave 1 HP) |
| 7979 | `Sonic_HomTankGateArm` — the combo GATE: one combo per HOMING cooldown (the activation that opened it arms the gate until its own action CD ends; no activation counting) |
| 7996 | `Sonic_HomChainOpen` — golpe 1 (damage + OM_Stun statue + FX) + the v6.45 coin toss (`GetRandomFloat`, engine RNG — rescued fix) + zigzag/vortex opening. Shared by the aerial path and the tank path |
| 8101 | `Sonic_HomTankComboTryStart` — the LAUNCH: grounded tank + gate open → lift/push (no stagger), attacker back-bounce, chain armed in phase 5 TANKWAIT |
| 8169 | `Sonic_HomChainTryStart` — the aerial trigger of always (special/witch in the air; a tank here must also pass the tank gate) |
| 8257 | `Sonic_HomChainThink` — the chain FSM: 1 zigzag bounce, 2 dash-in, 3 final lock, 4 vortex orbit, **5 TANKWAIT** (waits for the tank in the air ~0.22s, then fires golpe 1 via `Sonic_HomChainOpen`; failsafe exit at 0.85s without spending the gate) |
| 8404+ | `Sonic_HomChainBounce` (fan +40°/-80°/+120°), `Sonic_HomChainStrike` (zigzag slash), `Sonic_HomSpinStrike` (vortex slash), `Sonic_HomChainFinisher` (the 3rd-touch ritual), `Sonic_HomChainThrow`, `Sonic_HomChainEnd` (classic bounce-out + C-C-C window) |
| 7470 | `Sonic_CancelHoming` — every legacy exit (incap/grab/death/ResetSlot) funnels here; it calls `Sonic_HomChainClear` |

Convars of the move: `sonicom_homchain*` (zigzag), `sonicom_homspin*` (vortex),
`sonicom_homtank` + `sonicom_homtank_lift` + `sonicom_homtank_push`
(the tank combo, v6.48). The gate has no convar: it is the homing's own cooldown.

## 1ter. `include/sonic.inc` v6.49–v6.58 — LA HABILIDAD 4: THE LIGHT SPEED ATTACK (how it connects)

Sonic's 4th slot (key B, the Kolossos-block pattern; manager `Command_Ability4` routes
`SONIC_INDEX` → `Sonic_LSA_Ability4` since 3.77.123). Built EXACTLY from the owner's two
guides (`LSA_SRB2_REFERENCE.md` = the chain + `TRACEROCK_L4D_REFERENCE.md` = the flight);
NOT a homing combo (that was the reverted v6.46). Entry points (all in the v6.49 section
after `Sonic_HomChainEnd`, ~line 8749):

| Function | What it is |
|---|---|
| `Sonic_LSA_Ability4(client)` | the B activation: Kolossos-slot guards + own CD paid at cast (`sonicom_lsa_cd` 12s; no target found = no cost); ball trick + MOVETYPE_FLY |
| `Sonic_LSAScanTarget(client, refDir, ignore)` | guide #1 §2 scored search: SI clients (ghosts skipped) + witch + commons, cap 24, cone 90°/200u **at ACTIVATION ONLY (hits==0; v6.58 AreaViva: hits>0 = AREA search — the cone no longer blinds the chain to lateral/rear targets beyond 200u)**, LOS, score = closeness + front 300 + streak 90×combo (SI) + tank 150+40×combo + ring-line 120×neighbors; range grows +100/hit (cap 6) |
| `Sonic_LSAThink(client, now)` | the flight think (called from `Sonic_PreThink`'s LSA block, before the homing block): dt-clamped steering, lead convar, LOS doctrine (base 80/1500), 13 rays, attraction 0.5→1.0, turn clamp π×dt×1.5 (2.5 in wall mode), speed 1500+40×combo, hit at 100u (140u tank). **v6.58 AreaViva re-engage: the old "next == -1 \|\| now > deadline" killed the chain even when the scan HAD found the next target — now deadline expiry = switch to the found target with a fresh budget (anti-stall-skip doctrine); the chain ends ONLY when the scan finds nobody** |
| the 13-ray field + THE HULL PROBE in `Sonic_LSAThink` (v6.53/54/55) | THE WALL-RAIL + ANTI-GLUE + TREE CURE stack: [v6.55] one forward TR_TraceHullFilterEx along the heading BEFORE the loop with the player's REAL hull (-16..16 / 0..72) from the REAL origin (feet — `oPos`, not sPos): sees the thin trunks the ray-lines straddle and feeds wallN/wallD (rail + Silvers' nudge), arms wallNear (doubled horizon) and enters planes[] (the final-velocity projection); the v6.52 bounce traces with HULL now (finite 40u, StartSolid skipped); `Sonic_LSADetour`'s 24 probes are HULLS now (StartSolid = total block d=0; signature dropped sPos). [v6.53] the loop captures the CLOSEST plane + collects near planes (≤64u, up to 3 distinct normals dedup dot>0.95); any hit <150u arms WALL MODE and DOUBLES every ray's horizon. [v6.54] the RAIL cancels the field's INTO-plane component + 15%; after the bounce the FINAL velocity is projected against every collected plane; `Sonic_LSA_Ability4` sets m_MoveCollide=1 (FLY_BOUNCE in L4D2's const.h) during flight (saved/restored in `Sonic_LSAEnd`); nearest plane <20u → the 5u position NUDGE along the normal in the SAME TeleportEntity. `sonicom_lsa_wall` (1; 0 = v6.52 exact). Anti-glue: HULL PROBE → projection → FLY_BOUNCE → nudge → bounce → detour/skip |
| `Sonic_LSAChainHit(...)` | the golpe-1 recipe per victim (OM_Stun statue / witch stun + CheckDead / common pop, `Sonic_HomChainDmgFor` table) + FX + GOLD→YELLOW→SUPERGOLD trail + Frontiers timer reset min(2.5+0.25×combo, 4.5)s + **hard-end refresh per hit (v6.58: 12s = 12s WITHOUT connecting, a hitting streak lives)** + scan-next IGNORING the victim |
| `Sonic_LSAEnd / Sonic_LSACancel` | full cleanup (WALK + collision 5 + ball out + avatar back + exit lift 250); the cancel is funneled from grabs/incap/death/char-change/spawn/putinserver/`Sonic_OM_Cancel`/ResetSlot |
| `Sonic_LSACamStart / Think / End` (v6.50) | THE CHASE CAMERA (guide #1 §10 + the L4D2 leaks of the owner): Start = info_target + `FL_EDICT_ALWAYS` born AT the player's eye (the ease-out), `m_bDrawViewmodel` saved+hidden, FOV 110, `SetClientViewEntity`; Think = per-frame lerp 0.08 trailing 150u behind the flight heading +40 up (THE SLOW camera), looking at ball+vel×0.12, view+FOV re-asserted; End = FIRST in every funnel exit (view back to the player, ent killed, viewmodel restored exact, FOV 0), early-return guard when the cam never existed (`sonicom_lsa_cam 0`) |
| `Sonic_LSADetour` + `Sonic_LSAStuckEpisode` (v6.51/52) | THE ANTI-STUCK LADDER (guide #1 §8/§3/§9): the episode is FACTORED and fed by TWO signals — [A] the progress detector in `Sonic_LSAThink` (0.4s without advancing 30u = the slow flush grind: `g_vSonicLSALastPos`/`g_fSonicLSALastMove`) and [B] the bounce budget (the ping-pong resonance the detector can't see). Episodes 1-2 = detour (24 probes 8 yaw × 3 pitch, longest clear run 500u) + 600 kick re-imprinting the velocity + 0.45s window with attraction ×1.5 toward the run (`g_fSonicLSADetourUntil`/`g_vSonicLSADetourDir`); episode 3 = SKIP anti-stall (target unreachable → chain re-engues the next victim ignoring it, or ends naturally). Episode budget PER VICTIM (reset at the 4 target assignments: activation, think re-engage, ChainHit, skip) |
| the bounce block in `Sonic_LSAThink` (v6.52) | THE BOUNCE LAYER (guide #3, the owner's `l4d_tank_rock_bounce.sp`): PRE-EMPTIVE specular reflection — after the turn clamp, the FINAL heading is traced (MASK_SOLID + homing filter); if a world plane is <40u and the heading enters it (n·v < 0), `v' = v − 2(n·v)n` (TR_GetPlaneNormal, asherkin's RocketBounce math) with KEEP 0.85 on that frame only; cooldown 0.1s (Silvers' TIME_BOUNCE); past 4 bounces per victim every extra bounce = a stuck episode (the resonance cap), respecting the detour window. `sonicom_lsa_bounce` (1; 0 = v6.51 exact). The healthy flight is untouched — bounces only engage within 40u of a plane |

State: `g_bSonicLSA`, `g_iSonicLSATarget` (EntRef), `g_iSonicLSAHits`, `g_iSonicLSACombo`
(cap 10), `g_fSonicLSADeadline` (per-hit timer), `g_fSonicLSAHardEnd` (12s failsafe, **paid per hit since v6.58**),
`g_fSonicLSALastFrame`, `g_fSonicLSANext` + camera (v6.50): `g_iSonicLSACamEnt` (EntRef),
`g_vSonicLSACamPos` (the lerp), `g_bSonicLSACamVM` (saved viewmodel) + anti-stuck (v6.51):
`g_vSonicLSALastPos`/`g_fSonicLSALastMove` (the detector), `g_iSonicLSAStuck` (episodes),
`g_fSonicLSADetourUntil`/`g_vSonicLSADetourDir` (the detour window) + bounce (v6.52):
`g_iSonicLSABounces`/`g_fSonicLSABounceCd` (budget + cooldown) + anti-glue (v6.54):
`g_iSonicLSAOldCollide`/`g_bSonicLSACollideSaved` (the flight's saved m_MoveCollide). Convars: `sonicom_lsa`
(1) / `_cd` (12) / `_speed` (1500) / `_dmg` (0 = inherits the ball) / `_range` (1000) /
`_maxhits` (12; 0 = the pure SRB2) / `_lead` (0.20) / `_cam` (1 = chase camera; 0 = first
person) / `_bounce` (1 = the v6.52 bounce layer; 0 = the v6.51 exact flight) / `_wall` (1 = the
v6.53 rail doctrine; 0 = the v6.52 exact flight — each layer A/B-testable live). Guides:
LSA_SRB2_REFERENCE.md (#1, the chain), TRACEROCK_L4D_REFERENCE.md (#2, the flight),
TANKROCK_BOUNCE_L4D_REFERENCE.md (#3, the bounce). Mutual exclusion with the homing flight only (shared
body); `HabilidadSonicSuperJump` guards against the LSA and vice versa. The 13-ray table
`g_fSonicLSARays` + all constants live after the homtank globals (~1088).

## 2. `include/Tails.inc` — Tails PauseFix (pause pulse)

Globals `g_fTailsPFLastStart`, `g_bTailsPFRearm`, `g_iTailsPFRearmUid`, `g_iTailsPFRearmGen`, `g_iTailsPFGen`.

| Function | What it does |
|---|---|
| `Tails_PauseFix_Trigger(client)` | Arms a pulse with reason "montaje de avatar" (on every avatar mount) |
| `Tails_PF_RequestPulse(client, reason)` | Same for explicit requests (`sm_scpausa`) |
| `Tails_PF_Arm(client, reason)` | Gate: returns if `sv_pausable != 1`; queues if a pulse is running; rate limiter (`tails_pausefix_spacing`, default 2.0 s, min 0.5 s); re-arm timer; state `TAILS_PF_WAIT` |
| `Tails_PF_IssuePause(client)` | `FakeClientCommand(client, "pause")` -> real 0.1 s server pause, state `TAILS_PF_CONFIRM` |
| `Tails_PF_IssueUnpause` | `pause`, `unpause`, `pause` (attempt 0/1/other) -> state `TAILS_PF_RELEASE` |
| `Tails_PF_Finish`, `Tails_PauseFix_Reset`, `Tails_PF_CachePausable` | Close / reset / cache the `sv_pausable` convar |

With `sv_pausable 0` the pulses never start (A/B test for the owner). Function lines: see the index file.

## 3. `include/PathSense.inc` v1.3 and `include/l4d_path_to_goal.inc` (plugin `l4d_path_to_goal.sp`)

Both have a per-client spawn gate (`g_bPSSpawnedMap[]`, `g_bPTGSpawnedMap[]`) and draw with temp
entities (`TE_Send`), which are UNRELIABLE and cannot fill the reliable stream. Task 60 fixed the repo
version of the path plugin, which did not compile: `ConVar g_hCvarBatch` (line 113) and
`bool g_bPTGSpawnedMap[MAXPLAYERS+1]` (114) are declared again and `DrawBeam` reads the batch convar
again (`float batch = g_hCvarBatch.FloatValue;`, line 957: `batch > 0` adds it to the delay, otherwise
0.05 for the 'd' mode). The plugin compiles on its own again (code 106,500 bytes, compressed file about 44.8 KB).

## 4. Character includes — sprite caches added in Task 60 (no visual change)

| File | Version | Cache | Runtime call sites replaced |
|---|---|---|---|
| `Sally.inc` | v6.1.1 (line 100) | `g_iSallyBeamSprite` / `g_iSallyGlowSprite` (233-234), stocks `Sally_BeamSprite()` (236), `Sally_GlowSprite()` (242), filled in `Sally_OnMapStart` (359) | 6 (5 x beam ring in the abilities, 1 x glow in `T_SallyThink`) |
| `Shadow.inc` | v6.0.1-OM (78) | `g_iShadowBeamSprite` / `g_iShadowGlowSprite` (159-160), stocks `Shadow_BeamSprite()` (162), `Shadow_GlowSprite()` (168), filled in `Shadow_OnMapStart` (200) | 13 (snap / strike / chaos control / chaos blast / blast rings x2, and `Shadow_PreThink`) |
| `Sage.inc` | v2.1.1 (99) | reuses `Sally_BeamSprite()` in `Sage_CastTeamShield` (370) | 1 |
| `Knuckles.inc` | unchanged | stock `Knux_BeamSprite()` (509) on the existing `g_iKnuxBeamSprite`, used by `Knux_PerformGroundSlam` (1538) | 1 |

Rule: the stocks resolve the SAME path on first use if the map start hook has not run (late load), so
the index equals what `PrecacheModel()` returned before. Left as they were (one-shot or dynamic):
`Doll_Timer_NerviosRevive`, `Doll_DrawPuppetThread`, `Amy_VisionSpawnClone`, `Kolossos_SndResolve`.

## 5. Other plugins that touch the client console (from the 84 binaries)

`MusicDirector` (`music_dynamic_stop_playing` / `music_dynamic_play`), `l4d_climb`
(`gameinstructor_enable 0/1`), `l4d_ledge_release` (5 sites), `sm_dev_cmds` (3), `entity_guard` (1),
`sounds` (1), `l4d_grenades` (menu), `timeout_fix` (`SendConVarValue`). The exact strings stuffed by
`l4d_ledge_release`, `sm_dev_cmds`, `entity_guard` and `sounds`: not scanned yet.

## 6. Where the tools and caches live

**(The sandbox is recycled between sessions: every script listed by Task 60 (`smx_analyzer.py`,
`linemap_task60.py`, `netcall_count.py`, `precache_audit.py`, `hotscan.py`, `stripcheck.py`,
`patch_task60_*.py`, `build_task60.py`, and the `work/build/task60/` outputs) is GONE — only their
descriptions survive in LEARNING.md §7. Task 61 rewrote what it needed.)**

* `scripts/linemap_task61.py` (lives at `/home/z/my-project/scripts/`, OUTSIDE the repo) — regenerates
  the `sonic.inc` and `Sonic_ability_manager.sp` sections of `CACHE_function_index.txt` from the real
  sources (regex-validated against the surviving Task 60 entries). Idempotent reruns.
* The SM 1.12 compiler for the compile check: download the newest
  `sourcemod-1.12.0-gitXXXX-linux.tar.gz` from `https://sm.alliedmods.net/smdrop/1.12/`, extract, use
  `addons/sourcemod/scripting/spcomp64 -i. -iinclude <file>.sp -o <out>` from the repo root.
* The deep SMX dictionary (`DECOMPILE_DICT/Sonic_ability_manager.dict.txt`, `_smx_inventory.json`)
  still describes the REVERTED 3.77.125 build — regenerate before trusting native indexes against a
  new smx (the generator script is gone; see DECOMPILE_DICT.txt for the honest status note).

## 7. Reference material for future features

* **`LSA_SRB2_REFERENCE.md`** (repo root, Task 62) — the COMPLETE breakdown of the SRB2 "Modern
  Amy" Smart LSA v2.0 (the owner's guide, "Nueva carpeta (7).rar", uploaded 2026-12-12): activation
  flow, the ROSY_SEARCH→ROSY_TRACK state machine, the scored target search, the acrobatic enemy
  flight FSM, the vortex vs bosses, the hover system, every exit's flag cleanup, all constants in
  one table, and the SRB2→SourcePawn translation map vs our suite. READ IT FIRST before any LSA
  work. Extraction of the raw Lua kept at `/home/z/my-project/work/lsa_srb2/` (12 files; may need
  re-extracting from `upload/` in a recycled sandbox).
* **`TRACEROCK_L4D_REFERENCE.md`** (repo root, Task 63) — guide #2: the complete breakdown of
  `l4d_tracerock.sp` (Pan Xiaohai's "tank' trace rock", 724 lines, at `upload/l4d_tracerock.sp`)
  — the L4D2 source of the tracking flight the reverted v6.47 ported: the 13-ray obstacle field,
  the commit doctrine (base 80 with LOS / 1500 blind), the force math (repulsion 0.2 / attraction
  0.5→1.0), the π×1.5 rad/s turn clamp, the think-hook + FrameDuration + TeleportEntity physics,
  the author's bugs NOT to re-import (the diagonal `/d` repulsion, the 1-frame lead), and the
  composition map: guide #1 (SRB2 chain) picks WHO, this one flies THERE. §5 = the v6.46/47-vs-
  guides piece-by-piece table for the LSA re-implementation.

## 8. `om_cvar_census.sp` v1.0.0 — THE LIVE REGISTRATION CENSUS (Task 81, standalone)

Independent diagnostic plugin (does NOT touch the trio manager). One admin command, zero
per-frame work (no thinks, no hooks — it only listens for the command).

| Piece | What it does |
|---|---|
| `sm_omcensus` (ADMFLAG_CONFIG) | Walks FindFirstConCommand/FindNextConCommand over the WHOLE engine list: totals (cvars vs commands), flag breakdown (NOTIFY/REPLICATED/USERINFO/PROTECTED/ARCHIVE/CHEAT/HIDDEN/DEVONLY/no-flags), SUITE families (sonicom_/amy/metalom_/tails_/sbar_/suite_/sj_/om_/sc_/sm_om/sm_sjs/sm_sc), loaded plugin count, cfg/sourcemod load (files + command lines exec'd per map change) |
| `CountCfgFiles` | OpenDirectory/ReadLine over cfg/sourcemod/*.cfg — the "read a shitload of commands and write" the owner asked to measure |
| dump | Full list with [SUITE] markers to `addons/sourcemod/data/om_cvar_census.txt` |
| `om_census_version` | Version convar (FCVAR_NOTIFY) |

Built spcomp64 1.12.0.7265: 0 err / 1 SDK warning; audit scripts/census_audit.py (image zlib@456,
16,408 B): 6/6 IN, 5/5 OUT; smx 5,747 B sha256 713fb103...b8f23. The verdict text it prints:
registration never touches the network; only real reliable messages fill the 192 KB stream.

## 9. Task 81 measured footprints (static, scripts/count_registrations.py)

| Scope | cvars | commands |
|---|---|---|
| TRIO v4.02.00 runtime (manager 19 + sonic 74 + Amy 59 + Tails 30 + Speed 7 + SBar 8 + OM_Stun 8 + Metal 2) | 207 | 60 (mgr 19, Speed 17, Amy 13, sonic 5, Tails 3, Metal 3) |
| FULL 23-include suite, INCs only (Blaze 74, sonic 74, Amy 59, Rouge 52, Kolossos 39, Silver 35, Knuckles 31, Tails 30, Eggman 28, Sally 27, Cream 13 + supports) | 516 | 71 |
| Whole tree .sp+.inc (incl. non-deployed tests) | 1,449 | 680 (+77 AutoExecConfig) |

## 10. Task 82 — EL CERROJO: om_reliable_governor.sp/.smx v1.0.0 (the definitive overflow lock)

WHY (the owner's order): "solve it definitively, period — tired of watching that thing overload
for nothing." Post-mortem of the whole war: every previous cure patched a KNOWN producer (camera
v6.57, MD diet, LA PUERTA in the manager) while unknown producers (other of the 84 plugins,
future code) stayed ungoverned. The governor moves the fix to THE WIRE: it does not care who
sends, it caps what may ENTER each client's reliable channel.

| Piece | What it does |
|---|---|
| `OM_GovHook` (line 233) | HookUserMessage INTERCEPT (Plugin_Handled = block) on 11 real usermessages: TextMsg, SayText, SayText2, HintText, KeyHintText, VGUIMenu, HudMsg, Shake, Fade, GameTitle, VoiceSubtitle. NOTE: the trio's meter list had a fake name "PrintCenterText" (GetUserMessageId -> INVALID, silently never hooked since Task 79) — the governor hooks the REAL "TextMsg" that PrintCenterText emits. |
| Drain gate | Per-client `g_fGovLastCmd` stamped in OnPlayerRunCmd (humans only). No usercmd within `om_gov_freeze` (default 2.0 s) = loading OR frozen = EVERY hooked reliable message to that client is BLOCKED. This is the .133 first-usercmd doctrine extended to mid-map freezes (the last uncovered stall). Bots/SourceTV: IsFakeClient -> always pass (their channel is consumed internally, zero network). |
| Budgets | 1 s rolling window per client: `om_gov_visual` 3072 B/s (HUD/hints/TextMsg) and `om_gov_chat` 4096 B/s (SayText/SayText2). Healthy suite steady state ~1.5-2.5 KB/s (SBar 5 Hz HintText + HUD 2/s KeyHintText + events) — normal play NEVER hits the caps; only pathological producers get cut. 192 KB / 3072 B/s = 64 s of full-stall headroom. |
| Burst cap | `om_gov_burst` 2048 B per 100 ms on the small-visual class (HintText/KeyHintText/HudMsg/Shake/Fade) — kills per-frame senders instantly; TextMsg is burst-exempt (console reports can be legitimately big). |
| Dedup | Same msg_id + same size to same client within `om_gov_dedup` (150 ms) = dropped (per-frame re-asserts; below the 200 ms SBar interval and the 500 ms HUD interval, so normal traffic never false-positives). |
| Broadcasts | playersNum > 1 = PASS ALWAYS (never punish the many for one loading client). playersNum == 1 = full rules (on a solo listen server every message, including PrintToChatAll, is targeted -> governed). |
| VGUIMenu | Gate-only (no budget/burst/dedup): interactive menus are event-driven; the loading gate already protects the loading window; menu spam isn't the overflow class. |
| sv_pure hygiene | OnMapStart: if `om_gov_pure0` (default 1) and sv_pure != 0 -> force 0 + one log line. The pure CRC upload travels on the client's reliable stream at map change (engine-level producer no usermessage gate can touch). |
| Passive log | GovBlock rate-limits to 1 line / 10 s per client ("frenados N mensajes"). NO timers at all (quiet-plugin doctrine): the log is lazy, written at block time. |
| sm_govver | Install-verify report only (version, hooks active, budgets, per-client drain state + counters). ZERO commands needed to operate. |
| Defaults | om_gov 1 (master), om_gov_visual 3072, om_gov_chat 4096, om_gov_burst 2048, om_gov_dedup 150, om_gov_freeze 2.0, om_gov_pure0 1, om_gov_log 1 — all ARCHIVE, sane out-of-the-box, AutoExecConfig("om_reliable_governor"). |

NOT governed (honest list): unreliable messages (reliable=false passes), SVC classes outside
usermessages (SetView / stufftext / net_File — the suite itself is cured of those: camera v6.57,
MD v1.5.3, binds by event). What this closes for good: the ENTIRE usermessage class from ANY
plugin, current or future, server-wide.

Built spcomp64 1.12.0.7265: 0 err / 1 SDK warning; audit scripts/gov_audit.py (image zlib@482,
32,667 B): 28/28 IN, 9/9 OUT (zero suite symbols — fully standalone, the trio binary untouched);
smx 8,544 B sha256 c2b06bc394d65bf261049c4f860532ab509c5a832a55de0ddc57c67e27264520.
Function index: appended to CACHE_function_index.txt. Dictionary entry: DECOMPILE_DICT.txt
(Task 82 section).

## 11. Task 83 — Manager v4.03.00-todos: THE FULL 14-CHARACTER MAP (what the suite looks like now)

WHERE THINGS LIVE (quick locator for future chats — the manager .sp is the single
compilation unit; #include pastes each module at its position):

| Position in Sonic_ability_manager.sp | Content |
|---|---|
| Lines 1-38 | myinfo + defines: MAX_CHARS 14, *_INDEX 0..13, SAGESET_* (moved here in 4.03 — MUST precede the includes: Sage/Rouge/Cream use them) |
| ~45-110 | Shared manager state: g_CharNames/g_sCstCharKeys (14), g_iPlayerCharIdx, g_iCharTakenBy, cookies, forward Sonic_OnCharacterChanged, SC-pausa state, OM HUD/flow state |
| ~260-289 | THE INCLUDE BLOCK (order is law): OM_Stun, colors, SBar, Speed_sonic, Tails, sonic, Metal, Witch_Flight, SI_Stagger, Knuckles, Amy, Sally, Shadow, [OM_KitCopyVector + #define CopyVector], Cream, Eggman, Blaze, Silver, Kolossos, Rouge, Sage, Doll_System, cstguard, PathSense, AvatarHide |
| ~290-325 | Manager-core stocks kept from 4.0: IsClientSageAllowed, Sonic_PushCommons (REAL since 4.03), OM_CharEnabled, OM_CharSelectable |
| OnPluginStart | Module init order: Speed, Sonic(+OnMapStart late-load), Tails, Knuckles, Amy, Sally, Doll(+sm_dollcontrol/sm_resize/sm_dolldebug), Shadow, Rouge, Cream, SBar, Blaze, Silver, Kolossos, Sage, Metal, OM_Stun, Eggman, DollSys, PathSense_Init, AvatarHide_Init -> AutoExecConfig(Sonic_Suite) + SuiteCfg_CollectAndHook -> CSTGuard_Init -> late-load loop |
| OnPlayerRunCmd | charIdx dispatch: Amy / Sally+Doll / Shadow / Metal / Eggman / Kolossos, then Sage gift-shields (g_bSageGiftWater/Fire -> Sally logic for anyone), OM_AirSteer, Amy victim, DollSys_PreThink+OnPlayerRunCmd |
| Ability keys | sm_sjs_ability1-4 switch: full 14-character dispatch (Sonic spindash/peelout, Tails laser/fly/cannon, Knux punch/counter/sky, Amy charge/tarot/hammer/power4, Sally shield/bubble, Shadow ability/dash, Rouge sweep/counter/kick/bomb/wave, Cream heal/revive/3, Metal charge/heal/overdrive, Eggman mines/laser/3/4, Sage set-swap + borrowed sets, Blaze Z/X, Silver Z/X/3, Kolossos 1/2/3/4) |
| FireCharSignal | CSTGuard_Signal/Clear -> PathSense_OnCharSignal -> AvatarHide_OnCharSignal -> global forward Sonic_OnCharacterChanged |
| Rouge.inc:740 | THE central OnEntityCreated (manager defines none): dispatches Tails/Sonic/Amy/Metal/Knuckles/Shadow/Cream/Eggman/Blaze/Silver_OnEntityCreated + own anti-ragdoll window |

KEY FACTS: (a) om_char_* (14 convars) all default "1" since 4.03 — the menu !sc shows all
selectable; Amy/Sage remain admin-gated (sj_amy/sj_sage, ADMFLAG_GENERIC — host sees all).
(b) Menu persistence: cookie sj_char_choice + data/sonic_jump_survivors_owners.cfg.
(c) sonic/Rouge handle their own player_death POST hooks (anti-corpse); the manager calls
the rest (Cream/Sage/Sally/Eggman) from its PRE. (d) Knuckles/Shadow/Rouge self-hook
player_spawn AND the manager re-dispatches — idempotent, tested, do not "fix". (e) The
suite REQUIRES left4dhooks at runtime (L4D_* natives/forwards); the repo tree carries
left4dhooks.sp v1.174 + l4dd/ sources, and the official gamedata is
gamedata/left4dhooks.l4d2.txt (SilvDev/Left4DHooks). (f) Build: spcomp64 1.12.0.7265,
0 err / 2 pre-existing warnings (SDK CreateDialog + SuiteCfg_DeleteLegacyFiles);
forensics -z0 = 36/36 markers, wiring = 79/79, smx sha256 85dfef1d...91fd2567.

=== BUILD v4.04.10-elhide (2026-12-13, Task 84) — the avatar weapon-hide verified+visible ===
Delta vs 4.03.00-todos (3 edits, ZERO hide logic touched): (a) Cmd_ShowSuiteVersion
rebuilt with the FULL 3.77.129 probe set (Manager + AvatarHide + PathSense + CST-Guard
embedded build/sweep/watchdog/ready + Music Director live version cvar) — a module the
owner cannot see in sm_sjsver is "missing" for him; (b) "avatarhide_" added to
g_sSuitePrefixes so avatarhide_enable/viewmodel auto-save into Sonic_Suite.cfg (never
saved in any previous version); (c) AvatarHide.inc AVATARHIDE_VERSION v1.3 -> v1.4-OM
(+header note; probe/anti-old-smx tag). The module itself was ALREADY fully wired and
compiled inside 4.03.00 (audited: include line 300 after the characters, Init line 587
before AutoExecConfig, OnCharSignal in FireCharSignal line 2473; spawn dispatch equal
to 3.77.129; -z0 forensics on the delivered smx found avatarhide_*/AvatarHide_RefAlive).
AvatarHide v1.4 techniques: m_iAddonBits=0 per PostThinkPost (back/belt items are
client-drawn from the player netprop, not entities) + m_iWorldModelIndex=0 per weapon
(Anti_Pose ghost-gun; original saved per ent-ref, restored on drop so ground guns stay
pickable) + WeaponEquipPost/WeaponSwitchPost same-frame hide (pickup flicker fix) +
RequestFrame re-hide + 0.2s heartbeat reading REAL avatar prop refs + 1.5s grace on
char signal; viewmodel only with avatarhide_viewmodel 1 (m_bDrawViewmodel 0). Build:
spcomp64 1.12.0.7265, 0 err / 2 pre-existing warnings; smx 729,657 B; forensics -z0
12/12 markers + sonic.inc v6.57 (Sonic_OM_SetView/lsacamstat) confirmed inside.

=== BUILD v4.05.00-cornisa + MusicDirector v1.6.0 (2026-12-14, Task 86) — the ledge protection + Metal's one life + the everyone-song over the tank ===
DELTA vs v4.04.20-lsaarea (4 edits in the manager + 3 in Metal.inc + 6 in MusicDirector, zero FSM/damage/movement changes):

| What | Where (line) | How it connects |
|---|---|---|
| `L4D_OnLedgeGrabbed(client)` | Sonic_ability_manager.sp ~1901 (after L4D_TankClaw_OnPlayerHit_Pre) | left4dhooks pre-forward (CTerrorPlayer::OnLedgeGrabbed). Returns Plugin_Handled for any client with a suite character (g_iPlayerCharIdx != INVALID_CHAR_INDEX) -> the grab never happens. Clients without a character keep vanilla. |
| `om_ledge_block` (ConVar) | created in OnPluginStart ~576; prefix "om_ledge_" in g_sSuitePrefixes ~688 | 1 = blocked (default), 0 = vanilla. Auto-saved into Sonic_Suite.cfg like every suite cvar. |
| sm_sjsver probe | Cmd_ShowSuiteVersion ~1104 | New line "[Sonic Suite] Cornisa: PROTEGIDA (om_ledge_block 1 ...)" — the anti-old-smx ritual for this feature. |
| Metal "UNA SOLA VIDA" | Metal_PreThink ~1256-1275 (after the lethal-hit block) | General m_isIncapacitated check: alive + incap => g_bMetalIncapDying guard + ForcePlayerSuicide -> player_death -> Metal_Detonate. Guard reset in Metal_ResetState ~1137. |
| MD_PRIO_MENU 45 | MusicDirector.sp:325 | Above TANK 40, below ESCAPE 50 / LMS 55 / VICTORY 60. The tank stage is rejected while the everyone-song plays. |
| Timer_StageEnd hand-off | MusicDirector.sp:860 | If the stage that just ended was MDST_MENUMUSIC and GetActiveTankCount(0) > 0 -> TriggerTankStage("relevo: musica para todos terminada"). Natural end only. |
| sm_playtank / sm_nexttank | MusicDirector.sp ~2016 / ~2039 | Check MD_EnterStage's return and tell the admin when a higher stage is playing. |

KEY FACTS: (a) The everyone-song now wins over the tank in BOTH directions: a tank cannot cut it,
and putting an everyone-song while a tank plays replaces the tank (45 > 40). (b) ESCAPE/LMS/VICTORY
still outrank the everyone-song, so the finale music is never touched by a tank. (c) The v1.4
pause/resume still exists but only for escape/LMS now (the tank no longer triggers it). (d) Metal's
one-life check is at the STATE level (m_isIncapacitated), not the damage-hook level — the old
lethal-hit flag is kept only as a fast path. (e) The defibrillator is deliberately vanilla: the
owner's passive is about the incap state and the death explosion, not defib. (f) Build: spcomp64
1.12.0.7265, manager 0 err / 2 pre-existing baseline warnings, MusicDirector 0 err / 1 baseline
warning. -z0 markers: manager '4.05.00-cornisa' x3 / 'om_ledge_block' x2 /
'L4D_OnLedgeGrabbed' x1; MusicDirector '1.6.0-unificado' x3 / 'relevo: musica para todos
terminada' x1. The MusicDirector is a SEPARATE plugin (l4d_MusicDirector.smx), not embedded.

## 12. Task 87 + 87b — v4.06.00-ghostlsa + sonic v6.60-OM (THE 12-POINT BATCH)

Owner message: 12 numbered points in one batch (CST commands simplified to 4,
ghost survivor fixed, Amy hammer sound = Knuckles charged punch, Metal charge
+20%/4.5s/1-rider, spindash sound + 400-speed floor + knockback + eva fixes,
witch real-body teleport, charger brain-freeze autopsy with the engine leak,
Tails 18s flight + 1 rider, Amy hammer LSA 3rd mode). Task 87b corrected point
5 which had been read BACKWARDS (owner: "el audio NO se corta, SIGUE DE
LARGO"): StopSound restored + root cause cured (SNDCHAN_AUTO stop is a no-op;
all spin loop/charge emissions and stops moved to fixed SNDCHAN_STATIC).

### New moving parts added by Task 87 (what connects to what)

- `Sonic_ability_manager.sp` v4.06.00-ghostlsa:
  - `OM_GhostSweep_Register` (sp:2075) + `OM_GhostSweep_RoundStart` (sp:2084) +
    `T_OMGhostSweep` (sp:2095): ghost-survivor sweeper. round_start +3s scans
    team-2 bots with render alpha <= 2 (leftover invisible decoys from the old
    pet-script era) and restores them (RENDER_NORMAL, color, glow off, lagged
    1.0, WALK, unfrozen). Convar `om_ghost_sweep` (default 1). THIS IS THE FIX
    FOR THE INVISIBLE "(Survivor)" — it self-heals the map on every round start
    instead of chasing the pet script.
- `include/cstguard.inc` v3.2.0 — 4 commands total:
  - `sm_cst` = THE dispatcher (`CSTG_TryDispatch` inc:1557): `sm_cst`,
    `sm_cst maps`, `sm_cst apply`, `sm_cst apply <name>`, `sm_cst check`,
    `sm_cst help` all resolve through it. Old commands (sm_cstapply,
    sm_cstcheck) kept as hidden aliases.
  - `sm_cstmenu` (`CSTG_Cmd_Menu` inc:1636 + `CSTG_MenuHandler` inc:1679):
    interactive menu; non-admins can view their skin.
  - Remember mode is AUTOMATIC (signal + watchdog) — no command needed.
  - Guard mode (re-apply CST on every character switch) is the default and is
    managed from the same dispatcher/help.
- `include/sonic.inc` v6.60-OM:
  - `Sonic_SpinSpeed` (inc:4775): speed floor — spindash speed is now
    max(convar, 400); crouching/walking no longer slow the ball, no ladder
    movement during ball or peel.
  - Task 87b: ALL spindash loop/charge sounds emitted and stopped on
    SNDCHAN_STATIC (fixed channel) — the StopSound at EndRoll/PeelRunEnd now
    actually cuts the loop; OM_Cancel stops BOTH channels.
- `include/Amy.inc` v112-OM:
  - `Amy_PlayHammerImpact` (inc:1471): one-shot helper (exclusive STATIC
    channel + StopSound first) playing `om/knuckles/punchstun.wav` — the
    Knuckles charged-punch sound, played ONCE per impact (juice, thrown-hammer
    4 impacts, stun counter). No more ear-splitting repeat.
  - `Amy_OM_HammerLSAChain` (inc:11326): hammer LSA mode — thrown hammer
    chains from enemy to enemy (max 12 hits) reusing `Sonic_LSAScanTarget`
    for targeting intelligence, returns to Amy's hand when no target remains.
- `include/Metal.inc` v6.2:
  - `Metal_PassengerBusy` (inc:884) / `Metal_HasPassenger` (inc:897) /
    `Metal_RideScan` (inc:911) / `Metal_RideDrag` (inc:944) /
    `Metal_RideDrop` (inc:992): charge now carries exactly 1 player (unique
    seat, convar `metalom_charge_ride`); +20% damage on catch/drag/slam/wall;
    drop stun 7 -> 4.5s; heal only interrupted by specials/witch.
- `include/Tails.inc` v5.27 — same ride recipe for flight:
  - `Tails_PassengerBusy` (inc:3313) / `Tails_HasPassenger` (inc:3325) /
    `Tails_RideScan` (inc:3338) / `Tails_RideDrag` (inc:3368) /
    `Tails_RideDrop` (inc:3402): flight duration 18s (convar
    `tails_fly_duration`), carries 1 player hung from the feet, SPACE to let
    go, all end paths drop the passenger.
- `include/OM_Stun.inc` v2.5:
  - Charger brain-freeze fix: stagger during charge leaves FL_FROZEN stuck
    on (from the engine leak: BeginCharge sets FL_FROZEN, EndCharge clears
    it; our stagger kills the action so the flag stays). Unfreeze now clears
    it for class 6 (charger) with m_isCharging == 0. Tank covered too.
- Witch (sonic.inc watcher): the REAL witch is teleported every watcher tick
  to stick to her fake ragdoll — the original body now goes where the fake
  ragdoll goes, no longer waits for the stun to end.

### Task 87b — the sound-channel lesson (MUST-READ before touching sounds)

SNDCHAN_AUTO means "engine picks a channel at emit time". StopSound with
SNDCHAN_AUTO never finds the sound (it stops channel -1, a no-op). A loop on
AUTO therefore plays its full WAV tail and every FSM re-emit keeps piling up.
FIX RECIPE (already used by Metal v5.9, now applied everywhere):
emit loops/charges on SNDCHAN_STATIC and stop them on SNDCHAN_STATIC; stop
BOTH channels on emergency cancel for migration safety from old smx builds.
Golden rule 6 (test until sure): verify in-game that the ball sound cuts at
the exact frame the ball dies — if anything keeps playing, audit which emit
still uses AUTO.

## 13. Task 88 — cstguard v3.2.1 + manager 4.06.01-cstauto (EL INTERRUPTOR MAESTRO)

Owner request: disable the automatic per-character .cfg application (amy.cfg,
sonic.cfg, ...) on character selection. Forensic answer: the option existed
HALF-DONE — cstguard_auto 0 gated spawn-check / watchdog / who-evaluation /
resync, but the DIRECT call on selection (CSTG_HandleSignal -> RunPlayerCommand
-> ApplyStart) only obeyed cstguard_signal. The convar promised "aplicar el cfg
del personaje... 1=on" but left the main path alive.

### What the switch does now (single gate added in CSTG_HandleSignal)

- `cstguard_auto 1` (default): everything as before — selecting a character
  applies its .cfg instantly, watchdog re-verifies, spawn/defib/rescue/AFK
  re-check, resync re-announces.
- `cstguard_auto 0`: NO automatic apply on ANY path. Identity (client index +
  steamid) is STILL registered — re-enabling to 1 self-heals the whole map on
  the next watchdog cycle (dirty flag stays pending). Watchdog early-returns
  (zero VScript at rest). who-queries for sm_cstcheck stay read-only.
- MANUAL ALWAYS WORKS: sm_cstmenu, sm_cstapply, sm_cst signal never pass a
  gate. auto=0 is "manual mode", not "CST off".
- Persistence: cstguard_auto lives in cfg/sourcemod/cst_skinchange.cfg (the
  include's AutoExecConfig), NOT in Sonic_Suite.cfg.

### Where things live now

- The gate: include/cstguard.inc CSTG_HandleSignal — after the identity
  registry writes, before CSTG_ModelMatchesCfg/CSTG_RunPlayerCommand.
- Visibility (doctrine Task 84): sm_sjsver prints "AUTO ON/OFF
  (cstguard_auto %d)" live via FindConVar; sm_cst help explains the 0/1;
  sm_cstcheck headline shows CSTGUARD_AUTO=0 (modo manual).
- Drive-by fix (Task 87 residue): Amy B-key help texts (selection chat +
  ability-4 center text) updated to the 3-mode cycle COMUN -> BUMERAN ->
  LSA DE MARTILLO (they still said the old 2-mode toggle).

### The stale-include trap (MUST-READ before every compile)

work/sm112/addons/sourcemod/scripting/include/ is a COPY, not a symlink. The
first Task 88 build compiled the OLD cstguard.inc (0 errors, stale strings).
`cp include/*.inc <compiler>/include/` is a REQUIRED pre-compile step; after
building verify marker counts in the decompressed IMAGE with
scripts/task88_verify_smx.py (Task 75 zlib recipe) — raw grep on the .smx
always counts 0 because the file is compressed.

## 14. Task 89 — Amy v113-OM + manager 4.06.02-hammerfix (death-queue exception)

Owner's server log (2026-12-16 08:39): "[SM] Exception reported: Property
'm_iHealth' not found (entity 463/infected) — [2] Amy.inc::
Amy_OM_HammerHitTarget [3] T_AmyOMHammerScan".

### Root cause — the classic death-queue race

The hammer scan iterates "infected" via FindEntityByClassname and reads
m_iHealth with a NAKED GetEntProp. A common hit on the previous frame
re-enters the next scan tick in its death queue (DeathAnim): the server no
longer exposes m_iHealth on it, GetEntProp throws, and the exception kills
the whole T_AmyOMHammerScan callback (the thrown hammer freezes until the
next throw). Same naked reads existed in the counter-aura scan and the
witch/common branches of the impact core.

### The fix (recipe the rest of the suite already used, productized)

- `Amy_OM_EntityAliveHP(ent)` — safe HP: IsValidEntity + HasEntProp
  (Prop_Send first, Prop_Data fallback); returns 0 (= dead) when the property
  is gone. Never throws.
- `Amy_OM_EntityKillable(ent)` — m_takedamage >= 2 checked BEFORE reading HP:
  a death-queued entity takes no damage, so the race is killed for free.
- Six call sites rewired: witch+common loops of T_AmyOMHammerScan, witch+
  common loops of the counter-aura scan, witch branch and common-impact
  branch of Amy_OM_HammerHitTarget (the line in the owner's log).
- Untouched on purpose: the wall read (Sonic_IsBreakableWall classnames —
  CBaseBreakable always exposes m_iHealth, 2 months crash-free) and
  Amy_GetVictimCurrentHP (guarded since v3.0).
- ZERO gameplay changes: same damage, same stuns, same flights.

### Visibility (doctrine Task 84)

Amy had NO probe in sm_sjsver. A crash fix must be verifiable in-game, so
4.06.02 adds "[Sonic Suite] Amy %s (martillo OM: ... v113: el common en cola
de muerte ya NO tira la excepcion m_iHealth del log ...)" under the manager
line. Side lesson: AMY_INC_VERSION previously lived only in comments/defines
— it compiled to nothing, so the 'v113-OM' marker was invisible until this
probe made it a real string.

### Build

spcomp64 1.12.0.7267: 0 errors / 2 pre-existing warnings. smx 739,450 B,
image 4,223,799 B. Markers 7/7 OK (EntityAliveHP x2, EntityKillable x2,
v113-OM x1, 4.06.02-hammerfix x3, probe x1), stale 0. State after task:
manager 4.06.02-hammerfix + Amy v113-OM + cstguard 3.2.1 + sonic 6.60-OM.

## 15. Task 90 — Amy v114-OM + sonic v6.61-OM + manager 4.06.03-lsafix

Owner: "Sigue siendo normal aunque eligo la lsa siempre cuando la lanzo dice.
(lanzamiento normal)".

### Three stacked root causes

- [A] The v108 launch banner only knew boom/common; mode 2 fell into the
  else printing "(COMÚN — tiro recto)" — the owner's "(lanzamiento normal)"
  — and stomped the same-frame "[LSA] MARTILLO ENCADENADO!".
- [B] The infected branch of Amy_OM_HammerHitTarget pierced commons WITHOUT
  calling Amy_OM_HammerLSAChain: against hordes, mode 3 == the common throw.
- [C] Amy_OM_HammerLSAChain reused Sonic_LSAScanTarget: measures from AMY'S
  EYES with sonicom_lsa_range (1000u) while the hammer flies at 3000u/s;
  the cone-gate read g_iSonicLSAHits (Sonic's counters, always 0 here);
  commons were not even candidates.

### The fix

- Amy_OM_HammerLSANextTarget (NEW): hammer-centered chain scan — center =
  the hammer's real position, range = new amyom_lsa_range (1000u from the
  hammer), candidates = specials/tank + witch + commons, SoftHas excludes
  already-hit, LOS from the hammer, no cone-gate (front 45° +300 orders the
  zigzag, tank +150). All HP reads via the safe v113 helpers (the chain hits
  commons freshly killed by the hammer itself).
- Commons feed the chain (infected branch counts the link and re-launches).
- 3-way launch banner; same-frame duplicate removed.
- sonic v6.61-OM: Sonic_LSAScanTarget's two naked m_iHealth reads (witch +
  infected) armored with the Task 89 recipe — the exact species of the
  owner's crash lived there too. Selection unchanged.

### Build

spcomp64 1.12.0.7267: 0 err / 2 pre-existing warnings (the new scan's unused
cls was caught by warning 203 and removed — zero new warnings). smx 741,253
B, image 4,233,235 B. Markers 12/12 OK, stale 0; Task 89's crash-fix markers
survive the build. State: manager 4.06.03-lsafix + Amy v114-OM + sonic
v6.61-OM + cstguard 3.2.1.


## 0ter. OM_Net.inc v1.0-OM — NETWORK HYGIENE HELPERS (new in Task 91, manager 4.06.04-netlean)

| Symbol | What it does |
|---|---|
| `OM_HintText(client, fmt, ...)` | PrintHintText gated per client: sends when the formatted text changed (max 10 Hz) or every 1.0 s while unchanged. Used by Sally's two shield-HP hints (T_SallyThink). Do NOT use it for one-shot messages (a different text sent < 0.1 s earlier is dropped) |
| `OM_SetView(client, ent, force=false)` | SetClientViewEntity only when the target changed (+ 1 Hz insurance re-assert); `force=true` at camera start/end. Used by Sonic_LSACamStart/Think/End (sonic v6.62-OM) |
| `OM_SetIntIfChanged(ent, type, prop, value)` | GetEntProp compare, write only on difference (LSA camera FOV) |
| `OM_Net_ResetClient(client)` | clears the gates; called at the manager's three `g_bOMSpawned` reset sites |
| include order | manager: `<OM_Net>` right before `<OM_Stun>`; OM_Net needs only `<sourcemod>` |

Function lines in `CACHE_function_index.txt` (section OM_Net.inc). Changed line anchors after
this task: manager `#define PLUGIN_VERSION` (4.06.04-netlean), `OnMapStart`/`OnClientPutInServer`/
`OnClientDisconnect` (+1 line each), sonic.inc `Sonic_LSACamThink` tail (~10195-10202),
`Sonic_LSACamStart`/`Sonic_LSACamEnd` (OM_SetView), Sally `T_SallyThink` (~833, ~851).
