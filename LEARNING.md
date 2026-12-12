# LEARNING.md — memory of hits, errors and knowledge (Sonic suite / L4D2 listen server)

Last updated: 2026-12-12 (Task 63). Repo: https://github.com/AmyRose21/scripting (clone at
`/home/z/my-project/repo-scripting`, HEAD `218a2e0` — **the owner committed Task 62 themselves**
("yea", 2026-12-12: `LSA_SRB2_REFERENCE.md` is in the repo). Environment: L4D2 listen server
`127.0.0.1:27015`, SourceMod 1.12, the owner is the host. NOTE: the sandbox is recycled between
sessions — re-clone if `/home/z/my-project/repo-scripting` is missing and re-download the compiler
(newest `sourcemod-1.12.0-gitXXXX-linux.tar.gz` from https://sm.alliedmods.net/smdrop/1.12/, use
`addons/sourcemod/scripting/spcomp64`). The shell cwd also resets to `/home/z/my-project` at the
start of a turn — `git` commands must run from `repo-scripting/` or with `-C`.

## 1. Task history in short

* **Task 63 (this delivery): NO code change — guide #2, the tracerock tracking reference.** The
  owner uploaded `l4d_tracerock.sp` (724 lines, "tank' trace rock" by Pan Xiaohai — "la 2, la
  versión mejorada de ese rastreo... trae ese código necesario de rastreo"): the L4D2 plugin
  whose tracking system was the source of the reverted v6.47 port. Fully analyzed and broken down
  in **`TRACEROCK_L4D_REFERENCE.md`** (new file; source kept at `upload/l4d_tracerock.sp`).
  Essence: the recipe = angle-based target pick + 1-frame lead + THE 13-RAY OBSTACLE FIELD
  (5 orthogonal + 8 diagonals, MASK_SOLID, survivors transparent) + THE COMMIT DOCTRINE (with
  LOS the obstacle horizon drops 1500→80 so the chase dominates; blind, surround at all costs) +
  repulsion/attraction forces (0.2 / 0.5, attraction 0.5→1.0 closer) + turn clamp π×1.5 rad/s +
  gravity 0.01 + velocity written via TeleportEntity every think. The author's 8 diagonals
  divide their repulsion by their OWN distance (`(base−d)/d` — explodes near walls; our v6.47
  port normalized them to /base, confirmed again by this read). Guide #1 (SRB2) = the brain
  (target-chain), guide #2 (this) = the flight (ray field); the composition map for the LSA
  re-implementation is `TRACEROCK_L4D_REFERENCE.md` §5 — the reverted v6.47 already proved the
  flight works in our suite, the new work is the chain.
* **Task 62: NO code change — the SRB2 LSA reference** ("Nueva carpeta (7).rar", 12 Lua files,
  6,772 lines, "Modern Amy" SRB2 mod). Broken down in `LSA_SRB2_REFERENCE.md`. Headline: the
  real LSA is a TARGET-CHAIN (search the next target after every hit; per-hit timer grows with
  the streak; ends only when no target is found), the flight to each enemy is an acrobatic FSM
  (predict-intercept + wall/pit/hazard states), hover never touches the floor, and the 4-verb
  target classifier (destroy/kill/interact/skip) is their anti-stall doctrine.
* The owner committed Task 62 as `218a2e0` ("yea", 2026-12-12) and Task 61 as `9eb8a86` ("ewe",
  2026-12-12 — the tank combo LIVE). Both times the delivery zip and the push were identical, so
  syncing was a clean fast-forward. LESSON: after delivering a zip, the next session may find the
  delivery already committed — diff against origin/main BEFORE editing anything.

* **THE OWNER REVERTED TASK 60 AND THE LSA — commit `b843478` "ewe" (2026-12-11 18:06), discovered by
  Task 61:** manager 3.77.125 -> **3.77.119** (the whole `OM_NETWATCH` section OUT, -467 lines),
  sonic.inc v6.47 -> **v6.45** (the LSA v6.46 + the tracerock tracking port v6.47 OUT, -535 lines),
  and the owner recompiled the smx themselves (733,223 bytes). Still in HEAD: the Task 60 sprite
  caches (Sally/Shadow/Sage/Knuckles), the `l4d_path_to_goal` compile fix, `DECOMPILE_DICT*`,
  `INFORME_OVERFLOW_ES.md` and the caches. **LESSON: diff the last-known HEAD against the real HEAD
  before building on anything — the owner pushes reverts with the same "ewe" message as everything
  else, and the working base may have moved BACK.**
* Task 61 (this delivery): manager v3.77.122 + sonic.inc v6.48 — **THE TANK COMBO**: the homing no
  longer staggers the tank; it lifts it off the ground + pushes it away, and when the flight detects
  the tank in the air, golpe 1 of the aerial multi attack opens (zigzag or vortex, one combo per
  homing cooldown). Details in section 5bis.
* Task 60 (previous): manager v3.77.125 with `OM_NetWatch`, sprite caches, path plugin fix — the
  NetWatch part was later reverted by the owner (see above).
* The owner reported `127.0.0.1:27015:send reliable stream overflow` on the host "en ráfaga" at chapter
  changes, "desde que a Sonic le coloqué LSA, multi ataque y ataque giratorio" (all added 2026-12-11,
  manager 3.77.118-3.77.121). Owner also reports: without the manager loaded it does not happen.
  (Status after the revert: the LSA and the tracking port are gone from the live build.)
* v3.77.88 (Task 16/23) removed the Tails PauseFix `ClientCommand("pause")` ping-pong ("Zero-Net").
* v3.77.122-3.77.124 (same day, parallel agent) blamed PathSense temp-entity beams and batched them. The
  owner kept seeing the error. **Task 60 showed why those versions could not work:** a temp entity is not
  allowed into the reliable stream (see 2).
* Task 59 (previous chat): diagnosis only, no code. Its A/B idea was `sv_pausable 0` (pause pulses).

## 2. Engine facts (reference source: BotoX/hl2_src-leak-2017, cached in `work/engine_src/`; NOT the L4D2 binary)

| Fact | Where | Confidence |
|---|---|---|
| `"%s:send reliable stream overflow\n"` is printed by `CNetChan::SendDatagram` when the channel's own OUTGOING reliable stream is overflowed; the flag is sticky (every later call prints again until the channel is reset) | net_chan.cpp:1615 | verified in source |
| On every non-overflowed `SendDatagram` the whole reliable stream is copied into the fragment wait list and reset, so an overflow needs ~a full buffer written between two calls, or one oversized write | net_chan.cpp:1010-1095, 1615+ | verified in source |
| `SendNetMsg` has no size pre-check (an oversized reliable message sets the overflow flag); `SendData` refuses too-big reliable data ("ERROR! SendData reliabe data too big") | net_chan.cpp:2524-2560, 2590-2617 | verified in source |
| Reliability of a message = `msg.IsReliable() || bForceReliable`; the `CNetMessage` base constructor sets `m_bReliable = true` (reliable is the DEFAULT; a message must opt out) | net_chan.cpp:2531; src/common/netmessages.h:75-89 | verified in source |
| Messages that opt out (unreliable): `NET_Tick`, `CLC_Move`, `CLC_VoiceData`, `SVC_Print`, `SVC_VoiceData` | netmessages.h:148, 157, 219, 235, 369-371, 576 | verified in source |
| **Temp entities cannot be reliable:** `CBaseTempEntity::Create( IRecipientFilter& filter, float delay )` starts with `Assert( !filter.IsReliable() && !filter.IsInitMessage() );` | src/game/server/basetempentity.cpp:118-124 | verified in source (2017 game code) |
| Server side: an overflowed server->client channel is a KICK (`"Client %d overflowed reliable channel."` in `CBaseServer::CheckTimeouts`, `"%s overflowed reliable buffer"` in `CBaseClient::ShouldSendMessages`), not this print | x_baseserver.cpp:1278, baseclient.cpp:1346 | verified in source |
| The three overflow print sites in the tree are net_chan.cpp:1615, baseclient.cpp:1346 and x_baseserver.cpp:1278 | grep | verified in source |
| => the message seen by the owner belongs to the **host client's own channel** (client->server reliable stream): the address printed is the server address as seen from the client | inference from the three rows above | high; not verified in the L4D2 binary |
| Reliable client->server writers in the reference: `NET_StringCmd` (`Cmd_ForwardToServer` -> `cl.SendStringCmd`), `NET_SetConVar` (`setinfo`), `CLC_ClientInfo`, `CLC_ListenEvents`, `CLC_RespondCvarValue`, file requests (`RequestFile`), `CLC_FileCRCCheck` | baseclientstate.cpp, cl_main.cpp, src__engine__cmd.cpp | verified in source |
| `cl.CheckFileCRCsWithServer()` is called on EVERY client frame, right after `CL_ReadPackets` and `CL_ProcessVoiceData` (the function body is not in the leak tree) | host.cpp:2696-2704 | call site verified |
| `CLC_FileCRCCheck` (reliable by default) = type(6 bits) + reserved(1) + path-id code(2) + prefix code(3) + version char(8) + MD5(128) + six 32-bit values + the filename string without its common prefix: 42.5 bytes fixed, 63.5-86.5 bytes for typical material / sound / model paths, so about 1,371 files fill 96 KB (`scripts/crc_msg_size.py`; the 8-bits-per-character string writer is assumed, bitbuf.cpp is not in the tree) | x_netmessages.cpp:305-346 | layout verified, size computed |
| The server ignores `CLC_FileCRCCheck` unless it is in pure server mode (`if ( !sv.IsInPureServerMode() ) return true;`); that says nothing about whether the client SENDS it | sv_client.cpp:256-260 | verified in source |
| The client-side CRC sender cannot be read: `CBaseClientState::CheckFileCRCsWithServer` has no body in the tree and in this revision the tracker side is stubbed (`MarkAllCRCsUnverified` empty, `GetUnverifiedFileHashes` returns 0) | src__filesystem__filetracker.cpp:229-237 | open: the CRC path is neither confirmed nor excluded for L4D2 |
| Packets between client and server on one machine do not use sockets unless `net_usesocketsforloopback 1`; the receiving side sees a sender address of type `NA_LOOPBACK` | x_net_ws.cpp:2354, 1383 | verified in source |
| The client channel is created with the SERVER address (`NET_CreateNetChannel( m_Socket, &adr, "CLIENT", this )` in `FullConnect`) | baseclientstate.cpp:682-687 | verified in source |
| While its reliable stream is overflowed the channel returns 0 BEFORE building a datagram: an overflowed channel sends nothing at all (reliable or unreliable) until it is cleared or recreated | net_chan.cpp:1614-1618 | verified in source |
| The client flushes its channel in `CL_Move` (`cl.m_NetChannel->SendDatagram( NULL )`); on loopback that send is rate limited only with `host_limitlocal 1` | cl_main.cpp:2227, 2151-2153 | verified in source |
| The "local network backdoor" (entity state copied without packets) is enabled only when `Host_IsSinglePlayerGame()` is true, so it is off on a multiplayer listen server | cl_main.cpp:399-406 | verified in source |
| Loopback channels are not rate limited unless `host_limitlocal 1`; `NET_SetConVar` is never processed on the local client (convars are linked directly) | cl_main.cpp:2151-2153, baseclientstate.cpp:1053-1058 | verified in source |
| Reliable buffer: `NET_MAX_PAYLOAD_V23 = 96000` bytes (old protocol), `NET_MAX_PAYLOAD = 288000` (new protocol) | net.h:55-57 | L4D2 size ASSUMED 96 KB |
| Garry's Mod wiki describes the same engine message as a CLIENT-side overflow: "the client won't be able to send any net messages to the server"; later the client is kicked as timed out; fix = "reduce the amount of net messages ... and distribute them" | https://wiki.facepunch.com/gmod/Networking_Usage (opened 2026-12-11) | other game, same lineage |

Not verified (no L4D2 binary, no live server here): the exact L4D2 flush gating, whether the L4D2 client
clears the overflow flag by itself, the exact buffer size, whether L4D2 has `sv_pure` (the NetWatch
settings dump answers this on the owner's machine).

## 3. Why the earlier fixes (3.77.122-3.77.124) could not remove the message

They staggered/blocked PathSense beams (`TE_Send`, `TE_SendToClient`) and split the map-start chain
(`OM_MapBatch`). A temp entity is unreliable snapshot data and `CBaseTempEntity::Create` asserts the
filter is not reliable, so beams never enter any reliable stream. Reducing them cannot change an overflow
of the reliable stream. The same applies to entity property changes (`SetEntProp*`, `TeleportEntity`),
which are unreliable deltas.

## 4. What the suite really sends (static analysis + SMX dictionaries)

* Server -> client RELIABLE (can only overflow the SERVER-side channel, which kicks instead of printing
  this message): `PrintToChat`, `PrintCenterText`, `PrintHintText`, `PrintToConsole`, `StartMessage` +
  `BfWrite*` (usermessages), `ClientCommand` (stufftext), game events.
* Server -> client UNRELIABLE: temp entities (`TE_*`), entity props, `EmitSound`.
* Client -> server (the channel that prints the message): only what the client itself sends. The suite
  stuffs exactly 9 console lines per bind refresh (`bind z/x/c/v/b ...`, `unbind v/b`), which run on the
  client and are NOT forwarded back. Every key press on a bound ability key forwards one small string
  command (`sm_sjs_ability*`, `sm_amymodo`). No plugin of the 84 active ones uses `QueryClientConVar`,
  `SetClientInfo` or `SetUserCvar`.
* Textual call sites in the manager plus the 24 suite includes it pulls in (25 files, third-party
  includes excluded, comments and strings stripped, `scripts/netcall_count.py`, measured on the
  delivered tree): PrintCenterText 248, CreateTimer 182, PrintToChat 181, PrecacheSound 166,
  PrintToConsole 162, TE_SendToAll 144, TeleportEntity 353, PrecacheModel 89, AddFileToDownloadsTable 50,
  PrintHintText 47, EmitSoundToClient 33, TE_Send/TE_SendToClient 4/5, ClientCommand 9 (all nine in the
  manager), FakeClientCommand 4, StartMessageOne 2, QueryClientConVar 0, SetClientInfo 0, SetUserCvar 0.
* `CACHE_function_index.txt` (in the ZIP) lists all 1,788 functions of those 25 files with their line
  (`scripts/linemap_task60.py`), so a new chat can locate any function without scanning.

Open producers (NOT confirmed): pure-server CRC checks sent by the client at each sign-on (grows with the
number of loaded custom files), sprays/uploads (`sv_allowupload`), or an engine path that cannot be read
offline. The live NetWatch log (section 6) is the instrument that decides.

## 5. Task 60 changes (all compiled with 0 errors)

| File | Change | Numbers |
|---|---|---|
| `Sonic_ability_manager.sp` | 3.77.124 -> **3.77.125**: `OM_NETWATCH` section before `OnPluginStart`, convar `om_netwatch` (default 1, range 0-2), one-line calls in `OnGameFrame`, `OnMapStart`, `OnMapEnd`, `OnRoundStart`, `Event_PlayerSpawn`, `OnClientPutInServer`, `OnClientDisconnect`, new forwards `OnClientCommand` and `OnClientSettingsChanged`, changelog note and version reply | +234 / -2 lines; file 7038 -> 7270 lines; code 2,113,084 -> 2,120,996 bytes; natives 306 -> 311 (only `GetClientAvgChoke/Data/Latency/Loss/Packets` added, none lost); publics 1782 -> 1797 |
| `include/Sally.inc` | `g_iSallyBeamSprite` / `g_iSallyGlowSprite` + lazy stocks `Sally_BeamSprite()`, `Sally_GlowSprite()`; `Sally_OnMapStart` stores the indices; 6 runtime `PrecacheModel` calls replaced (5 x `SALLY_PARTICLE_RING` in ability code, 1 x glow01 in `T_SallyThink`) | v6.1 -> v6.1.1; +31 / -9 |
| `include/Shadow.inc` | `g_iShadowBeamSprite` / `g_iShadowGlowSprite` + stocks `Shadow_BeamSprite()`, `Shadow_GlowSprite()`; 13 runtime calls replaced (12 in snap/blast/ring code, 1 in `Shadow_PreThink`) | v6.0-OM -> v6.0.1-OM; +36 / -16 |
| `include/Sage.inc` | `Sage_CastTeamShield` uses `Sally_BeamSprite()` | v2.1 -> v2.1.1; +2 / -2 |
| `include/Knuckles.inc` | stock `Knux_BeamSprite()` (same lazy cache as the existing `g_iKnuxBeamSprite`); `Knux_PerformGroundSlam` uses it | +10 / -1 |
| `include/l4d_path_to_goal.inc` | REPO BUG FIXED: the standalone plugin did not compile (4 x error 017: `g_hCvarBatch`, `g_bPTGSpawnedMap[3 uses]` were missing) and never read `l4d_path_to_goal_batch`; both globals and the documented batch logic in `DrawBeam` are restored | +11 / -1; `l4d_path_to_goal.smx` builds again (code 106,500 bytes; the compressed file is about 44.8 KB and its exact byte count moves by a few bytes with the compile time, so compare the CODE size, not the file size) |

The sprite caches are behaviour preserving: the same path is precached at map start (it already was), so
the index is identical to the one `PrecacheModel()` returned before; a late plugin load resolves it on
first use. No FX parameter, model path, sound or gameplay value was modified.

## 5bis. Task 61 — THE TANK COMBO (all compiled with 0 errors)

Owner request (2026-12-11, verbatim): "cambio del homing ahora el homing no aturdira (no colocara en
stagger al tank) si no lo levantara del suelo y lo empujara.) (la fuerza de impulso sera regular y el
empuje igual... para que el homing tenga la posibilidad de usar el ataque multiple ahora se podra
activar sin importar si el homing es su 1 activacion o ya ha usado el homing unas cuantas veces al
detectar que el tank esta en el aire se aplicara el multi y no se podra reaplicar hasta que el homing
cumpla su jornada de enfriamiento osea en pocas palabras solo sera un combo por homing (pasa el cd)
y vuelve a tener 1 combo para usar. osea otro combo contra tank".

| File | Change | Numbers |
|---|---|---|
| `include/sonic.inc` | v6.45 -> **v6.48**: [1] the homing impact vs TANK no longer calls `SIStagger_Auto` (that was the L4D_StaggerPlayer engine stagger, tank 3.0s) — instead it LIFTS + PUSHES the tank (regular forces, convars `sonicom_homtank_lift` 450 / `sonicom_homtank_push` 380, direction Sonic->tank). [2] with the combo gate open, the impact is REPLACED by the launch and the chain enters new phase 5 `TANKWAIT`: the flight re-asserts the back-bounce and at 0.22s, when it DETECTS the tank in the air, golpe 1 fires (damage + OM_Stun = suspended statue) + the v6.45 coin toss (zigzag/vortex) + the finish rule. [3] gate `g_fSonicHomTankNext` = one combo per HOMING CD (`Sonic_HomTankGateArm`: the activation that opened it arms the gate until ITS OWN action CD ends; window uses that already passed get a full 4.5s; no activation counting). [4] gate is spent when golpe 1 lands; if the tank never lifts off, clean exit at 0.85s WITHOUT spending it. [5] an already-airborne tank still opens through the normal aerial path (`Sonic_HomChainTryStart`) but also respects the gate. [6] RESCUED FIX from the reverted v6.46: the coin toss now uses `GetRandomFloat` (engine RNG) instead of `GetURandomFloat` (the owner reported variant 2 "no parecía salir" with the SourcePawn stream). New functions: `Sonic_HomTankGateArm` (7979), `Sonic_HomChainOpen` (7996, golpe 1 + toss extracted and shared aerial/tank), `Sonic_HomTankComboTryStart` (8101, the launch), TANKWAIT branch in `Sonic_HomChainThink` (8257). New convars: `sonicom_homtank` (1; 0 = exact v6.45 impact: stagger + 800/+400 push), `sonicom_homtank_lift` (450), `sonicom_homtank_push` (380) | file 8,924 -> 9,154 lines; baseline code 2,095,536 -> 2,102,216 bytes |
| `Sonic_ability_manager.sp` | 3.77.119 -> **3.77.122** (numbers 3.77.120/121 were the reverted LSA versions; 122 is the first fresh number). Version note only, no functional change | 1 line (the changelog define) |
| `Sonic_ability_manager.smx` | recompiled with the delivered sources (the owner may recompile with their own compile.exe) | 735,868 bytes |

Numbers skipped on purpose: sonic.inc v6.46/v6.47 and manager 3.77.120/3.77.121 exist in the git
history as delivered-then-reverted; reusing those numbers would make two different behaviours share a
version string.

### The homing-vs-tank flow after v6.48 (for future chats)

1. `Sonic_PerformHomingImpact` (sonic.inc:7708) tries, in order: `Sonic_HomTankComboTryStart` (tank on
   the ground + gate open -> launch + TANKWAIT, impact replaced), then `Sonic_HomChainTryStart`
   (special/witch airborne -> the v6.44/45 aerial chain; a TANK here must also pass the tank gate),
   then the normal impact — where a tank now gets damage (never lethal: capped to leave 1 HP) + the
   LIFT/PUSH launch and NO stagger.
2. `Sonic_HomChainThink` FSM phases: 1 = zigzag back-bounce, 2 = auto-guided dash-in, 3 = final lock
   (pegado), 4 = vortex orbit (`SONIC_HOMCHAIN_SPIN`), **5 = TANKWAIT (new)**. The victim is
   re-validated every tick; an invalid victim ends cleanly; `Sonic_CancelHoming` clears the whole
   chain on every legacy exit (incap/grab/death/reset).
3. The aerial chain vs specials/witches is UNTOUCHED (same trigger: victim already airborne at the
   homing impact; `sonicom_homchain_air 0` also opens it against ground targets — with the air check
   off, a grounded tank with the gate closed can still open the OLD chain through this path, which is
   pre-existing v6.45 behaviour).
4. The witch never gets the launch (her flight stays `WitchFlight_Launch`); commons are unchanged.

## 5ter. Task 62 — the SRB2 LSA reference (where the guide lives)

The owner's guide for the LSA re-implementation is **`LSA_SRB2_REFERENCE.md`** (repo root) — the
complete breakdown of the SRB2 "Modern Amy" Smart LSA v2.0 (12 Lua files, 6,772 lines, uploaded
2026-12-12; extraction at `/home/z/my-project/work/lsa_srb2/`). Read THAT file before touching the
LSA; the essence in three lines:

1. **It is a target-chain, not a hit-count**: after every hit it searches the NEXT target
   (scored: proximity + front alignment + ring clusters / boss+combo priority, dynamic range
   1800→2600) and the per-hit timer RESETS to `min(90 + combo*10, 160)` tics — the chain only
   ends when the search returns nothing. Our reverted v6.46 was a single-victim chain; THIS is
   the missing piece.
2. **The flight to each enemy is an acrobatic FSM**: predict-intercept steering (aim where the
   target will be, lead clamped 24 tics) + wall/pit probing (5 samples + 10 detour angles) +
   missile dodge + the state table (CHASE/STRIKE/DIVE/RICOCHET/ORBIT/WALL_CLIMB/PHANTOM_STEP/
   SPIN_SLASH + PREDICT_AVOID/DODGE/JUMP_HOP).
3. **Never touch the floor** (MF_NOGRAVITY + a 32u hover clamp validated with P_CheckPosition)
   and **every exit cleans ALL the flags** (their noclip bug note: half-cleaned flags = falling
   through floors afterwards — same doctrine as our Sonic_CancelHoming funnel).

## 5quater. Task 63 — the tracerock tracking reference (guide #2, where the flight lives)

The owner's second guide is **`TRACEROCK_L4D_REFERENCE.md`** — the complete breakdown of
`l4d_tracerock.sp` (Pan Xiaohai), the L4D2 plugin the reverted v6.47 ported the LSA flight from.
Read it before any LSA flight work; the essence in three lines:

1. **The flight is the 13-ray obstacle field + the commit doctrine**: 5 orthogonal + 8 diagonal
   rays (MASK_SOLID, the victims are transparent so the missile never dodges what it wants to
   hit) repel with `−0.2×(base−d)/base`, the attraction to the predicted target pulls at
   `0.5→1.0` (closer = stronger), and the LOS flip (`base 80` visible vs `base 1500` blind) makes
   the flight COMMIT when it sees the target and SURROUND walls when it doesn't.
2. **Curves, never snaps**: the correction per think is clamped to `π×duration×1.5` rad/s and
   ADDED to the current heading; velocity is written directly (TeleportEntity, gravity 0.01) —
   the same "smooth steering" rule as SRB2's LSA_SteerAngle.
3. **Bugs to not re-import**: the 8 diagonals divide their repulsion by their OWN distance
   (`(base−d)/d`, explodes near walls — our v6.47 port normalized all 13 to /base) and the lead
   is only 1 frame (our port's `sonicom_lsa_lead` 0.20 s is the sane form; SRB2 clamps
   lead_tics to 24). Target picking by angle alone is weaker than the scored search of guide #1
   (§2) — for the LSA: guide #1 picks WHO, guide #2 flies THERE. Composition map:
   `TRACEROCK_L4D_REFERENCE.md` §5.

## 6. OM_NetWatch — what it logs and how to read it

**(REVERTED BY THE OWNER in commit b843478 — the live manager v3.77.119/122 does NOT contain NetWatch
any more. Kept here because the owner may ask for it back, and the reading guide still applies if it
returns. The section was at lines 4292-4513 of the 3.77.125 manager.)**

`om_netwatch 0|1|2` (1 = map-load window of 30 s + bursts + silent clients; 2 = one line per second
always). Output goes to the server console and `addons/sourcemod/logs/L*.log`, prefix `[NetWatch]`.

1. `=== mapa '<map>' cargado`: engine settings dump (`sv_pure`, `sv_consistency`, `sv_allowupload`,
   `net_chokeloopback`, `rate`, ...). "(no existe en este motor)" is itself an answer.
2. Timeline: `primer frame del servidor`, `round_start`, `player_spawn de <player>` (seconds after the map).
3. Per client and per second: `cmds N/s (pico en un frame P: names)` = string commands that arrived FROM
   the client; `ajustes N/s` = `OnClientSettingsChanged`; `S>C` = server->client bytes, packets, choke,
   loss; `C>S` = client->server bytes and packets; latency; spawn time.
4. Two alarms: a **burst** (`cmds >= 20/s`, `>= 10 in one frame`, or `ajustes >= 5/s`) points to a
   client->server producer; `EL SERVIDOR NO RECIBE PAQUETES DE ESTE CLIENTE` means the client went silent
   after spawning, which is what a client whose reliable stream just overflowed looks like from the server.

Decision table for the owner's log: burst alarm at the chapter change -> the producer is a flood of
client commands/settings (names are printed); no burst but the silence alarm -> the producer is something
a plugin cannot see (CRC checks / uploads): test `sv_allowupload 0` and, if the dump shows it exists,
`sv_pure 0`; neither alarm and no silence -> the message is printed by another channel and the log must
be sent back for a new analysis.

One-line A/B tests for the owner (one at a time, each answers one hypothesis): `sv_pausable 0` (no pause
pulses at all), `sv_allowupload 0` (no client uploads), `sv_pure 0` (only if the settings dump shows the
convar exists). If the message survives all of them, the producer is inside the client engine and the
next step is the NetWatch log, not more plugin edits.

## 7. Tooling written in Task 60 (`/home/z/my-project/scripts/`)

* `hotscan.py` — classifies functions as tick-hot / event-hot and counts expensive calls. **Bug fixed:**
  its comment stripper blanked real line breaks inside string literals with `\<newline>` continuation
  (Amy.inc from line 2773), shifting every later line number. It now keeps the newline.
* `stripcheck.py` — proves `strip_comments()` preserves all offsets (`OK` = line numbers are exact).
* `precache_audit.py` — lists `Precache*` / `AddFileToDownloadsTable` / `FileExists` calls with the
  enclosing function and flags those outside load hooks.
* `dupscan.py`, `fnpeek.py`, `note_range.py`, `show_notes.py`, `fetch_url.py`, `fetch_engine_file.py`,
  `smx_analyzer.py`, `inventory_matrix.py` (older helpers still valid).
* `patch_task60_inc.py`, `patch_task60_manager.py` — the exact edits of this task, each replacement
  asserts its occurrence count (resumable: an already patched file is skipped).
* `crc_msg_size.py` - bit layout and size of `CLC_FileCRCCheck` (numbers quoted in section 2).
* `netcall_count.py` - counts the call sites of network-writing natives in the manager and the suite
  includes it pulls in (follows `#include <Name>` without extension, skips third-party includes).
* `linemap_task60.py` - line numbers of every function of the manager and of the edited includes
  (source of the map in `CACHE_suite_code.md`).
* `build_task60.py` - final compile, analyzer check and ZIP build.

Audit results (after the fix): 21 runtime precache calls removed from the tick/ability paths; left on
purpose because they are one-shot or dynamic: `Amy_VisionSpawnClone` (`PrecacheModel(mdl)` of an existing
entity's model), `Doll_Timer_NerviosRevive` / `DollSys_Timer_NerviosRevive` (once per revive),
`Doll_DrawPuppetThread`, `Kolossos_SndResolve`. Duplicate precache literals are modest (12 duplicate
`PrecacheSound` calls, mostly shared engine sprites), so a mass de-duplication was not worth the risk.

## 8. SourceMod 1.12 API facts (learned the hard way)

* Net statistics natives: `GetClientLatency`, `GetClientAvgLatency`, `GetClientAvgLoss`,
  `GetClientAvgChoke`, `GetClientAvgData`, `GetClientAvgPackets` (clients.inc:711-771). The flow enum is
  `NetFlow_Outgoing` / `NetFlow_Incoming` / `NetFlow_Both` (clients.inc:41). There is NO
  `GetPlayerNetInfo` / `GetNetChannel` methodmap in the 1.12 includes.
* New-style varargs: `void F(const char[] fmt, any ...)` — `any:...` is error 147.
* `static const char names[][] = { ... };` inside a function is valid.
* The only warning of every build is `halflife.inc(655) warning 234 CreateDialog is marked as deprecated`:
  it comes from SourceMod's own stock `DisplayAskConnectBox` (halflife.inc:648-657), not from the suite.
* Compile line (run in the repo root; the sandbox recycles, so Task 61 re-downloaded the toolchain):
  `/home/z/my-project/work/ref/addons/sourcemod/scripting/spcomp64 -i. -iinclude <file>.sp -o <out>`.
  `l4d_path_to_goal.sp` compiles on its own (globals live in `include/l4d_path_to_goal.inc`).
* **RNG (learned from the owner's own report):** `GetURandomFloat()` is the SourcePawn URCL stream and
  the owner OBSERVED bias with it (v6.45 coin toss: "la 2ª variante no parecía salir"); the fix used
  `GetRandomFloat(0.0, 1.0)` — the ENGINE RNG, the same one the always-on FX of the suite uses. Task 61
  rescued that fix into `Sonic_HomChainOpen`. Prefer `GetRandomFloat` for gameplay-visible rolls.

## 9. Git facts

* The Task 61 clone lives at `/home/z/my-project/repo-scripting` (the Task 60 clone at
  `/home/z/my-project/repo` was recycled with the sandbox). Always clone/pull fresh — the owner pushes
  reverts with the same "ewe" commit message as normal commits.
* The clone shows ~862 files as modified because of a file-mode change (100644 -> 100755,
  `core.filemode true`): `git diff --numstat` prints `0 0` for them. Real content changes are only the
  files listed in the task tables. Do not "fix" the modes and do not include those files in a delivery.

## 10. Hits and errors of this session

* Hit: comparing the last-known HEAD (`75e8a61`) with the real HEAD (`b843478`) BEFORE building caught
  the owner's revert (NetWatch out, LSA out) — building on the memory's assumption would have produced
  a patch against a manager version that no longer exists.
* Hit: `git show b843478^:include/sonic.inc` on the PRE-revert source recovered the v6.46 coin-toss fix
  (`GetRandomFloat` instead of `GetURandomFloat`) and its owner-reported bias — rescued into v6.48.
* Hit: the deferred golpe 1 (TANKWAIT) keeps the tank's launch REAL: stunning at the impact would freeze
  it on the ground (a frozen body integrates no velocity, v6.4 doctrine) and the whole point is a tank
  that visibly flies first.
* Error avoided: `Sonic_HomChainEnd` bounces Sonic by `g_vSonicHomChainHitDir` — during TANKWAIT no golpe
  had set it yet, so the launch path also stores the hit direction (a stale/zero vector would have made
  the failsafe exit bounce straight up).
* Not possible here: no live L4D2 server in this sandbox — the combo was verified by compiling (0
  errors) plus a line-by-line re-read of every edited function, not by playing it. The owner tests in
  the live server.
* Older lessons that stay true (from Task 60's session): `CBaseTempEntity::Create` asserts the filter is
  not reliable (TE beams can never enter a reliable stream); patch scripts should assert occurrence
  counts and be resumable; `Format(name, sizeof(name), " %s", name)` aliases output and argument — use a
  second buffer; Reddit/AlliedModders threads return HTTP 403 from this sandbox (GMod wiki and GitHub
  raw are readable).

## 11. Owner rules that always apply

Always pull the repo first; the ZIP contains only modified/created files; keep this file, the code cache,
the worklog and the decompile dictionary updated (learning files in English, delivery in Spanish); never
modify FX code; never reintroduce OM Survivors / LoL Survivors bot systems; compile with 0 errors;
verify before delivering; never present an untested fix as confirmed.
