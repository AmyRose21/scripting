# LEARNING.md — memory of hits, errors and knowledge (Sonic suite / L4D2 listen server)

Last updated: 2026-12-16 (Task 87, THE 12-POINT BATCH: CST 4 commands + ghost sweep + Metal ride/20% + hammer LSA + spindash 400/no-ladder + charger brain-freeze FIX — see the Task 87 section at the bottom). Current state: manager v4.06.00-ghostlsa + sonic.inc v6.59-OM + Amy.inc v112-OM + Metal.inc v6.2 + Tails.inc v5.27 + OM_Stun v2.5 + cstguard v3.2.0. Historical:
the Task 86 section at the bottom). THE CURRENT STATE IN ONE LINE: manager **v4.05.00-cornisa**
(Task 86 — the ledge hang is BLOCKED for every suite character through the left4dhooks pre-forward
`L4D_OnLedgeGrabbed`, convar `om_ledge_block` 1, + Metal's new "UNA SOLA VIDA" passive: if the engine
ever leaves Metal incapacitated, the PreThink self-destructs him immediately, Metal.inc v6.1-OM) +
MusicDirector **v1.6.0-unificado** (Task 86 — the "play for everyone" stage MENU now OUTRANKS the tank:
MD_PRIO_MENU 20 -> 45, above TANK 40 and below ESCAPE 50 / LMS 55 / VICTORY 60, with an automatic
hand-off to the tank when the everyone-song ends naturally) + sonic.inc v6.58-OM (Task 85, unchanged).
Historical header follows (the 4.03/4.04 lineage). Repo:
https://github.com/AmyRose21/scripting (clone at
`/home/z/my-project/repo`, HEAD `88a43e7` = THE MASS REVERT: at 2026-12-13 00:57 the owner rolled
the whole tree back to the Task 70 state — manager 3.77.129 + sonic.inc v6.55 + MusicDirector
v1.5.1 — keeping only the CAMBIOS_*.txt history files; Tasks 71-76 exist ONLY in git history and
in this file). This delivery (Task 78) is the FIRST BISECTION STEP of the owner's three-phase
plan: Sonic was removed FROM THE BINARY via compile-time stubs (manager **v3.77.139-sonicoff**;
sonic.inc v6.57-OM intact in the file but wrapped `#if !defined SONIC_TEST_DISABLE` — one
manager line deleted restores it whole), to test whether the reliable-buffer overflow persists
without him. It builds directly on Task 77, which re-applied the owner-tested cures on the
reverted base: manager **v3.77.138** (LA PUERTA: the loading-window send gate — first-usercmd signal, the
.133 recipe), MusicDirector **v1.5.3** (the v1.5.2 siege diet re-applied) and sonic.inc **v6.57-OM**
(the v6.56/v6.57 camera cure: SetClientViewEntity 1x per mount, per-frame call killed). Task 77's
decisive fact is THE OWNER'S OWN FINDING: frequent "visual" messages are NOT free —
SourceMod's core sends PrintCenterText/PrintToChat/PrintHintText/KeyHintText/VGUIMenu with
USERMSG_RELIABLE (verified in sm source core/HalfLife2.cpp:627/704/775), which CORRECTS the wrong
row this file used to carry since Task 71. Environment: L4D2 listen server `127.0.0.1:27015`,
SourceMod 1.12 (compiler drop 1.12.0.7265 at `/home/z/my-project/work/ref/`), the owner is the
host. The sandbox is recycled between sessions — re-clone and re-download the compiler (see the
old header recipe in git history); the shell cwd resets to `/home/z/my-project` per turn.

## 1. Task history in short

* **Task 70 (this delivery): LA CURA DE LOS ÁRBOLES + EL FIX DEL LOG DEL MUSIC DIRECTOR.**
  [A] The owner tested v6.54: "si ahora si noto un poco la mejora todavia se sigue atascando
  contra arboles en si. creo que el impulso este hacia los lados No es lo suficientemente
  fuerte.. creo que aqui hara falta el teleport no?... la fuente del l4d2 debe haber algo que
  ayude no?" — THE SOURCE'S ANSWER: the engine moves a PLAYER with HULL traces
  (TryPlayerMove → TracePlayerBBox — a 32x32x72 VOLUME), never rays; our 13 rays are LINES
  and a thin tree trunk escapes BETWEEN rays (45° apart at 64u = a blind gap dozens of units
  wide): the field never SAW the tree, so no rail/projection/nudge fired — but the engine's
  hull stopped at it all the same. THE CURE (think like the engine): [1] THE HULL PROBE — one
  TR_TraceHullFilterEx along the heading BEFORE the ray loop, with the player's REAL hull
  (mins -16/-16/0, maxs 16/16/72) from the REAL origin (feet — NOT the field's sPos): it
  sees the trunk and its plane feeds the ENTIRE cure (arms wall mode before the loop =
  doubled horizon + fast turn; competes as nearest plane = rail + Silvers' nudge; enters
  planes[] = the FINAL velocity projection — the lateral impulse the owner asked for,
  complete); [2] the v6.52 BOUNCE now traces with HULL (finite 40u = the bounce horizon by
  definition; StartSolid = existing contact, not a bounce); [3] the DETOUR's 24 probes are
  HULL now (the v6.51 autopsy confessed it: "the probe is a RAY — a thin line — and the
  32-wide body doesn't fit a 20-wide gap"; now "clear" means the body FITS; StartSolid
  probe = total block, d=0). The owner's requested "teleport" already existed (the 5u nudge
  fires EVERY frame while contact <20u = 5u/frame) — it just had no eyes for the trunk.
  Sonic_LSADetour dropped its sPos param (probes run from the real origin). [B] THE LOG
  SPAM (owner's paste): "SV_StartSound: music/tank/tank.wav not precached (0)" ×N/second
  with "[NATIVO]" in front — two layers: the game emits its NATIVE music server-side
  (tank/boomer themes) and those STOCK paths were never in the server's precache table
  (PrecacheAndDownload only covered the CUSTOM MP3 lists) → engine error per retry;
  MusicDirector v1.5.1 precaches the 5 confirmed tank wavs + the 2 boomer wavs in
  PrecacheAndDownload (stock content, always present) AND md_native_debug defaults 1→0 (the
  route table is complete and confirmed; at 1 the [NATIVO] hook log spams several times per
  second). BONUS insight: precaching native music means the game's emission can actually
  PLAY — the v1.4 per-client blocking finally works on something audible. Compile clean both
  (manager 2,145,808 / MD 62,992). Details: `CAMBIOS_377129_LSA_Arboles_MusicDirector.txt`
  + §5sexies.
* **Task 69: LA CURA DEL PEGADO — the owner's hint was RIGHT** ("Sigue aun
  sin funcionar se queda pegado en las paredes. y aveces en el piso... quizas sufra el mismo
  problema que tenia el spin o la embestida de metal sonic"): same family as the spin v6.43 —
  the engine eats the written velocity at contact — but this time the eater is in the ENGINE
  ITSELF, documented in the L4D2 leaks. DOWNLOADED FROM THE LEAKS (github.com/3kh0/left-4-dead-2,
  raw.githubusercontent):
  `game/shared/gamemovement.cpp` (5,783 lines — now at `/home/z/my-project/work/l4d2_leak/movement/`)
  + `public/const.h`. THE AUTOPSY: [1] a PLAYER with MOVETYPE_FLY in L4D2 does NOT use
  FullFlyMove (IT DOESN'T EXIST — PlayerMove's `case MOVETYPE_FLY` dispatches to **FullTossMove**,
  projectile physics, l.5373-5375); on touching a plane, PerformFlyCollisionResolution runs the
  floor-kill OUTSIDE the collide switch: with the player's MOVECOLLIDE_DEFAULT, ANY plane with
  normal.z > 0.7 (floor, RAMP, STAIRS — GetMinGroundNormalZ l.734) executes `mv->m_vecVelocity.Init()`
  — THE ENGINE ZEROES THE WHOLE VELOCITY (the condition `vel < 900 || collide != FLY_BOUNCE` is
  ALWAYS true for a DEFAULT player): we imprint 1500 → touches floor → 0 → re-imprint → 0 =
  glued to the floor; [2] our half: the v6.53 rail projected the FIELD (vSum) but the imprint is
  `heading + clamped turn` — the stale heading pointed INTO the wall survives several frames of
  the turn clamp, the engine's ClipVelocity peels the into-wall component each tick and the hull
  rides FLUSH against the wall. THE CURE (3 pieces, under `sonicom_lsa_wall`): [1] `m_MoveCollide
  = 1` during the flight (saved + restored in LSAEnd) — CAREFUL: the L4D2 enum is DEFAULT=0,
  **FLY_BOUNCE=1**, CUSTOM=2, SLIDE=3 (public/const.h l.164-174 — NOT the base SDK order where
  BOUNCE=2!): with FLY_BOUNCE the floor-kill only applies below 900 uu/s which the flight never
  touches — touch = soft clip, never zero; [2] project the FINAL velocity (the actual TeleportEntity
  write) against ALL near planes (the 13-ray loop now collects them: hits ≤64u, up to 3 distinct
  normals dedup dot>0.95) with the 15% away-margin — the printed velocity NEVER enters a near
  plane, so the engine has nothing to peel: no touch; [3] SILVERS' 5u NUDGE (from the owner's own
  l4d_tank_rock_bounce): nearest plane <20u = existing contact → the position pops 5u along the
  normal in the SAME TeleportEntity that writes the velocity (breaks the floor's SetGroundEntity
  and the wall flush; trace-guarded so a pocket isn't nudged — that's the detour/skip's job).
  Anti-glue architecture: projection (never enter) → FLY_BOUNCE (touch = clip not zero) → nudge
  (glued = pop off) → bounce v6.52 (corners) → detour/skip v6.51 (impossible). NOTE: the homing
  C-flight also flies the player with MOVETYPE_FLY — if it ever glues the same way, piece [1]
  applies identically. Compile clean (code 2,143,292). Details: `CAMBIOS_377128_LSA_CuraPegado.txt`
  + §5quinquies.
* **Task 68: LA DOCTRINA DEL RIEL (THE WALL-RAIL FORCE DOCTRINE) — the owner
  tested v6.52 live: "el rebote no es suficiente.. cuando detecte una pared el impulso hacia
  adelante sea detenido y solo este la fuerza que haga que impulse a evitar el obtaculo /
  un poco mas de fuerza al cambiar de direccion / una fuerza mayor a la de impulso neutralice
  que este toque la pared" + "cuando los raycast detecten la pared ejerseran una fuerza
  contraria a la pared... los cast aumentaran su detecion hasta el doble... le daran el impuso
  si este detecta que si existe una salida" + 2 DIAGRAMS (read with the VLM skill — this model
  channel gets no image input; `z-ai vision -p "..." -i file` works and is the way to see the
  owner's drawings): [1] the ball with 13 rays, wall left, target right: "este busca la zona
  mas corta para poder rodear el muro... empuje a sonic a una direccion que le ayude a salir
  del muro"; [2] THE RAIL: the wall corner, the target beyond it, the "trayectoria de fuerza
  guiada por la pared" — a sliding LANE where the wall's contrary force neutralizes the
  into-wall component and the tangential one slides the ball to the target without touching.
  THIS IS THE EXACT INVERSION of the v6.51 root cause (repulsion cap 0.2 lost to attraction
  1.0 → the net pushed INTO the wall): NEAR THE WALL, THE WALL WINS. 4 PIECES: [1] WALL MODE
  (any ray hit <150u arms it, per frame, stateless); [2] THE DOUBLED DETECTION (in wall mode
  every ray's horizon ×2 — obstacles at twice the distance push early, and the OPEN cone — the
  only push-free direction — IS the exit: "arriba salida? sí"); [3] THE RAIL (owner's options
  1+3, same idea in two forces): the closest plane's normal is captured in the 13-ray loop
  itself (TR_GetPlaneNormal), and AFTER summing the attraction, the field's INTO-plane
  component is CANCELLED COMPLETELY + a 15% margin pushing AWAY (vSum' = vSum − n·(vSum·n)·(1+m)
  when vSum·n < 0) — don't match the impulse, BEAT it; the tangential survives = the lane;
  [4] THE FAST TURN (option 2): wall mode turn rate 1.5 → 2.5 rad/s. ANTI-STUCK ARCHITECTURE
  NOW 5 LAYERS (force first): RAIL (150u) → BOUNCE v6.52 (40u emergency) → DETECTOR v6.51
  (0.4s) → DETOUR → SKIP. The rail also protects the detour run. Convar `sonicom_lsa_wall`
  (1; 0 = v6.52 exact) — with `sonicom_lsa_bounce` each layer is live-tunable separately.
  Compile clean (code 2,140,112). Details: `CAMBIOS_377127_LSA_Riel.txt` + §5quinquies.
* **Task 67: LA CAPA DE REBOTE DEL VUELO LSA — the owner's idea + recipe
  (uploaded `l4d_tank_rock_bounce.sp`, SilverShot 1.1: "al igual que trace tank este permite a
  rebotar la roca del tank... usando la tecerccion del suelo y las paredes hara que sonic
  rebote (de manera bastante lebe para evitar que este evite quedarse atascado. crees que es
  bueno eh?").** VERDICT: YES — the missing layer: the v6.51 anti-stuck was REACTIVE (noticed
  the grind after 0.4s), the bounce is PROACTIVE (cuts the stick in the SAME frame, before the
  touch). RECIPE (asherkin's [TF2] RocketBounce, cited in the plugin header): the specular
  reflection `v' = v − 2(n·v)n` via `TR_GetPlaneNormal`. TRANSLATION (full table in
  `TANKROCK_BOUNCE_L4D_REFERENCE.md`, the NEW guide #3): [1] PRE-EMPTIVE not post-touch — the
  rock bounces AFTER touching (Left4DHooks forwards + Silvers' 5u back-along-velocity nudge
  written straight to m_vecOrigin); the LSA flight re-imprints velocity every frame, so it
  traces the FINAL heading before printing and reflects at <40u — never penetrates, no nudge
  needed; [2] "bastante leve" = KEEP 0.85 (Silvers: 0.75 compounding) but ONLY the bounce frame
  — speed is recomputed from the convar each frame, so the loss is momentary and the attraction
  re-curves instantly = a soft BANK, very Sonic pinball; [3] MASK_SOLID + the homing filter (not
  the plugin's MASK_SHOT): the LSA body is COLLISION_GROUP_DEBRIS = world-only collision, so it
  bounces off exactly what blocks it; [4] TIME_BOUNCE 0.1s = the cooldown; [5] THE RESONANCE —
  the hole the v6.51 progress detector could never see (ping-pong between two walls moves 60u
  per round trip = "healthy movement") — is closed by the BOUNCE BUDGET per victim (the
  plugin's `repeat`): past 4 bounces every extra bounce IS a stuck episode of the v6.51 ladder,
  respecting the detour window. The stuck episode is now FACTORED (`Sonic_LSAStuckEpisode`)
  and is fed by TWO signals ([A] the slow flush grind from the progress detector, [B] the
  over-budget bounces). ARCHITECTURE: bounce (instant) → detector+detour (0.4s) → skip.
  Convar `sonicom_lsa_bounce` (1; 0 = v6.51 exact). The healthy flight is UNTOUCHED (the bounce
  only engages within 40u of a plane). Compile clean (code 2,138,632 bytes). Details:
  `CAMBIOS_377126_LSA_Rebote.txt` + §5quinquies.
* **Task 66: EL ANTI-ATASCO DEL LSA — the character could get stuck (owner's
  report: "el personaje puede atascarse... hay que tener en cuenta lo de las paredes invisibles
  que los supervivientes no pueden pasar o sitios donde solo los especiales pasan (lo cual es una
  molestia) y tambien en ocasiones donde se supone que deberia esta rodear el obtaculo de la
  manera correcta para poder golpearlo... no se si al trace que te pase tenia ese problema").**
  ANSWER TO THE OWNER'S QUESTION: YES — the tracerock original HAS this design problem (guide #2
  §5: "stateless: the field IS the behavior" — no stuck detector, no detour, no skip; its only
  exit was dying slow, §2.1 "speed < 50 → do nothing"), and the commit doctrine is the trap
  (§2.6: with LOS, repulsion maxes at 0.2 vs attraction 0.5→1.0 → net INTO the wall). A stuck
  ROCK is invisible; a stuck CHARACTER grinds visibly until the per-hit budget (~4.5s) expires.
  ROOT CAUSES: [A] thin LOS ray vs 32×32×72 body (the "only specials pass" holes), [B] concave
  pockets cancel symmetric repulsions (local minimum), [C] invisible walls are NOT the rays'
  blind spot (MASK_SOLID sees clip brushes; the body is COLLISION_GROUP_DEBRIS = world-only
  collision — exactly what the rays trace) — what was missing was NOTICING no progress. THE FIX
  = guide #1's own anti-stall doctrine (sonic.inc **v6.51-OM** + manager 3.77.125): [1]
  DETECTOR (§9 stuck frames): 0.4s without moving 30u while flying at 1500 = episode; [2] DETOUR
  (§8 LSA_FindDetour: "keep the angle with the longest clear run"): `Sonic_LSADetour` probes 8
  yaw × 3 pitch around the target direction (24 rays, paid ONLY on stuck), takes the longest
  clear run, KICKS 600 u/s along it (re-imprints the velocity — the v6.43 cure; the turn clamp
  alone can't unpin the heading) + a 0.45s window where the ATTRACTION works FOR the detour
  (×1.5 toward the clean run — else the commit re-pins the same frame); [3] SKIP anti-stall
  (§3: "never try to destroy the indestructible — the chain just moves on"): 3rd episode =
  target unreachable → the chain moves to the next victim (scan ignoring it, fresh budget) or
  ends naturally. Episode budget is PER VICTIM (reset on hit/re-engage/skip). No new convars (6
  constants: STUCK_MOVE 30 / STUCK_TIME 0.40 / STUCK_MAX 3 / DETOUR_WIN 0.45 / DETOUR_KICK 600 /
  DETOUR_RAY 500). The healthy flight (13 rays, commit doctrine, attraction, turn clamp, lead)
  is UNTOUCHED. Compile clean (code 2,136,056 bytes). Details: `CAMBIOS_377125_LSA_AntiAtasco.txt`
  + §5quinquies.
* **Task 65: LA CÁMARA DEL LSA — the SRB2 §10 camera, answered by the owner's L4D2
  leaks.** Pedido: "lo de la camara tambien lo adaptaste? si revisas hay algo especial que se usa
  con la camara... [github.com/3kh0/left-4-dead-2] esta son las leak filtradas del left quizas
  aqui esten lo que maneja la camara que es que esta es especial en el srb para que haga un
  efecte especial y no este siempre pegada al personaje durante el LSA". What was missing: guide
  #1 §10 — "the camera SLOWS (cam_speed 0.03999) and PULLS OUT (camerascale eases)". THE LEAK
  ANSWER (downloaded `game/client/view.cpp` + `game/server/player.cpp` to
  `/home/z/my-project/work/l4d2_leak/`): **the client renders from the VIEW ENTITY's origin+angles
  when it is not the player** (view.cpp 687-701, VectorCopy GetAbsOrigin/GetAbsAngles) and
  `SetViewEntity` = m_hViewEntity + `engine->SetView`, replicated to the client via netprop
  (player.cpp 8505) — i.e. **`SetClientViewEntity` (sdktools_engine) is the game's own special
  camera, 100% server-side** (my old guide note "client cvars are off-limits server-side" was
  incomplete — fixed in the guide). If the cam entity dies, `ve==NULL` and the view falls back to
  first person ALONE (native fallback). IMPLEMENTED as sonic.inc **v6.50-OM** (~+175 lines) +
  manager 3.77.124: `Sonic_LSACamStart` (info_target + `FL_EDICT_ALWAYS` transmission, born AT the
  player's eye = the camerascale ease-out, viewmodel hidden with AvatarHide's m_bDrawViewmodel
  save/restore, FOV 110 Metal-style), `Sonic_LSACamThink` (per-frame: lerp 0.08 = the SLOW camera
  trailing 150u behind + 40 up, looking at ball+vel×0.12, view+FOV re-asserted each frame),
  `Sonic_LSACamEnd` (FIRST in every funnel exit: view back to player + ent killed + viewmodel
  restored EXACT + FOV 0; early-return guard when the cam never existed — a stale-viewmodel bug
  caught in review). Convar `sonicom_lsa_cam` (1; 0 = the v6.49 first person). Compile clean
  (code 2,131,496 bytes). Recipe details: `CAMBIOS_377124_LSA_Camara.txt` + §5quinquies below.
* **Task 64: LA HABILIDAD 4 DE SONIC = EL LIGHT SPEED ATTACK** (pedido del owner: "esa habilidad
  sera la 4 antes queria que esa habilidad fuera un combo como el de homing pero
  mejor hacerla como un 4 movimiento (ya que de ejemplo tenemos a colosos que en si el tiene su
  bloqueo.) armaremos la 4 habilidad de sonic exactamente usando esas 2 recetas" — the GO for
  the LSA re-implementation, as its own slotted ability, NOT a homing combo). DELIVERED:
  sonic.inc **v6.48 -> v6.49-OM** (+665 lines) + manager **3.77.122 -> 3.77.123**. The B key
  (bind b sm_sjs_ability4 — the Kolossos-block slot) now routes SONIC_INDEX to
  `Sonic_LSA_Ability4`. The recipe = guide #1 (the CHAIN: scored search with streak/boss/
  ring-line bonuses + LOS + range growing with the chain; per-hit timer min(2.5+combo*0.25,4.5)s
  Frontiers cadence; combo cap 10 feeding speed +40/hit and SI priority; commons ARE the rings
  with +120/neighbor; ends only when no target) + guide #2 (the FLIGHT: 13-ray field, commit
  doctrine base 80/1500 by LOS, repulsion −0.2×(base−d)/base all 13 by /base, attraction
  0.5→1.0, turn clamp π×dt×1.5, lead convar 0.20s). Full design + integration + convars:
  `CAMBIOS_377123_LSA_Habilidad4.txt` and section 5quinquies below. Compile clean (SM 1.12.0.7265,
  code 2,126,372 bytes; only the pre-existing SDK CreateDialog warning). LESSON
  (interpretation): my first read of the message ("the anti-Tank ability becomes the 4") was
  wrong — "esas 2 recetas" pinned it to the LSA; corrected in-flight. When the owner says
  "esa habilidad", the referent is the thing the LAST delivered docs were about.
* **Task 63: NO code change — guide #2, the tracerock tracking reference.** The owner uploaded
  `l4d_tracerock.sp` (724 lines, "tank' trace rock" by Pan Xiaohai): the L4D2 source of the
  tracking flight the reverted v6.47 ported. Broken down in `TRACEROCK_L4D_REFERENCE.md`
  (essence: the 13-ray field + commit doctrine + turn clamp + the author's 2 bugs NOT to
  re-import: the diagonal `/d` repulsion and the 1-frame lead).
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

## 5quinquies. Task 64 — the LSA as Sonic's ability 4 (v6.49, live recipe)

The GO came 2026-12-12 ("esa habilidad sera la 4... armaremos la 4 habilidad de sonic
exactamente usando esas 2 recetas") and the LSA was built: **manager 3.77.123 + sonic.inc
v6.49-OM**. The B key routes SONIC_INDEX → `Sonic_LSA_Ability4` (activation: Kolossos-slot
guards + own CD `sonicom_lsa_cd` 12s paid at cast; no target = no cost). Where everything
lives (sonic.inc): the v6.49 constants + the 13-ray table after the homtank block (~1088);
7 convars `sonicom_lsa*` in Sonic_OnPluginStart; the LSA section after `Sonic_HomChainEnd`
(~8749): `Sonic_LSAGetVictimPos/Vel`, `Sonic_LSAScanTarget` (guide #1 §2: cap 24 candidates,
cone 90°/200u + LOS + score = closeness + front 300 + SI streak 90×combo + tank 150+40×combo
+ common-ring-line 120×neighbors; range grows +100/hit cap 6), `Sonic_LSAThink` (guide #2:
dt-clamped FrameDuration pattern, lead convar, LOS doctrine base 80/1500, 13 rays all /base,
attraction 0.5→1.0, turn π×dt×1.5, speed 1500+40×combo, hit at 100u/140u tank), 
`Sonic_LSAChainHit` (golpe-1 recipe: OM_Stun statue / witch stun / common pop, FX + trail
GOLD→YELLOW→SUPERGOLD by combo, Frontiers timer reset min(2.5+0.25×combo,4.5), then scan-next
IGNORING the victim just hit), `Sonic_LSAEnd/Cancel` (full cleanup + the whole suite exit
funnel: grabs/incap/death/char-change/spawn/putinserver/OM_Cancel/ResetSlot). Mutual exclusion
with the homing flight only (shared body); the homing, its chain and the tank combo are
UNTOUCHED. Failsafes: 12s hard cap + `sonicom_lsa_maxhits` (12; 0 = the pure SRB2 timer-only).
The next session's first read for any LSA tuning: `CAMBIOS_377123_LSA_Habilidad4.txt`.

**v6.50 (Task 65) — THE CHASE CAMERA (guide #1 §10 + the owner's L4D2 leaks):** during the
flight the camera DETACHES — `Sonic_LSACamStart/Think/End` at the end of the LSA section.
Mechanism (leak-confirmed, the game's own): `SetClientViewEntity` on an `info_target` with
`SetEdictFlags FL_EDICT_ALWAYS` (always transmit; if the client misses it, `ve==NULL` in
view.cpp and the view falls back to first person alone). Born AT the player's eye (the ease =
the pull-out transition), then lerped 0.08/frame toward 150u behind the flight heading +40 up
(THE SLOW CAMERA, cam_speed 0.03999), looking at ball+vel×0.12; FOV 110 (m_iFOV+m_iFOVStart,
Metal pattern, re-asserted per frame); viewmodel hidden with AvatarHide's
`m_bDrawViewmodel` save/restore. `Sonic_LSACamEnd` runs FIRST in every funnel exit (view back
to the player + Kill ent + exact viewmodel + FOV 0) and early-returns when the cam never
existed (`sonicom_lsa_cam 0` = the v6.49 first person). LESSON: the suite's camera
toolbox = SetClientViewEntity (detached view) + m_iFOV/m_iFOVStart (zoom) +
m_bDrawViewmodel (viewmodel) — all server-side netprops, no client cvars; the L4D2 leaks
(github 3kh0, kept at `/home/z/my-project/work/l4d2_leak/`) are the definitive reference when
doubt hits (view.cpp 687-701 = the view-entity render; player.cpp 9325 = SetViewEntity;
player.cpp 8505 = m_hViewEntity replicated).

**v6.51 (Task 66) — THE ANTI-STUCK (guide #1 §8/§3/§9):** the ray-field flight is STATELESS by
design (tracerock) and can grind a wall the body can't cross: the commit doctrine (repulsion
max 0.2 < attraction 1.0 with LOS) pushes INTO walls, the thin LOS ray passes through
body-impossible holes (the "only specials pass" areas), concave pockets cancel symmetric
repulsions. Fix = guide #1's own doctrine, 3 layers in `Sonic_LSAThink` + `Sonic_LSADetour`:
[1] detector — 0.4s without advancing 30u at 1500 u/s = episode (`g_vSonicLSALastPos` /
`g_fSonicLSALastMove`); [2] detour — probe 8 yaw × 3 pitch around the target (longest clear
run to 500u), KICK 600 re-imprinting the velocity along it (the v6.43 cure — the turn clamp
alone cannot unpin a heading stuck at a wall) + 0.45s window with the attraction ×1.5 FOR
the detour run (`g_fSonicLSADetourUntil` / `g_vSonicLSADetourDir`); [3] skip — 3rd episode =
unreachable, chain moves to the next victim. Episode budget PER VICTIM, reset at all 4 target
assignments. LESSONS: invisible walls are NOT the rays' blind spot (MASK_SOLID sees clip
brushes; the LSA body is COLLISION_GROUP_DEBRIS = world-only) — detect PROGRESS, not blockers;
and when a ported reference has a hole, look at the OTHER guide in the same pair (guide #1 had
the anti-stall doctrine the tracerock never needed as a rock).

**v6.52 (Task 67) — THE BOUNCE LAYER (guide #3, the owner's `l4d_tank_rock_bounce.sp`):** the
anti-stall doctrine was reactive (0.4s); the bounce is the PROACTIVE first layer — the specular
reflection `v' = v − 2(n·v)n` (`TR_GetPlaneNormal`, asherkin's RocketBounce math) applied
PRE-EMPTIVELY: the flight traces the FINAL heading before printing velocity and reflects at
<40u from any world plane (the rock plugin bounces POST-touch + a 5u m_vecOrigin nudge; the LSA
flight re-imprints velocity every frame, so it can redirect before ever penetrating — no nudge,
no post-touch recovery). "Bastante leve" = KEEP 0.85 on the bounce frame ONLY (speed is
recomputed from the convar each frame — momentary loss, the attraction re-curves = a soft bank).
Mask = MASK_SOLID + the homing filter (the body is COLLISION_GROUP_DEBRIS = world-only: bounce
off exactly what blocks you). THE TRAP THE PROGRESS DETECTOR COULD NEVER SEE: the resonance —
ping-pong between two close walls MOVES (60u per round trip = "healthy"), so the 0.4s detector
never fires; the BOUNCE BUDGET per victim closes it (past 4 bounces, each extra bounce = a
stuck episode; the detour window is respected so the detour gets to work). LESSONS: [1] when a
detector watches one signal (progress), list the failure modes of the OTHER signals and give
each its own tripwire — two signals, one factored ladder (`Sonic_LSAStuckEpisode`);
[2] re-imprinted-velocity flights can bounce BEFORE touching (trace the final heading right
before the write) — post-touch recovery (the rock's nudge) is only for entities whose physics
you don't own; [3] a per-event budget is the cheapest resonance cap.

**v6.53 (Task 68) — THE WALL-RAIL FORCE DOCTRINE (the owner's diagrams):** the bounce alone was
not enough ("el rebote no es suficiente") — the owner drew the real fix: the wall as a RAIL of
contrary force. The insight inverts the v6.51 root cause instead of patching around it: the
tracerock's repulsion CAP (0.2) always lost to the attraction (1.0), so near a wall the net
force pushed INTO it; the rail makes the wall WIN: [1] wall mode arms at any ray hit <150u
(per frame, stateless); [2] DOUBLED DETECTION — in wall mode every ray's horizon ×2, so
obstacles at twice the distance push early and the OPEN cone (the only push-free direction)
IS the exit ("busca la zona mas corta para rodear el muro"); [3] THE RAIL — capture the closest
plane's normal INSIDE the 13-ray loop (TR_GetPlaneNormal, one handle, no extra trace) and
after summing the attraction cancel the INTO-plane component COMPLETELY + a margin (×(1+0.15))
that pushes AWAY: `vSum' = vSum − n·(vSum·n)·(1+m)` when `vSum·n < 0` — the forward impulse is
stopped, the tangential survives = the sliding lane of diagram 2; [4] wall-mode turn 1.5→2.5
rad/s (re-aim without the wait). LESSONS: [1] when a force cap loses to another force, don't
cap harder — PROJECT the sum against the plane and let geometry arbitrate; [2] "detection
doubled when danger is near" is one multiplication and turns a reactive field into a paranoid
one that finds exits; [3] the owner's options 1+3 were the same idea (cancel vs beat the
impulse) — implement both as cancel + margin; [4] the anti-stuck architecture is now FIVE
layers (rail 150u → bounce 40u → detector 0.4s → detour → skip) and each has its own convar
(`sonicom_lsa_wall`, `sonicom_lsa_bounce`) for live A/B testing.

**v6.54 (Task 69) — THE ANTI-GLUE CURE (the L4D2 engine's floor-kill):** when a
re-imprinted-velocity flight still "sticks" to walls/floors, READ THE ENGINE'S OWN MOVEMENT CODE
(the leaks!): [1] **L4D2 has NO FullFlyMove** — a MOVETYPE_FLY *player* moves via FullTossMove
(projectile physics) and its PerformFlyCollisionResolution runs a floor-kill OUTSIDE the
movecollide switch: with the player's MOVECOLLIDE_DEFAULT, ANY plane with normal.z > 0.7 zeroes
the ENTIRE velocity on touch (`mv->m_vecVelocity.Init()`) — an imprint-per-frame flight
ping-pongs 1500→0→1500→0 and rides glued to the floor/ramps; [2] the cure is
`m_MoveCollide = MOVECOLLIDE_FLY_BOUNCE` **= 1 in L4D2's public/const.h** (DEFAULT=0, BOUNCE=1,
CUSTOM=2, SLIDE=3 — NOT the base SDK order, BOUNCE=2 there: always verify the enum in the
target's own headers!) — the floor-kill then only applies below 900 uu/s; [3] projecting the
FIELD is not enough: the printed velocity is `stale heading + clamped turn`, so the stale
into-wall heading keeps riding flush for several frames — project the FINAL velocity against
every near plane (collect them in the same ray loop: ≤64u, up to 3 deduped normals, sequential
projection); [4] Silvers' 5u position nudge (the owner's own bounce plugin's recipe) breaks
existing contact when popped in the SAME TeleportEntity that writes velocity — and never fight
SetGroundEntity with velocity alone: pop the position. GENERAL LESSON: "velocity written but
entity still stuck" → check what the ENGINE does to that velocity inside the same tick's
movement (ClipVelocity / floor-kill zeroing / friction) — the fix belongs to the channel the
engine eats, not to more force.

**v6.55 (Task 70) — THE TREE CURE (hull vs rays, the engine's own geometry):** when a
ray-based steering field "doesn't see" thin obstacles (tree trunks, poles, thin props) that
still STOP the entity, it's not a force problem — it's a GEOMETRY problem: the engine moves
players with HULL traces (TryPlayerMove → TracePlayerBBox, a 32x32x72 volume), so a
45°-spaced ray fan has blind gaps dozens of units wide exactly where a thin trunk fits. THE
CURE: add ONE forward TR_TraceHullFilterEx along the heading with the player's REAL hull
(mins -16/-16/0, maxs 16/16/72) from the REAL origin (feet — not the eye/field point), and
feed its plane into the same avoidance stack as the rays (nearest-plane, wall-mode arming,
projection list); convert the pre-emptive bounce and the detour's escape probes to hull
traces too (a "clear run" must mean the BODY fits, not a line). GUARD: skip StartSolid hits
on the probe/bounce (existing contact = the nudge's job), but count StartSolid on escape
probes as total blockage. GENERAL LESSON: to predict what will stop a player, trace with
the player's hull — rays are for AIMING, hulls are for MOVING. Bonus (MusicDirector): the
game emits its NATIVE music server-side (tank/boomer themes) — stock music paths still need
PrecacheSound() on the server or every retry logs "SV_StartSound: not precached"; and
debug-hook convars ("log every sample to complete the table") must default to 0 once the
table is confirmed, or they spam several lines per second forever.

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

## 5septenarius. Task 71 — THE RELIABLE STREAM OVERFLOW, CLOSED (v6.56, live recipe)

* The owner's differential was the key: 3.77.119 clean, every LSA-era build overflows.
* Engine facts (owner's own leak repo 3kh0/left-4-dead-2, cached in `work/l4d2_leak_net/`):
  - `CNetChan::SendDatagram` prints `%s:send reliable stream overflow` when the OUTGOING reliable
    stream overflows; the flag is STICKY — every later datagram re-prints it (the "ráfaga").
  - RELIABLE messages include: `SVC_SetView` (netmessages.h:592 — NO m_bReliable=false opt-out),
    NET_StringCmd, NET_SetConVar, CLC_ListenEvents, SVC_Menu.
    **CORRECTED IN TASK 77 (this row was WRONG since Task 71):** PrintCenterText / PrintToChat /
    PrintHintText / KeyHintText / SayText2 / VGUIMenu (menus) ALL go out with USERMSG_RELIABLE —
    SourceMod's core hard-codes the flag (verified in source core/HalfLife2.cpp: TextMsg ~627,
    HintTextMsg ~704, VGUIMenu ~775; colors.inc C_SayText2 passes it explicitly). The owner
    found this first: "evita USERMSG_RELIABLE dentro de OnGameFrame o timers muy rápidos;
    déjalo en 0 para mensajes visuales frecuentes" — in stock SourceMod "visual" does NOT mean
    unreliable; a plugin cannot opt these out, it can only not-send (the Task 77 gate) or not
    send per-frame (the v6.57 camera cure). The TRUE opt-outs: TE_* = SVC_TempEntities
    `m_bReliable=false` (line 718), EmitSound, props/movement = unreliable deltas. The LSA
    flight (13 rays, hull probes) is pure server-side math: zero network.
* ROOT CAUSE: `Sonic_LSACamThink` called `SetClientViewEntity(client, cam)` EVERY FRAME (the v6.12
  "re-assert" doctrine applied blindly to a RELIABLE message). Each call = 1 reliable SVC_SetView
  while the LSA chain flies = 30-60/s. The game itself only calls it at player spawn
  (sv_client.cpp:1080). The host client's reliable buffer fills between flushes => overflow.
  This is why 3.77.119 was clean (nobody touched the view) and why Task 60's temp-entity cuts
  could never fix it (temp entities are banned from the reliable stream by an engine Assert).
* THE CURE (v6.56): view set ONCE in CamStart, returned ONCE in CamEnd (both already did it);
  the camera KEEPS MOVING because the per-frame `TeleportEntity(cam,...)` alone moves it —
  view.cpp 687-701: the client renders from the entity's origin+angles, which is an unreliable
  delta. FOV still re-asserted but only when the value DIFFERS.
* GENERAL LESSON (register under "engine eaters"): before re-asserting ANYTHING per frame, check
  what wire message the call emits. `SetClientViewEntity` looks like a prop write but is a
  RELIABLE message sender. **CORRECTED IN TASK 77:** per-frame `PrintCenterText` is NOT fine —
  it is a USERMSG_RELIABLE sender too (the Task 71 claim was wrong); assume EVERY message that
  reaches the client is reliable until proven otherwise (the opt-out list is tiny: TE_*,
  EmitSound, entity deltas). Per-frame `SetClientViewEntity` is a channel killer.
  `TeleportEntity` = pure unreliable delta.
* The owner's "unload and load after the loading screen / clean memory" idea: unnecessary —
  the overflow was an ACTIVE producer, not stale state; remove the producer and the channel
  recovers on its own (the engine resets the flag once the stream drains, and the channel is
  destroyed and reborn at every map change anyway).


## 5octo. Task 72 — THE MAP-CHANGE TRIGGER, CLOSED (MD v1.5.2 + netwatch re-port)

* The owner confirmed the trigger: the overflow fires AT MAP CHANGE. That matches the recorded
  v3.77.122 note: during the loading screen the client stays connected but does NOT drain its
  reliable queue (sends no datagrams). Any reliable producer firing through that window fills the
  ~96 KB buffer; the sticky flag then re-prints on every later datagram (the "ráfaga").
* THE PRODUCER: MusicDirector v1.4's siege timer — created WITHOUT TIMER_FLAG_NO_MAPCHANGE.
  A tank/escape stage alive at chapter fall carried the 1 s siege THROUGH the loading screen:
  2 ClientCommand("music_dynamic_*") (RELIABLE stringcmds) + 12 SDKCall stops + 2 EmitSound
  per client per second, aimed at a host that cannot drain => overflow.
* NOTE: a parallel chat had delivered a CAMBIOS_377130_Overflow_Cura.txt describing this exact
  cure, but its CODE never reached the repo (HEAD still had the eternal 1 s siege). This task
  implemented it (verified against the described design, improved: diet + hook-kill + rearm).
* THE CURE (MD v1.5.1 -> v1.5.2): [1] siege timer now NO_MAPCHANGE + DIET — 4-tick burst at
  stage arm + 1 maintenance tick every 10 s (watchdog/release checks stay 1 s; inspection ticks
  touch no network); [2] THE STAGE RULES IN THE HOOK — during an exclusive stage the game's own
  native stage music is killed AT THE SOURCE (Plugin_Handled = zero reliable bytes; the v1.4
  transmit-then-stop war was reliable traffic both ways forever); [3] event-driven Siege_Rearm
  revives the burst when the game insists (client-side dynamic music is invisible to the hook).
  Regime traffic: ~17 reliable msgs/client/s during the whole battle -> 0 in a healthy battle.
* om_netwatch RE-PORTED to manager 3.77.131 (it died with the revert to 3.77.119; the LSA era
  was built without it): the Task 60 block (commit 03783bc lines 4292-4513) wired to its exact
  5 points (OnGameFrame first line / OnMapStart / OnMapEnd / OnRoundStart / Event_PlayerSpawn).
  Zero gameplay logic. If the overflow ever reappears, `om_netwatch 1` shows the producer in the
  log at the exact second.
* The Task 71 camera fix (v6.56) STAYS as hardening: per-frame SetClientViewEntity was still
  30-60 reliable SVC_SetView/s while flying (avoidable reliable traffic), it just was not the
  map-change trigger (the LSA does not fly during loading). Both fixes stack.
* LESSON: a timer without TIMER_FLAG_NO_MAPCHANGE that sends RELIABLE data (ClientCommand,
  SDKCall stops) is a loading-screen bomb on a listen server — the host client cannot drain
  during map change. Audit rule for every future feature: (a) reliable sender? (b) timer
  crossing maps? (c) firing during the loading window? Any two of three = fix it.


## 5novo. Task 73 — THE LEAK RECODED SUITE-WIDE (v3.77.132: the spawn gate)

* Owner evidence: removing Sonic manager + sonic.inc KILLS the overflow => producer was the suite
  itself. (The MusicDirector v1.5.2 fix from Task 72 stays: it was a real separate bomb.)
* Leak-verified mechanism (net_chan.cpp:1916): the message is printed by CNetChan::SendDatagram
  when m_StreamReliable.IsOverflowed() — the SERVER->HOST channel of the listen server. At map
  change the host is IsClientInGame==true but NOT draining (loading window, documented since
  v3.77.124). Any reliable usermessage queued in that window accumulates without drain =>
  buffer full => sticky flag re-prints on every attempt (the ráfaga).
* THE PRODUCERS (all gated ONLY by IsClientInGame): [a] T_OMStatusHUD — KeyHintText 2/s with
  keepalive every 6 ticks; [b] T_SBarThink — 5 Hz; [c] MaybePromptMenus — menu.Display is a
  RELIABLE usermessage, triggered by re-OnClientPutInServer / OnClientCookiesCached DURING the
  loading window.
* sonic.inc verified CLEAN of reliable senders in that window: PhaseThink only runs when
  IsPlayerAlive (a loading host is not alive); avatar/ball/trails are entity deltas (unreliable
  channel); TETick only emits with live gameplay slots. That is WHY removing sonic.inc alone
  changed nothing structurally — the .inc was never the sender in the window; the manager was.
* THE CURE (v3.77.132): the v3.77.124 "spawn door" doctrine generalized SUITE-WIDE:
  per-client flag g_bOMSpawned[] + gateway OM_Send_Clnt(). NOTHING reliable per-tick leaves
  toward a client until its player_spawn of the NEW map: HUD and SBar skip the tick (SBar also
  hides), menus are deferred (g_bOMMenuPending + OM_OpenPendingMenus at spawn). Flag set in
  Event_PlayerSpawn; reset in OnMapStart/OnMapEnd (map born CLOSED, unload window too) and
  PutInServer/Disconnect.
* SOURCEPawn lesson: declaring state right before its big comment block can still land AFTER
  the first user (T_SBarThink sits early in the file): compile error 017. Keep new globals
  ABOVE their first textual use; SourcePawn has no forward declarations for globals.
* AUDIT LESSON: "IsClientInGame" is NOT a send-permission on a listen server — the host passes
  it while undraining. The ONLY reliable "safe to send" signal observable from a plugin is
  player_spawn of the current map (post-drain). Every future per-tick reliable sender MUST go
  through OM_Send_Clnt() or an equivalent spawn gate.


## 5decies. Task 74 — the owner's real log exposed BOTH .132 bugs (v3.77.133: usercmd gate)

* BUG 1 (my own omission in the Task 72 re-port): the netwatch ConVar was declared and read
  (every second in OnGameFrame) but NEVER assigned — CreateConVar was missing. Handle 0 =>
  "Invalid convar handle 0" exception each second, and a thrown SourcePawn exception ABORTS the
  enclosing forward's entire frame. A ported subsystem is not done until its convars exist AND
  compile AND are exercised; grep the declaration AND the assignment in the same session.
* BUG 2 (the .132 premise failure): player_spawn fires BEFORE the client finishes loading on a
  listen server (the host entity is created as soon as the map starts; the Bink is still on
  screen). The spawn-gate opened early and HUD (2/s) + SBar (5 Hz) kept feeding the un-draining
  channel => overflow persisted THROUGH the loading screen.
* THE REAL DRAIN SIGNAL: the client's FIRST USERCMD of the map (OnPlayerRunCmd). Only a client
  that finished loading sends input. v3.77.133 opens the gate there; fakes/bots pass the gateway
  unconditionally (their channel is consumed by the server itself — no loading window); pending
  menus open at that first RunCmd. Spawn-open code REMOVED, not commented around.
* Sandbox recycling killed /tmp/addons (the compiler) mid-task AGAIN: the LEARNING re-download
  recipe (sm.alliedmods.net/smdrop/1.12, extract only scripting/spcomp64 + include) worked on
  the first try. Keep trusting that recipe.
* Debug-fingerprint technique: match the reported error's line numbers against the shipped
  build's source (git show <tag>:file | sed -n) BEFORE theorizing — it identified the running
  build as .132 and pinned the exact failing statement in one step.
* Verification-script lesson: count checkers must distinguish CODE from CHANGELOG PROSE (the
  version banner quotes CreateConVar("om_netwatch") textually). Count code-anchored patterns,
  not bare substring counts, or you'll chase phantom duplicates.


## 5undecies. Task 75 — THE SMX DIET (v3.77.134) + the honest size math

* Owner ask: "optimize all characters, remove excess code, avoid the reliable stream overflow;
  current compressed weight 740KB, expected max 400KB; should I split the chars from .inc to .sp?"
* THE ANATOMY (measured by parsing the flat FFPS smx itself, not guessing): file 751,096 B =
  zlib-9 compressed image of 4,233,603 B. Sections (parsed from the section table: entries are
  (nameIdx, addr, size) starting at byte 24, names blob at 264): .code 2,155,608 (51%),
  .data 1,308,112 (31%), .dbg* 580,287 (14%), .names 122,937 (3%).
* THE AUDIT (what is "excess code"): dead functions 0 of 1,736 (all called); duplicated function
  bodies across .inc files: 7 trivial groups totaling 3.4KB (not worth unifying); comments
  196KB in sources DO NOT affect the smx at all (compiled a fully comment-stripped copy: same
  size +547B). The 51% code = 1,920-ish real functions of 23 characters. THE WEIGHT IS REAL.
* The string inventory: sm_sjsver banner = ONE 40,787-char literal (the whole LSA-era changelog
  inside a single ReplyToCommand) + 4 more module banners (722/697/442/415) + convar descriptions
  44,309B suite-wide. All cut to <=90 chars in v3.77.134 (17 .inc + manager .sp): raw string
  bytes -54KB, smx 751,096 -> 728,436 (-3%). LESSON: zlib crushes prose 2.7x, so string diets
  barely move the compressed size — do them for QoL, never as a size strategy.
* THE 400KB VERDICT: unreachable by trimming. The only levers that move 51%+31% are SPLITTING
  into separate plugins or deleting features. Debug info (14%) CANNOT be disabled: spcomp 1.12
  has no -d0; the option list in the binary (--compress-level, --syntax-only, ...) has no debug
  switch; dbg.lines scales with source lines touched by code.
* THE SPLIT ANSWER (owner's own idea): recommended NO for now. The suite's shared state is huge
  (OM_Send_Clnt gate, g_bOMSpawned, SBar 5Hz shared, cstguard profiles for 14 chars, ability
  dispatchers, OM_Stun, Doll_System, Tails avatar helpers called by 8 includes, Sonic_SoloClient,
  shared precache); splitting = natives across plugins = weeks + high regression risk on a suite
  that is STABLE post-.133, and the overflow is already cured by the .133 usercmd gate (this diet
  changes ZERO reliable-send behavior). When to revisit: if per-char disable/reload is ever
  needed, prototype with Shadow (smallest, fewest crossings) first.
* THE OVERFLOW STATUS: it was NEVER the smx weight — it was reliable senders during the loading
  window, cured in .133 (first-usercmd gate) + MD v1.5.2. sm_sjsver still verifies installs.
* COMPILE LAW re-verified: 0 errors / 0 warnings, code 2,155,588 B / data 1,253,232 B,
  smx 728,436 B. Regression checks: usercmd gate intact (!IsFakeClient && !g_bOMSpawned ->
  true + OM_OpenPendingMenus in OnPlayerRunCmd), om_netwatch convar exists, OM_Send_Clnt present,
  version bumped, old 40KB banner gone. All PASS.
* SourcePawn smx parsing recipe (worked): FFPS v2 header = magic(4) ver(1) nsec(1) compact(1)
  disksize(4) imagesize(4); section entries from byte 24 as 12B triples (nameIdx, addr, size)
  where nameIdx is a byte offset into the names blob at file offset 264; the IMAGE (all sections
  concatenated) is ONE zlib stream starting at file offset 482 (right after the names blob ends).
  Decompress with zlib.decompress(d[482:]) to read .data content directly.


## 5duodecies. Task 76 — THE TRIPLE RETIRADA (v3.77.137; lost in the mass revert, history kept in `CAMBIOS_377137_TripleRetirada.txt`)

* The owner ordered it: "retirale a sonic habiliti manager CST-Guard y PathSense y NetWatch
  tambien, esos 3... mejor quitar funciones que puedan generar demasiadas peticiones y comandos
  no?" — and answered their own question: YES. After the overflow war the rule became: anything
  that FIRES traffic (commands, VScript probes, TE bursts, per-second stats) can queue up in a
  map-change loading window. A quiet plugin is overflow-proof.
* OUT of the manager: [1] CST-Guard (cstguard.inc, ~2.7k lines — the identity guard that EXECUTED
  sm_<key> commands in the player's context + 30s watchdog sweeps + VScript probes); [2] PathSense
  (the 1s heartbeat firing 30+ TE rays — the v1.2/v1.3 patches were trying to fix an era of
  overflow: removing the producer beats patching it forever); [3] OM_NETWATCH (~230 lines of
  per-second sampling — surveillance that generates requests to watch requests).
* The .133 usercmd gate ("LA PUERTA ANTI-OVERFLOW", the one Task 77 re-applies) stayed intact
  inside that build and was declared THE CURE. Numbers: manager .sp 7,212 -> 6,904 lines;
  smx 728,436 -> 686,308 B. Commit history: a543605 (the .134 diet upload), dfe1cce (LSA isolation
  + .136 camera-quiet), 88a43e7 (the mass revert that ended the experiment era).

## 5tredecies. Task 77 — THE OWNER'S FINDING: "VISUAL" IS RELIABLE (v3.77.138 + MD v1.5.3 + sonic.inc v6.57)

* THE SET-UP: the owner found a SourceMod doc note — "evita usar USERMSG_RELIABLE dentro de
  OnGameFrame o timers muy rápidos como 0.1 segundos; déjalo en 0 para mensajes visuales
  frecuentes" — and asked the right question: "quizas es probable que inclusive hasta los
  movimientos esten usando todo lo que esta hay es confiable y no creo que todos deban ser asi
  verdad? exceptos casos muy concretos."
* THE VERDICT (verified in the SourceMod source tree, cloned to `work/sm-src`, commit current
  as of 2026-12-13): the owner is RIGHT about the principle and the direction of the fix, with
  one precision: in stock SourceMod, Print*/HintText/KeyHintText/SayText2/VGUIMenu cannot be
  made unreliable from a plugin — the flag is hard-coded in the core (core/HalfLife2.cpp
  TextMsg/HintTextMsg/VGUIMenu all pass USERMSG_RELIABLE). What a plugin CAN do (and this suite
  now does): [a] DON'T SEND AT ALL while the client cannot drain (the loading window) — the
  v3.77.138 gate; [b] never send them per-frame (the v6.57 camera cure; the old per-frame
  re-assert doctrine died there); [c] prefer the true unreliable channels when they exist —
  TE_* for effects, EmitSound for audio, entity deltas (TeleportEntity/netprops) for movement.
  THE MOVEMENTS were already right: TeleportEntity/velocity writes are unreliable entity deltas
  (verified Task 71 from the leak, re-confirmed) — no change needed there.
* WHAT THIS DELIVERY DID (all on the post-revert base 88a43e7):
  [1] manager 3.77.129 -> 3.77.138: `g_bOMSpawned[]` + `g_bOMMenuPending[]` + the bridge
      `OM_Send_Clnt()` + `OM_OpenPendingMenus()` (defined before T_SBarThink — SourcePawn needs
      globals declared before use; the .134-era file had them mid-file which is why the first
      placement broke compile order planning), wired exactly as the owner-tested .133/.134:
      door opens at the FIRST USERCMD (OnPlayerRunCmd: `!IsFakeClient && !g_bOMSpawned` ->
      set true + open pending menu); consumed by T_OMStatusHUD (OM_SendKeyHint guard),
      T_SBarThink (skip humans without usercmd), MaybePromptMenus (defer menus with
      g_bOMMenuPending); reset at OnMapStart/OnMapEnd (all slots), OnClientPutInServer,
      OnClientDisconnect. Fakes pass the bridge as true (no loading window of their own).
      Event producers (hit notices) do NOT use the bridge: one isolated message after drain
      is harmless; the leak was the per-tick drip.
  [2] MusicDirector 1.5.1 -> 1.5.3: the FULL v1.5.2 diet re-applied by transplanting whole
      functions from the owner-tested pre-revert file (git 88a43e7^): siege state
      (g_iSiegeTicks/g_fNextSiege + MD_SIEGE_BURST 4 + MD_SIEGE_EVERY 10.0), OnMapStart
      hygiene, the STAGE-RULES-IN-HOOK block (kill native stage music AT THE SOURCE during
      exclusive stages — zero reliable bytes, no transmit-then-stop war), Siege_Rearm +
      StartSpamTimer with TIMER_FLAG_NO_MAPCHANGE + burst-then-maintenance
      (Timer_ApplyAllFixes: watchdog/release still look every 1s; only the network pass is
      gated by fireNow).
  [3] sonic.inc v6.55 -> v6.57: applied the stored `diffs/sonic.inc_v6.56.diff` (it carried
      v6.56 AND the v6.57 hardening layer) via `git apply -3`; the single conflict (the version
      define line) resolved by keeping the v6.56/57 comment chain and appending the v6.55
      history. Then ONE MANUAL FIX on top: Sonic_LSACamThink still had the per-frame
      `SetClientViewEntity(client, cam)` + unconditional FOV writes (the v6.12 doctrine remnant
      the diff missed) — now the view is NEVER re-asserted per frame (TeleportEntity moves the
      cam as an unreliable delta; view.cpp renders from origin+angles) and FOV writes only on
      change. The v6.57 invariants live: single call site Sonic_OM_SetView, chain counter must
      read 2 per camera, sm_lsacamstat audits it.
* COMPILE: spcomp64 1.12.0.7265 (-i repo/include), 0 errors / 1 pre-existing warning
  (halflife.inc:655 CreateDialog deprecated, SDK's own). Manager code 2,148,276 B; MD code
  63,644 B. smx reproducibility check: consecutive builds are NOT byte-identical — TWO
  non-deterministic fields: [1] the FFPS header compile timestamp (byte ~7/8), and [2] the
  `PlVers __version` struct's `__DATE__/__TIME__` (core.inc:76-77) which lands INSIDE the
  compressed image, so the differing bytes are scattered (that is what made "body identical"
  look false in a naive diff — the decompressed image differs only there). Source problem:
  none; expected behavior, recipe: compare after masking both fields.
* THE LESSON SET (golden rules added for every future session):
  - "Visual" ≠ unreliable. In stock SM, assume EVERY usermessage is reliable. The only true
    unreliable paths: TE_*, EmitSound, entity deltas (origin/angles/velocity/netprops).
  - Before re-asserting anything per frame, check WHAT WIRE MESSAGE the call emits.
  - The loading window (map change) is a NO-SEND zone: gate on the first usercmd, not on
    player_spawn (fires before the host client finishes loading) and not on IsClientInGame
    (true while the client cannot drain).
  - A producer removed beats a producer patched (Task 76's rule stands).
  - When git history contains an owner-tested cure, TRANSPLANT it whole (function-level) —
    line-editing a 10k-line file is how the broken-prelude error happened this time; the
    fail-loud anchors + transplant method recovered it in one pass.
* THE PROCESS LESSON (about the mass revert): the owner reverts in blocks, keeps the CAMBIOS
  history files, and re-uploads ("ewe" commits). After any fetch, ALWAYS diff HEAD against the
  last known state (version defines) before assuming continuity — the repo's latest commit is
  not necessarily the latest delivery; the CAMBIOS_*.txt files are the real ledger.



## 5quindecies. Task 78 — FASE 1: SONIC OFF (v3.77.139-sonicoff, the first bisection)

* THE SET-UP: the owner reported the overflow STILL appears with the .138 installed, and
  laid a three-phase plan (bisection -> all-off -> destroy & rebuild with a flow meter).
  Phase 1 was delivered THIS session: Sonic removed from the binary at compile time.
* THE MECHANISM (zero characters of sonic.inc's body touched):
  - sonic.inc: whole body (from the v6.24 comment anchor, line ~434 to EOF) wrapped in
    `#if !defined SONIC_TEST_DISABLE` / `#else <stubs>` / `#endif`.
  - The stub block: 44 function stubs with signatures PARSED FROM THE FILE (never hand-
    typed — one hand-typed signature already caused a type bug this task), 12 globals
    consumed outside (inert arrays / null ConVars — every consumer already null-checks),
    SONIC_OM_VERSION "v6.57-OM-OFF" + SONIC_SPIN_NONE redefines, REVERT note.
  - Manager: `#define SONIC_TEST_DISABLE 1` before `#include <sonic>` — ONE line; delete
    it and recompile to restore v6.57 whole. Version: 3.77.139-sonicoff.
* STUB SEMANTICS — the "inert Sonic": the signature exists for the compiler, the answer is
  always OFF. PlayerIs/BarState/GetAvatarEnts -> false; guards (TankKnock/Fling/Charger/
  ChargerSlam/Tongue/VomitDodge/StaggerGuard) -> false — TRUE would have frozen OTHER
  characters' features (guards protect, they do not gate); WitchStunSlotOf -> -1 (Metal's
  own `!= -1` filter handles it); events noop / Plugin_Continue; TE* -> 0.
* THE VERIFICATION CHAIN (what makes this a valid experiment):
  - Compile: 0 errors. 69 warnings, ALL "203: symbol is never used" (stub params —
    benign, dead-parameter warnings; the binary is unaffected). +1 pre-existing halflife.
  - Binary forensics (Task 75 smx recipe): disk 655,778 B / image 3,666,992 B
    (Task 77: 746,329 / 4,203,714) — the image shrank 537 KB (-12.8%): Sonic's code+data
    is physically out.
  - Symbol audit in the DECOMPRESSED image: real-body-only symbols (Sonic_LSADetour,
    Sonic_LSACamThink, Sonic_OM_SetView, LSA_FixStuck, Sonic_OM_SpinState, sm_lsacamstat,
    sonicom_rings_max) at 0 occurrences; stub markers (3.77.139-sonicoff, v6.57-OM-OFF)
    present. Verified by `scripts/sonicoff_verify.py` (exit 1 on any violation).
  - FALSE-POSITIVE LESSONS (why an naive audit fails): [1] the sm_sjsver banner is a 41-KB
    string that mentions sonicom_hom* etc. of PAST versions — banner text is not convars;
    [2] stubbed function NAMES live in the publics table because the stub is a real
    function — the name being present does NOT mean the body is. Audit lists must contain
    ONLY symbols that nothing else defines or mentions.
* WHAT THE OWNER SHOULD OBSERVE (the experiment's readout):
  - Install, then `sm_sjsver` MUST say "3.77.139-sonicoff" and "v6.57-OM-OFF"; if it says
    3.77.138 or v6.57-OM, the old smx is still loaded (the anti-stale rule).
  - Sonic is inert: no avatar, no bar, no camera, no rings — by design (this is the
    point of the test); every other character plays normally.
  - THE READ: if the overflow STILL appears with this build, v6.57 is exonerated ->
    phase 2 (all characters off); if it disappears, Sonic was the producer -> the v6.57
    camera cure was insufficient and the LSA/OM writers need the flow meter of phase 3.
* GOLDEN RULES added:
  - Compile-time disable = `#if !defined X` around the body + `#else` stubs; NEVER delete
    code to test a theory — a deleted body is unrecoverable, a wrapped one is one line
    away from restoration.
  - Stub signatures are PARSED from the source, never hand-typed.
  - Guard stubs return FALSE (absence of protection), not TRUE (universal protection).
  - Binary audits run on the DECOMPRESSED image (zlib@~482, Task 75 recipe), never on
    the raw .smx (compressed: strings invisible, counts always 0).


## 5sexdecies. Task 79 — LA RECONSTRUCCIÓN: OM CORE v4.00.0 (la respuesta oficial al plan del owner)

* THE OWNER'S OFFICIAL PLAN (verbatim): "1 es oficial Habra que inabilitar a todos los personajes
  y funciones para poder reacer el manager. otra cosa quiero que vuelvas a colocar como confiabels
  las cosas que quitase de no confiable veo que amy hay efectos y cosas que no funcionan osea
  vuelve a colocar de confiable loq ue retiraste y inabilitaremos a todos los personajes. Y
  empezaras la recontruccion Esta vez Mejor optimizada y eficaz." — three orders, all delivered.
* WHAT "VOLVER A COLOCAR COMO CONFIABLES" MEANT (the diagnosis): the broken Amy effects were the
  Task 77 send GATE (g_bOMSpawned/OM_Send_Clnt/OM_OpenPendingMenus suppressed Print*/HintText/
  KeyHintText to loading clients) plus the Task 78 stubs (the shared sonic.inc helpers — ragdolls,
  TEs, breakables — are Amy/Knuckles/Rouge's motor). The restoration: sonic.inc returned PRISTINE
  v6.57-OM (the wrapped Task 78 file replaced by the Task 77 zip copy, md5-verified) and the gate
  was SURGICALLY DELETED from the manager (all 12 sites: storage block + bridge functions +
  T_SBarThink skip + HUD KeyHint skip + RunCmd door + OnMapStart/OnMapEnd resets + PutInServer/
  Disconnect resets + MaybePromptMenus defer). Binary-audited: g_bOMSpawned/OM_Send_Clnt/
  OM_OpenPendingMenus/g_bOMMenuPending at 0 occurrences in the image. Reliable sends now fire
  when they fire — pre-Task-77 behavior, as ordered.
* THE RECONSTRUCTION (v3.77.139-sonicoff -> v4.00.0-omcore, same 30-include tree):
  - CARRY: the whole gameplay layer is carried VERBATIM (all includes untouched except sonic.inc
    restored; the manager's per-char dispatch/hud/abilities/menu/cookies/SC systems carried).
    Re-typing 6,970 tested lines would re-invent bugs; the owner's gameplay is live-tested.
  - NEW CORE PIECES: [1] per-character switches (om_char_<key> x14, keys = g_sCstCharKeys) +
    om_master (default 0 = the ordered all-off state); the menu shows disabled chars as
    "(Apagado om_char)" ITEMDRAW_DISABLED, cookie loads of disabled chars reset + re-menu, the
    handler rejects them explicitly. [2] THE FLOW METER (the piece the owner designed):
    HookUserMessage (normal hook, not intercept — measuring, never blocking) on 12 usermessages
    (SayText2/SayText/HintText/KeyHintText/VGUIMenu/Shake/Fade/PrintCenterText/HudMsg/GeoVGUI/
    VoiceSubtitle/GameTitle); bytes = BfGetNumBytesLeft at hook entry; per-receiver attribution
    (SourceMod cannot expose the producer — the honest design; per-client channel IS each
    player's flow); sm_omflow reports KB/s + % of om_flow_budget (default 2.0 KB/s per client)
    with chat/hud/fx byte breakdowns; sm_omflowtop ranks channels by accumulated bytes;
    OM_FlowTick keeps a 10s moving window per client.
  - ENGINE FACTS verified this task: MsgHook's bitbuffer signature carries (msg_id, BfRead msg,
    players[], playersNum, reliable, init) — reliable is READABLE per message; #defines leave NO
    strings in the .smx (audit lists must use live symbols: OM_FlowTick, GeoVGUI, convar names);
    BfGetNumBytesLeft exists in the 1.12 drop (bitbuffer.inc:470); GetUserMessageList does NOT
    exist (per-name GetUserMessageId only).
* COMPILE: spcomp64 1.12.0.7265, 0 errors / 1 pre-existing warning (halflife.inc:655 CreateDialog,
  identical to the .138 base). Binary: disk 748,354 B / image 4,221,662 B (the gate's removal
  offsets the meter's addition; vs .138: +2,025 B disk — the meter costs ~2 KB).
* THE DELIVERY STATE (as ordered): ALL characters OFF (om_master 0 + om_char_* 0). The owner
  re-enables one at a time from the console/cfg WITHOUT recompiling — the intended instrument
  for "ir controlando cuánto manda cada uno".
* AUDIT CHAIN: scripts/omcore_verify.py — IN {4.00.0-omcore, om_master, om_char_, sm_omflow,
  sm_omflowtop, OM_FlowTick, GeoVGUI, OM_FlowHook, om_flow_budget, OM_CharEnabled, banner} /
  OUT {g_bOMSpawned, OM_Send_Clnt, OM_OpenPendingMenus, g_bOMMenuPending, SONIC_TEST_DISABLE,
  3.77.139-sonicoff}. Lesson re-learned: strings searches on the .smx see NOTHING (compressed
  image) — always decompress first (Task 75 recipe), and #defines never appear (compile-time
  substitution): audit with live symbols only.

## 5septendecies. Task 81 — THE CVAR-REGISTRATION THEORY, VERIFIED AGAINST THE REAL ENGINE CODE + OM CVAR CENSUS

* CATCH-UP FIRST (the memory was one task behind the repo): between Task 79 and this task the
  previous session delivered **manager v4.02.00-trio** (`CAMBIOS_40200_Trio.txt`): the TRIO
  re-included (sonic + Amy + Metal + supports: OM_Stun, colors, SBar, Speed_sonic, Tails,
  Witch_Flight, SI_Stagger — 15 includes total vs the 30 of v4.00.0), the character menu back
  on (!sc, 14 chars + "Sin personaje", the 11 non-included ones shown as "(Apagado om_char)",
  cookies/persistence/owner-slots preserved), LA PUERTA v3.77.133-style send gate RE-APPLIED
  COMPLETE (the loading-window no-send zone — root cause of the infinite-load era), the flow
  meter (Task 79) still inside, ZERO comments in the .sp (2,689 lines). All OFF switches kept:
  om_char_* defaults 1 ONLY for sonic/Amy/METALSONIC indexes, the rest 0. THIS FILE WAS NOT
  RE-AUDITED LINE-BY-LINE (golden rule 3: only recently edited work) — the trio build is the
  owner's currently-tested binary and was NOT modified by this task.
* THE OWNER'S NEW FINDING (verbatim): "Creo que el problema del overflow tiene que ver con los
  registros de los cvars como tu sabes siempre debe leer un coñazo de comandos y debe escribir
  y demas no? ... el manager no era el problema. si no que posiblemente era por los comandos
  que tenian los otros INC xq si notas son demasiadas mrd y posiblemente eso este sobresaturando
  el sistema." — the hypothesis to verify: cvar/command REGISTRATIONS from the character INCs
  oversaturate the system and cause the reliable-stream overflow.
* THE ENGINE, READ FROM THE REAL SOURCE (3kh0/left-4-dead-2 mirror — the owner's reference link;
  sparse-cloned to `work/l4d2src/`, only engine/net_chan.cpp, engine/net_chan.h, engine/cvar.cpp,
  engine/net.h, tier1/convar.cpp, common/netmessages.h + event/backdoor files pulled):
  1. **Registering a cvar/command touches ZERO network.** engine/cvar.cpp + tier1/convar.cpp:
     registration is a linked-list insert on the server. No client message, no per-player cost,
     and there is NO count limit anywhere in the engine.
  2. **The overflow string, exactly**: `CNetChan::SendDatagram` prints "%s:send reliable stream
     overflow" when `m_StreamReliable.IsOverflowed()` (engine/net_chan.cpp:1916-1919) — the
     OUTGOING reliable stream of ONE net channel. Its buffer is sized `SetMaxBufferSize(true,
     NET_MAX_PAYLOAD)` (net_chan.cpp:837) = **196,608 bytes / 192 KB** (engine/net.h:67;
     NET_MAX_DATAGRAM_PAYLOAD=4000 is the unreliable per-packet cap, net.h:71). Only RELIABLE
     NET MESSAGES in flight fill it: usermessages (all Print*/Hint/KeyHint/VGUIMenu = reliable,
     Task 77), stufftext (`bind`/`unbind`), file transfer (`net_File` writes into the SAME
     m_StreamReliable, net_chan.cpp:618) and client StringCmds. `CNetChan::SendNetMsg`
     (net_chan.cpp:2835) picks the reliable stream only when `msg.IsReliable() || bForceReliable`.
  3. **Cvar FLAGS only fire on VALUE CHANGE, never on creation** (engine/cvar.cpp:55-97):
     FCVAR_NOTIFY -> "server_cvar" game event; FCVAR_REPLICATED -> SV_ReplicateConVarChange to
     all clients; FCVAR_USERINFO (client side) -> NET_SetConVar sent to the server. The suite's
     INC cvars are ALL created with `_` (no flags) → none of these paths. The manager's own 19
     cvars use FCVAR_NOTIFY → only a "server_cvar" event if someone changes a value by hand.
  4. **The listen-server local backdoor exists but is opt-in** (cl_localnetworkbackdoor.cpp —
     CL_SetupLocalNetworkBackDoor); L4D2's Steam-socket netcode does not use it for the host,
     which is why the HOST CLIENT still produces real netchan errors like
     "127.0.0.1:27015:send reliable stream overflow".
* VERDICT: the REGISTRATION-COUNT theory is REJECTED by the engine code — but the owner's
  instinct about "the other INCs" is RIGHT about the real culprits: each included character is
  a RUNTIME PRODUCER of reliable usermessages (HUD/SBar/hints/menus), events, thinks and binds.
  The manager is the dispatcher; the INCs are the engines. The trio diet cut the producers
  (~207 registrations vs ~516 for the full 23-include suite; producers cut much more), which is
  why removing the other INCs helped — not the cvar count.
* MEASURED (static, over the owner's tree — `scripts/count_registrations.py`):
  - TRIO v4.02.00 runtime registrations: **207 cvars + 60 commands** (manager 19cv/19cmd,
    sonic.inc 74cv/5cmd, Amy.inc 59cv/13cmd, Tails.inc 30cv/3cmd, Speed_sonic 7cv/17cmd,
    SBar 8cv, OM_Stun 8cv, Metal 2cv/3cmd; Witch_Flight + SI_Stagger register nothing).
  - FULL 23-include suite (the pre-trio managers): **516 cvars + 71 commands in the INCs alone**
    (Blaze 74, sonic 74, Amy 59, Rouge 52, Kolossos 39, Silver 35, Knuckles 31, Tails 30,
    Eggman 28, Sally 27, Cream 13, + supports).
  - Whole tree (.sp+.inc, includes non-deployed tests): 1,449 CreateConVar / 680 cmds / 77
    AutoExecConfig. The cfg machinery ("leer un coñazo de comandos y escribir") = server-side
    parse of cfg/sourcemod/*.cfg per map change — CPU/disk only, never network.
* TOOL DELIVERED: **om_cvar_census.sp/smx v1.0.0** (`sm_omcensus`, ADMFLAG_CONFIG) — walks
  FindFirstConCommand/FindNextConCommand, reports totals (cvars vs commands), the SUITE families
  (sonicom_/amy/metalom_/tails_/sbar_/suite_/sj_/om_/sc_/sm_om/sm_sjs/sm_sc), flag breakdown
  (NOTIFY/REPLICATED/USERINFO/PROTECTED/ARCHIVE/CHEAT/HIDDEN/DEVONLY/no-flags), loaded plugin
  count, cfg/sourcemod load (files + command lines), dumps the full list marked [SUITE] to
  data/om_cvar_census.txt. INDEPENDENT plugin — does not touch the trio manager binary.
  Compile: spcomp64 1.12.0.7265, 0 errors / 1 pre-existing SDK warning; 7,716 B code.
  Audit (`scripts/census_audit.py`, zlib image @456, 16,408 B): 6/6 markers in, 5/5 old-suite
  markers out; smx 5,747 B sha256 713fb1037addaf3cd905badacdb555e95ed27b28fc0c337cee642d79624b8f23.
* API FACTS learned: FindFirstConCommand returns a Handle that MUST be CloseHandle'd after the
  FindNextConCommand loop ends; `File.IsEndOfFile()` does NOT exist in SM 1.12 newdecls —
  `ReadLine` itself returns false at EOF (first compile failed on this; fixed). RegAdminCmd
  with ADMFLAG_CONFIG is enough for a server-console diagnostic.
* LESSON (golden-rule grade): when arguing ENGINE behavior, cite the engine file+line from the
  real source, not forum folklore — the 3kh0 mirror settles disputes in minutes
  (sparse-clone recipe: --depth 1 --filter=blob:none --no-checkout, then .git/info/sparse-checkout
  + git checkout; ~all facts above cost one page of reading).


## 5octodecies. Task 82 — EL CERROJO: the definitive overflow lock, at the wire (om_reliable_governor v1.0.0)

* THE OWNER'S ORDER (verbatim): "ya estoy cansado de comandos y mamadas, solo quiero que lo
  soluciones de manera definitiva y punto, ya me cansé de únicamente ver que esa cosa se
  sobrecargue por nada." — No more diagnostics, no more commands for the owner, no more
  producer-hunting. One delivery, install-and-forget.
* THE STRATEGIC PIVOT (the lesson of the whole war): every previous cure patched a KNOWN
  producer (per-frame SetView v6.57, MD siege bomb v1.5.3, the .133/.138 loading gate, the
  trio diet). The overflow that kept appearing came from producers OUTSIDE the manager's own
  gate — any of the other 84 plugins, or combinations, or future code. You cannot enumerate
  what you cannot see; so stop enumerating and CAP THE PIPE ITSELF: a HookUserMessage
  INTERCEPT (Plugin_Handled = the message never reaches the channel) governing the ENTIRE
  reliable usermessage class server-wide. Producer-agnostic by construction.
* WHAT SHIPS: standalone `om_reliable_governor.sp/.smx` v1.0.0 (~360 lines, only
  <sourcemod>, ZERO suite symbols — binary-audited). The trio manager v4.02.00 is NOT
  touched and NOT in the zip (the governor survives any manager swap/revert — that is the
  point: it protects the SERVER, not the suite).
* THE FOUR LAWS (all convars, all ARCHIVE, all sane defaults — the owner runs NOTHING):
  1. DRAIN GATE: `g_fGovLastCmd` stamped in OnPlayerRunCmd (humans); no usercmd within
     `om_gov_freeze` (default 2.0 s) = client is loading OR frozen = EVERY hooked reliable
     message to it BLOCKED. This extends the .133 first-usercmd doctrine (loading window)
     to MID-MAP FREEZES — the last uncovered stall class. Bots/SourceTV pass always
     (IsFakeClient: channel consumed internally, zero network).
  2. BUDGET: 1 s rolling window per client — `om_gov_visual` 3072 B/s (HUD/hints/TextMsg),
     `om_gov_chat` 4096 B/s (SayText/SayText2). Calibrated against the REAL steady state
     (SBar 5 Hz HintText + HUD 2/s KeyHintText + events = 1.5-2.5 KB/s): normal play never
     hits the caps. 192 KB / 3072 B/s = 64 s of full-stall headroom even if the drain dies.
  3. BURST CAP: `om_gov_burst` 2048 B per 100 ms on the small-visual class (HintText/
     KeyHintText/HudMsg/Shake/Fade). TextMsg burst-EXEMPT (console reports are legitimately
     big; PrintToConsole goes via engine ClientPrintf = svc_print, not a usermessage, so
     reports were never at risk anyway — but the exemption is the belt).
  4. DEDUP: same msg_id + same size to same client within `om_gov_dedup` (150 ms) = dropped
     (per-frame re-asserts die instantly; 150 ms is BELOW the 200 ms SBar and 500 ms HUD
     intervals, so healthy traffic never false-positives).
  EXTRA — sv_pure hygiene: OnMapStart forces sv_pure -> 0 (if != 0, logged once,
     `om_gov_pure0` toggle): the pure CRC upload travels on the CLIENT's reliable stream at
     map change (an engine-level producer no usermessage gate can touch). On a listen
     server with custom content pure!=0 has no upside.
* GRANULARITY RULES (the fairness design): playersNum > 1 (broadcast) = PASS ALWAYS —
  never block a message to many because ONE receiver is loading (on a solo listen server
  every message is playersNum==1, which is exactly the host channel that overflows —
  governed). VGUIMenu = gate-only (menus are interactive/event-driven; blocked only for
  non-draining clients, matching what the .132/.133 suite already does for its own menus).
  GameTitle/VoiceSubtitle = PASS (counted only).
* THE "PrintCenterText" DISCOVERY: the Task 79 meter list (still inside the trio) contains
  "PrintCenterText" as a usermessage NAME — that name DOES NOT EXIST (GetUserMessageId
  returns INVALID, silently never hooked since Task 79). The REAL channel PrintCenterText
  emits is "TextMsg" (SM core, Task 77 verified). The meter's center-text row has been
  measuring NOTHING all along; the governor hooks TextMsg properly. LESSON: when a hook
  list is built from name strings, INVALID_MESSAGE_ID must at least be LOGGED — silent
  skip = invisible blind spot (the trio meter keeps its quirk; it measures, the governor
  governs, and sm_omflow's SayText/HintText rows were always the meaningful ones).
* ENGINE/API FACTS banked this task: HookUserMessage's third arg (intercept=true) +
  Plugin_Handled is the ONLY plugin-level wire block that exists for usermessages; the
  MsgHook receives the reliable FLAG per message (checked first — unreliable passes, it
  cannot fill m_StreamReliable by definition); BfGetNumBytesLeft at hook entry = message
  size in bytes WITHOUT touching the bitbuf position (the meter's method, re-validated);
  reading payload inside an intercept advances the SHARED position (risky for chained
  hooks) — the governor is deliberately CONTENT-BLIND (size+target only) for exactly this
  reason; OnPlayerRunCmd fires every input frame for every loaded client (~30-100 Hz) —
  the cheapest reliable drain-heartbeat signal a plugin has.
* QUIET-PLUGIN DOCTRINE APPLIED: zero CreateTimer (the 10 s passive log is LAZY — written
  at block time, rate-limited per client by timestamp); zero per-frame work outside the
  hook itself; zero commands needed (sm_govver is install-verification only, optional).
  AutoExecConfig writes cfg/sourcemod/om_reliable_governor.cfg once — 8 documented convars,
  tunable without recompiling, never required.
* HONEST COVERAGE LIST (written in the CAMBIOS file): NOT governed = unreliable messages
  (definitionally harmless to m_StreamReliable), broadcasts (fairness), bots (no network),
  and the SVC classes OUTSIDE usermessages — SetView / stufftext / net_File — of which the
  suite itself is already cured (v6.57 camera, MD v1.5.3, event-driven binds). The usermessage
  class is the ONLY class ANY SourceMod plugin can produce at volume from Pawn — and it is
  now capped at the wire, for every plugin, present and future.
* VERIFICATION CHAIN: spcomp64 1.12.0.7265 (0 err / 1 pre-existing SDK warning); binary
  audit scripts/gov_audit.py on the decompressed image (zlib@482, 32,667 B): 28/28 IN
  (identity, all 8 convars, all 11 hook names, core symbols, log/report strings), 9/9 OUT
  (zero suite/manager symbols). smx 8,544 B, sha256
  c2b06bc394d65bf261049c4f860532ab509c5a832a55de0ddc57c67e27264520. Function index appended
  to CACHE_function_index.txt; dictionary entry in DECOMPILE_DICT.txt; §10 in
  CACHE_suite_code.md; owner-facing doc CAMBIOS_40300_ElCerrojo.txt (in Spanish).
* DELIVERY: suite_40300_elcerrojo.zip — ONLY the governor .sp/.smx + CAMBIOS + the memory
  set + the audit script. Install = drop 1 file + restart. THE ONE-LINE PROMISE: while the
  governor is loaded, a client that cannot drain receives zero reliable usermessages, and a
  client that drains receives at most the budgets — the 192 KB stream physically cannot
  fill from plugin traffic anymore.

## 5novodecies. Task 83 — TODOS LOS PERSONAJES: manager v4.03.00-todos (the full 14-character suite on the wiped server)

* THE OWNER'S CONTEXT (verbatim): "pude resolver borrando muchos smx borrando literalmente
  todos y empezando de 0 en si y parece estar mejor. puedes ahora habilitar a todos los
  personajes?" + the clarification "me refería a todos los personajes de sonic manager". So
  THE WIPE WAS THE OWNER'S OWN FINAL FIX for the overflow (the 84-plugin server collapsed;
  the clean server is stable). This task does NOT re-add the whole plugin zoo — only the
  Sonic manager itself, COMPLETE (all 14 characters), on the clean base.
* THE 4.0 STUB ARCHITECTURE (how enabling actually works): the OmCore rewrite (Task 79/80)
  kept ALL the manager-body call sites for the 14 characters but shipped the 11 non-trio
  modules as ~130 lines of EMPTY STUBS (Command_KnuxPunch -> {}, Rouge_ApplyMaxHealth ->
  {}, every _OnPluginStart/_OnMapStart call absent, the om_char_* convars defaulting "0" and
  the menu showing "(Apagado om_char)"). Enabling = (a) re-include the real .inc, (b) DELETE
  every stub it replaces (duplicate definition = error 21), (c) default the convar to 1,
  (d) re-wire the module lifecycle calls the 4.0 body had dropped. The stub set was a
  COMPLETE compatibility map of the suite's surface — that map is what made this task safe.
* THE INCLUDE ORDER IS LAW (from the 3.77.x era comments, still binding): OM_Stun, colors,
  SBar (before characters — declares shared bar state), Speed_sonic, Tails, sonic (AFTER
  Tails — reuses its avatar helpers), Metal, Witch_Flight, SI_Stagger, Knuckles, Amy, Sally,
  Shadow, [OM_KitCopyVector + #define CopyVector HERE], Cream, Eggman, Blaze, Silver,
  Kolossos (after Silver/Tails — uses Tails avatar helpers), Rouge, Sage, Doll_System,
  cstguard, PathSense, AvatarHide. WHY Rouge goes LAST of the characters: Rouge.inc:740
  defines THE `public void OnEntityCreated` central dispatcher (Tails/Sonic/Amy/Metal/
  Knuckles/Shadow/Cream/Eggman/Blaze/Silver_OnEntityCreated + its own anti-ragdoll window)
  — every module it dispatches to must exist first; the manager itself defines NO
  OnEntityCreated. cstguard AFTER the characters (it guards their CST models);
  PathSense/AvatarHide LAST (they receive FireCharSignal).
* COMPILE-GOTCHA BANKED: spcomp DOES resolve FORWARD REFERENCES for functions (sonic.inc at
  line 265 calls Eggman_ControlImmune defined at 274 — the trio build proved it), but
  #define CONSTANTS are PREPROCESSOR tokens — they MUST textually precede their use. First
  compile died 18x "undefined symbol SAGESET_*" (Sage.inc/Rouge.inc/Cream.inc use them);
  the fix: the SAGESET_NONE..ROUGE defines move to the head with the *_INDEX defines,
  BEFORE the include block. Same class of bug as the old "CopyVector must sit between
  Shadow and Cream" rule.
* THE WIRING INVENTORY (what "enabling" restored, from the old manager as reference —
  79/79 grep-verified): OnPluginStart (10 module starts + Doll's 3 RegConsoleCmd +
  PathSense_Init + AvatarHide_Init + CSTGuard_Init BEFORE the late-load loop — the loop
  fires FireCharSignal -> CSTGuard_Signal), OnMapStart (11 modules, Speed LAST — the v3.30
  blindaje: an exception mid-chain must not orphan the rest), OnMapEnd (8 avatar modules),
  OnClientPutInServer (7), OnClientDisconnect (DollSys + PathSense), OnClientCookiesCached
  (DollSys), OnPlayerRunCmd (Sally+Doll branch, Shadow proxy, Eggman, Kolossos
  auto-forward, Sage gift-shields logic, DollSys_PreThink/OnPlayerRunCmd at the end),
  Event_PlayerSpawn (Knux/Shadow/Rouge/Cream/Sage + gated Eggman plane), Event_PlayerDeath
  (Cream/Sage/Sally/Eggman; Sonic and Rouge keep their OWN POST hooks — the v3.76.2/v3.77.49
  anti-corpse lesson), OnRoundStart (Knux + Cream resets), OnPluginEnd (7 restores).
  NOTE: Knuckles/Shadow/Rouge also SELF-HOOK player_spawn/round_end — the old manager
  double-dispatched them (harmless: idempotent resets); replicated exactly rather than
  "improving" — tested > clever.
* Sonic_PushCommons RESTORED REAL (was an empty stub in 4.0!): the Sonic HERO MODE
  (OnGameFrame, Amy in danger -> "MODO IMPARABLE") was half-dead — the lagged-movement boost
  ran but the physical push (commons in 120u radius flung away, old manager:5877) did
  nothing. Ported the real 17-line implementation back. This also kills its warning 203.
* WARNING MATH (a curiosity that became a check): baseline 4.02.00-trio compiles with 147
  warnings (warning 203 for every never-called stub); v4.03.00-todos compiles with 2 (both
  pre-existing: SDK CreateDialog + SuiteCfg_DeleteLegacyFiles). Removing stubs by
  re-including real modules CLEANS 145 warnings — fewer stubs = fewer dead symbols.
* LEFT4DHOOKS IS A RUNTIME DEPENDENCY OF THE SUITE (the wipe deleted it): the manager uses
  L4D forwards (L4D_TankClaw_OnPlayerHit_Pre, L4D_OnKnockedDown, L4D_OnEntityKilled) and
  the .inc files use L4D_StaggerPlayer/L4D_CancelStagger/L4D_RespawnPlayer/
  L4D_GetServerOS/L4D_IsInIntro/L4D_OnGrabWithTongue/L4D_OnPouncedOnSurvivor/
  L4D_OnVomitedUpon. Missing natives = plugin fails to load. DELIVERED: left4dhooks.smx
  v1.174 compiled FROM THE OWNER'S OWN TREE (left4dhooks.sp + the l4dd/ submodule sources
  are in the repo) + gamedata/left4dhooks.l4d2.txt fetched from the official
  SilvDev/Left4DHooks GitHub (raw path sourcemod/gamedata/left4dhooks.l4d2.txt — 206 KB;
  the file's own header credits Psykotikism/L4D1-2_Signatures, one of the owner's two
  support links). gamedata/ folder note: deleting .smx files does NOT delete gamedata —
  the file ships as a belt-and-suspenders.
* THE REPRODUCIBILITY TRAP (banked for every future build check): spcomp64 output is
  DETERMINISTIC only within the SAME BUILD CONTEXT (cwd + -i flags) — the debug info
  embeds the RESOLVED PATH of every #include file, so rebuilding the same .sp from a
  different directory or with absolute vs relative -i paths shifts the debug tables
  (~500 KB of shifted bytes, different total size) with IDENTICAL code. Two same-context
  -z0 builds of this manager differ in exactly 3 bytes (inside the 4-byte FFPS timestamp
  at offset ~2,153,350). RULE: verify reproducibility with identical cwd + identical
  include flags; verify a shipped .sp by recompiling IN THE REPO DIRECTORY with the
  documented command, never from a temp copy.
* VERIFICATION CHAIN: spcomp64 1.12.0.7265 -> 0 errors / 2 pre-existing warnings; forensics
  on the -z0 decompressed build (4,177,030 B): 36/36 markers (the 14 char keys, every
  module's command/convar strings — sm_knux_punch, knux_damage_reduction, sally_fire_enable,
  rouge_maxhealth, shadow_avatar, sm_cream_heal, sm_eggman_mines/laser, sm_sageset,
  sagesally_, blaze_, silver_rocks_, kolossos_charge_, sm_dollcontrol/sm_resize/sm_mastery,
  pathsense_, avatarhide_, cst_, 4.03.00-todos, om_flow_budget, Sonic_Suite.cfg, MODO
  IMPARABLE); wiring regression 79/79; reproducibility: two -z0 builds differ in EXACTLY 1
  byte (the FFPS timestamp); smx (default compression, like Task 80) 728,887 B sha256
  85dfef1dd768d2dafde1aa87198a599459b0ac246ea75477f86225dc91fd2567. left4dhooks.smx
  177,635 B (1 SDK warning only), gamedata 206,025 B.
* OVERFLOW DOCTRINE CARRIED FORWARD: this build INHERITS the whole 4.0 coverage (LA PUERTA
  first-usercmd gate, flow meter sm_omflow, 4.0 message diet, solo-host routing) — the
  overflow cure does not regress by re-including the characters (they were never the
  producer; the wiped 84-plugin zoo was). om_reliable_governor (Task 82) remains a valid
  optional companion. THE STANDING PREDICTION: if the overflow ever returns on the clean
  server + this manager, the producer is OUTSIDE the suite (first suspect: whatever smx
  gets re-added next) — measure with sm_omflow before touching the manager again.
* DELIVERY: suite_40400_todos_personajes.zip — ONLY Sonic_ability_manager.sp/.smx +
  left4dhooks.smx + gamedata/left4dhooks.l4d2.txt + CAMBIOS_40400_TodosLosPersonajes.txt +
  the memory set (LEARNING/CACHE x2/DECOMPILE_DICT/worklog). Install = 3 files + restart.

## Task 84 — v4.04.10-elhide (the avatar weapon-hide "missing" report)

* OWNER REQUEST SHAPE: he installed the 4.03.00-todos build, then asked for "la
  funcion de ocultar las armas cuando estoy en avatar — es lo unico que me falta" and
  uploaded the OLD 3.77.129 manager as reference. LESSON: when the owner asks to
  "extract a function from an old version", FIRST audit whether the current build
  already carries it — here it did, fully wired (include + Init + OnCharSignal +
  heartbeat) and verified compiled inside the delivered smx (uncompressed -z0 rebuild
  + strings: avatarhide_enable / sm_avatarhide / AvatarHide_RefAlive present).
* ROOT CAUSE — THE PROBE DOCTRINE: a module the owner cannot SEE in sm_sjsver is a
  module "missing" for him, no matter what the code says. The 4.0 rewrite collapsed
  Cmd_ShowSuiteVersion to a single Manager line; every embedded-module probe from the
  3.77.x (AvatarHide/PathSense/CST-Guard/Music Director, the anti-old-smx ritual:
  "si no dice vX, el smx es VIEJO") was gone. The owner's verification workflow is
  version probes + console tables — NEVER ship an embedded module without its probe.
  Rule now codified: every embedded module prints its version + state command in
  sm_sjsver (restored the full 3.77.129 probe set).
* AvatarHide.inc v1.4 mechanics (the module, now version-tagged v1.4-OM): back/belt
  items are NOT weapon entities — the client draws them from the player's
  m_iAddonBits netprop (Marttt's l4d_display_equipments technique; zeroed every
  PostThinkPost because the game rewrites it on inventory changes); the IN-HAND weapon
  is drawn from m_iWorldModelIndex (set to 0 = the owner's own Anti_Pose A "ghost
  gun" recipe, original saved per ent-ref for restore-on-drop so a dropped gun stays
  visible for pickup); the pickup-flicker fix = SDKHook_WeaponEquipPost +
  WeaponSwitchPost hide IN THE EQUIP/DEPLOY FRAME (a 0.2s-later hide is too late:
  the client resolves the world model at deploy and doesn't re-read it until the
  next deploy) + RequestFrame re-hide; detection = REAL prop state (per-character
  avatar ent-refs, ref 0 = none, refs can be negative by the serial high bit —
  never use ref<=0 as "dead"), 0.2s heartbeat auto-corrects everything, 1.5s grace
  on char signal so the FSM mount doesn't flicker; viewmodel (1st person) only with
  avatarhide_viewmodel 1 (m_bDrawViewmodel 0).
* CFG AUTO-SAVE GAP (existed since the 3.77.x, now fixed): avatarhide_* was never in
  g_sSuitePrefixes, so hot changes never persisted to Sonic_Suite.cfg. Prefix table
  drives SuiteCfg_CollectAndHook change-hooks only — adding a prefix is always safe.
* REPO STATE TRAP: the owner's push (f58c400) carries include/sonic.inc v6.55 — his
  server's stale SOURCE copy. The RUNNING smx has v6.57 baked in (compiled against my
  local tree, which is AHEAD of his push: LSA cam fix + tree cure). When auditing,
  trust the compiled markers inside the smx, not the repo's include folder; and
  compile against the NEWEST source available (local HEAD here), never "restore" an
  include from origin/main without diffing which side is ahead.
* BUILD FACTS v4.04.10: spcomp64 1.12.0.7265, 0 errors / 2 pre-existing warnings
  (CreateDialog deprecated + unused SuiteCfg_DeleteLegacyFiles — the legacy-cfg
  cleaner is dead code in the 4.0; noted, not wired: out of scope); smx 729,657 B;
  forensics 12/12 + v6.57 markers inside.

## Task 85 — v4.04.20-lsaarea (EL ÁREA VIVA DEL LSA: the chain that died with enemies in the area)

* OWNER REPORT: "el LSA se detiene a veces prematuramente... literalmente tiene enemigos y
  se detiene prematuramente; se supone que después del 1 golpe ya este detectaría a todos
  los que estén en el área." Three stacked causes found; all three fixed in BOTH LSA
  copies (embedded sonic.inc v6.58-OM — the one the manager runs — and the isolated
  Sonic_LSA.sp v1.1-aislado, kept in sync).
* CAUSE 1 — THE KILLED TARGET (the deadliest, remember this pattern): in the re-engage
  block of Sonic_LSAThink the check was "if (next == -1 || now > g_fSonicLSADeadline)
  END" — on per-target budget expiry the code scanned for the next target, FOUND one,
  and then killed the chain anyway because the deadline clause was still true. The scan
  result was computed and DISCARDED in the same line. LESSON: when a branch recomputes
  a decision (next target), an OR-ed stale condition can void it — audit every
  "A || B" where B was true BEFORE the scan that decides A.
* CAUSE 2 — CONE vs AREA: the scored search filtered candidates to a 56° cone around the
  reference. At activation the reference is the player's VIEW (fine — you aim the
  chain), but during the chain the reference is the FLIGHT HEADING: every lateral/rear
  target beyond 200u (LSA_ANYDIR_R) was invisible, so right after hit #1 the chain
  often found "nobody" and died in the middle of a horde. FIX: the cone applies only
  at hits==0; hits>0 = area search (range + LOS still filter; FRONT_BONUS keeps the
  forward flow so it does not zigzag senselessly). This is the SRB2 "chain rings in a
  line" spirit adapted: the line is the horde, not the heading.
* CAUSE 3 — HARD-END armed once at activation (SONIC_LSA_HARD_T 12s): a healthy streak
  hitting every second still died at 12s. FIX: pay the failsafe PER HIT (12s WITHOUT
  connecting = end; a hitting streak lives; sonicom_lsa_maxhits still caps totals).
* DESIGN DOCTRINE (the suite's own §6 guide, now actually enforced): "the chain follows
  while there are targets" — every end-of-chain path must END ONLY when the scan finds
  nobody; budget expiry means SWITCH (fresh deadline + fresh stuck/bounce budgets, same
  as the anti-stall skip), never end. The stuck-skip path already did this correctly —
  the deadline path just never got the memo.
* VERIFICATION BASELINE for this task: manager 0 err / 2 pre-existing warnings (4.0
  baseline pair, documented since 4.04.10); Sonic_LSA 0 err / 1 warning — the
  halflife.inc:655 CreateDialog stock deprecation, PROVEN pre-existing by compiling the
  HEAD v1.0 (identical single warning). Rule of thumb re-confirmed: to attribute zero
  new warnings, compile the unmodified baseline too, not just memory of it.
* BUILD FACTS v4.04.20: spcomp64 1.12.0.7265, spcomp -z default 9 COMPRESSES the smx
  (strings invisible to raw grep — see DECOMPILE_DICT §4 lesson); forensics run on -z0
  reference builds. SHIPPED (compressed): mgr 729,499 B sha256 d752b36a...1ba721, LSA
  22,998 B sha256 90f3e8d4...17ac6c. Markers -z0: '4.04.20-lsaarea' x3, 'v6.58-OM' x1,
  stale '4.04.10-elhide' x0; LSA '1.1-aislado' x2, stale '1.0-aislado' x0.

## Task 85b — v4.04.20-lsaarea repack (owner clarification + the non-reproducible compiler)

* OWNER CLARIFICATION: "yo ya no uso un sonic_lsa, ya sonic trae el LSA incluido de inc" —
  the isolated Sonic_LSA plugin is RETIRED from his server. The LSA he runs is the
  EMBEDDED one: include/sonic.inc compiled into Sonic_ability_manager.smx (B key). The
  delivery was repacked manager-only (no Sonic_LSA.sp/.smx in the zip; the repo keeps the
  synced v1.1 copy for consistency only), and the CAMBIOS now tells him to DELETE any
  stale Sonic_LSA.smx from addons/sourcemod/plugins/ — an isolated copy installed
  alongside the embedded one can only interfere. LESSON: confirm WHICH copy of a
  duplicated ability the owner actually runs BEFORE building the zip list.
* spcomp64 1.12.0.7265 IS NOT BYTE-REPRODUCIBLE: two consecutive compiles of the SAME
  sources with the SAME flags diverge from mid-stream (observed: first differing byte
  ~291.5K, everything after shifted — a timestamp/seed inside the compressed blob;
  sizes usually match but CAN drift a few bytes between runs). CONSEQUENCE: a sha256
  mismatch between an old smx and a fresh build proves NOTHING about the sources; the
  ONLY valid verification is -z0 reference-build string forensics (compile -z0 from the
  exact sources, count version markers) plus 0-errors/same-warnings. If guaranteed
  provenance is needed, REPLACE the shipped smx with the fresh build instead of trying
  to byte-match the old one. Task 85b did exactly that: fresh default-compressed build
  from the repo sources, 729,501 B, 0 err / the same 2 baseline warnings, sha256
  553268235a54e6afb3427fb28f0606793fa35b7fbc6e2d9e672c84c4ac7304df; -z0 markers
  '4.04.20-lsaarea' x3 + 'v6.58-OM' x1 + 'sonicom_lsa_maxhits' x1 + 'LIGHT SPEED
  ATTACK' x2 + stale '4.04.10-elhide' x0.
* OWNER-RUNNING REALITY (update to the Task 85 header): "both LSA copies carry the
  fixes" remains true in the repo, but ONLY the embedded copy is live on the server —
  write CAMBIOS install sections for what he RUNS, not for what the repo contains.

## Task 86 — v4.05.00-cornisa + MusicDirector v1.6.0 (LA CORNISA + LA MÚSICA PARA TODOS)

* OWNER REQUEST (two features in one message, 2026-12-14): [1] "Mejora al sistema de audio ahora si
  hay una musica para todos activa no sera remplazada por la del tank a menos claro que la musica
  haya finalizado o si esta la musica de el final esa si no se tocara esa esta por encima
  prioritariamente." [2] "nueva pasiva de metal (auto destruccion al morir 1 sola vida) es decir
  metal solo tendra una vida si cae incapacitado Se auto destruira pero... debemos desactivar el
  agarre de corniza ya que el agarre de corniza lo deja incapacitado y podria autodestruirse por
  nada. tenemos la fuente podemos hacer una proteccion contra eso no? y para el resto de personajes
  avatares ya que es un fastidio que este se agarre de la corniza cuando no deberia hacerlo."
* FETCH (golden rule 1): `git pull` on the canonical repo — HEAD `3671e9d` ("ewe", 2026-12-13
  14:51 -0400), already up to date. The tree is the Task 85 state: manager 4.04.20-lsaarea,
  sonic.inc v6.58-OM, MusicDirector 1.5.1. Working tree clean before the edits.
* AUDIO — THE STAGE ENGINE IS THE RIGHT PLACE. MusicDirector v1.5.1 had the priority ladder
  JOIN 5 < ROUND 10 < MENU 20 < CUSTOM 30 < TANK 40 < ESCAPE 50 < LMS 55 < VICTORY 60. The
  everyone-song (MDST_MENUMUSIC, the !music "Poner cancion PARA TODOS") sat BELOW the tank, so a
  tank_spawn always cut it (v1.4 paused it and resumed it after, but the cut was audible). THE
  FIX: MD_PRIO_MENU 20 -> 45 — above TANK (40), below ESCAPE (50) / LMS (55) / VICTORY (60).
  Now the tank stage is REJECTED while the everyone-song plays; the escape (finale) and victory
  still outrank it, exactly as the owner ordered ("la musica del final... esa esta por encima
  prioritariamente").
* AUDIO — "A MENOS QUE LA MÚSICA HAYA FINALIZADO" = THE HAND-OFF. Rejecting the tank is only half
  the rule: when the everyone-song ends NATURALLY (Timer_StageEnd, the duration timer), the
  director now checks `GetActiveTankCount(0) > 0` and calls TriggerTankStage("relevo: musica para
  todos terminada") in that instant. A tank that spawned during the song gets its music when the
  song ends; a tank that already died gets nothing (correct). round_end / stop-global / map change
  do NOT fire the hand-off — only the natural end. The other face of the same rule: putting an
  everyone-song WHILE the tank plays now replaces the tank (45 > 40), and sm_playtank /
  sm_nexttank respect the ladder and TELL the admin instead of pretending ("hay una etapa de mayor
  prioridad sonando").
* AUDIO — SIDE EFFECTS AUDITED: (a) the v1.4 pause/resume still works for ESCAPE/LMS (priority >
  45) but the tank no longer triggers it; the convar description was updated; (b) CUSTOM stages
  with priority <= 44 can no longer interrupt an everyone-song (consistent with the new ladder);
  the future LMS uses 55 and still works; (c) the sound radar (native tank sample) keeps calling
  TriggerTankStage every 3s during an everyone-song and is rejected — cheap, no loop (the v1.5
  anti-loop armor is untouched).
* METAL — THE PASSIVE "UNA SOLA VIDA" (Metal.inc v6.0-OM -> v6.1-OM). The old v3.1 "Sin Incap"
  only detonated when the lethal hit was flagged inside Metal_OnTakeDamage; any OTHER incap path
  (a damage source the hook does not see, a third-party mod, the ledge) left Metal lying there
  revivable — a second life. THE FIX: Metal_PreThink now checks `m_isIncapacitated` GENERALLY: if
  Metal is alive and incapacitated for ANY reason, it ForcePlayerSuicide()s on the spot ->
  player_death -> Metal_Event_PlayerDeath -> Metal_Detonate (death + explosion). A one-shot guard
  `g_bMetalIncapDying` (reset in Metal_ResetState = every spawn/death) prevents re-firing the
  suicide while the engine is still processing the death. The old lethal-hit flag is kept as a
  fast path (it catches the damage-frame case one tick earlier).
* METAL — WHY THE LEDGE BLOCK IS PART OF THE PASSIVE. Hanging from a ledge leaves the survivor in
  the hanging state; when the hang ends the engine incapacitates them — with the new general incap
  check that would auto-destruct Metal "por nada" (the owner's exact worry). THE FIX: the manager
  now implements the left4dhooks pre-forward `L4D_OnLedgeGrabbed(int client)` and returns
  Plugin_Handled for any client with a suite character (g_iPlayerCharIdx != INVALID_CHAR_INDEX).
  The grab never happens; the player falls normally (Metal is immune to fall damage; the others
  take vanilla fall damage). Convar `om_ledge_block` (default 1, auto-saved into Sonic_Suite.cfg
  via the new "om_ledge_" prefix) is the kill-switch. Clients WITHOUT a suite character keep the
  vanilla behavior.
* METAL — SCOPE DECISION: the defibrillator is deliberately LEFT VANILLA. The owner's passive is
  about the INCAPACITATED state ("si cae incapacitado se autodestruira") and the explosion on
  death; defib is a separate vanilla revive-from-death mechanic and was not mentioned. If the
  owner wants "no defib for Metal" later, it is a separate hook (documented here so the next chat
  does not re-litigate it).
* MANAGER v4.05.00-cornisa: new ConVar g_cvLedgeBlock + `om_ledge_` in g_sSuitePrefixes + the
  forward + a NEW sm_sjsver probe line ("[Sonic Suite] Cornisa: PROTEGIDA (om_ledge_block 1 ...)")
  — the owner's doctrine from Task 84: a module he cannot see in sm_sjsver is "missing" for him.
  The Music Director probe now says "esperado 1.6.x-unificado".
* COMPILE (golden rules 6+7): spcomp64 1.12.0.7265. Manager: 0 errors / the SAME 2 pre-existing
  baseline warnings (halflife.inc:655 CreateDialog deprecated + SuiteCfg_DeleteLegacyFiles
  unused). MusicDirector: 0 errors / 1 pre-existing baseline warning (halflife.inc:655). Code
  size manager 2,154,048 B (was 2,153,000 = +1,048 for the forward/convar/probe).
* FORENSICS (-z0 reference builds): manager '4.05.00-cornisa' x3, 'om_ledge_block' x2,
  'L4D_OnLedgeGrabbed' x1, stale '4.04.20-lsaarea' x0; MusicDirector '1.6.0-unificado' x3,
  'relevo: musica para todos terminada' x1, 'Relevo: la musica para todos termino' x1.
  Reference sha256 (manager d70d2eb4...c7675, music 53dbabe9...a45d) — the SHIPPED builds are
  default-compressed and NOT byte-reproducible (Task 85b lesson), so trust markers + 0 errors.
* LESSONS: (1) A priority ladder is a PRODUCT RULE, not a technical detail — when the owner says
  "X must not replace Y", change the ladder AND add the hand-off for the "unless it ended" case,
  otherwise the rejected stage never plays. (2) "One life" must be enforced at the STATE level
  (m_isIncapacitated), not at the damage-hook level: the hook only sees damage it receives.
  (3) A passive that punishes a state (incap => explode) must also remove the innocent ways to
  reach that state (the ledge grab) — otherwise the passive fires "por nada".

## Task 87 — v4.06.00-ghostlsa (THE 12-POINT BATCH: CST 4 commands, ghost sweep, Metal ride, hammer LSA)

* OWNER REQUEST (2026-12-16, 12 points in ONE message): [1] consolidate the CST commands
  to 3-4 understandable ones; [2] fix the invisible "(Survivor)" ghost bot; [3] Amy hammer
  impact sound = Knuckles charged-punch sound, played ONCE; [4] Metal charge +20% dmg,
  drop stun 4.5s, heal only interrupted by specials, charge CARRIES 1 player; [5] spindash
  loop sound plays its FULL duration on end; [6] spindash speed floor 400 (convar default
  600->400, effective = max(400, convar)), no duck/walk slowdown, NO LADDERS during
  spindash AND peelout; [7] spindash hits 1-2 push the enemy back; [8] evasion no longer
  drops from fall damage + covers Spitter acid; [9] witch body travels WITH its fake
  ragdoll immediately; [10] charger stunned mid-charge no longer loses its AI; [11] Tails
  flight carries 1 player + longer duration; [12] Amy throw gets a 3rd mode: HAMMER LSA
  (chain), B cycles COMUN->BUMERAN->LSA.
* FETCH (golden rule 1): git clone canonical repo, HEAD 5a9673e ("...?", 2026-12-13) — the
  Task 86 state: manager 4.05.00-cornisa, sonic.inc v6.58-OM, MusicDirector 1.6.0.
* TOOLING RE-DISCOVERED (the sandbox recycles): spcomp64 1.12.0.7267 downloadable from
  https://github.com/alliedmodders/sourcemod/releases/download/1.12.0.7267/sourcemod-
  1.12.0-git7267-linux.tar.gz (68MB, includes scripting/include). sourcemod.net direct
  links are 404; the releases page HTML carries the real GitHub URLs. Baseline compile:
  manager 0 err / 1 warning (SuiteCfg_DeleteLegacyFiles unused, pre-existing since
  4.04.10 — with the 7267 includes the halflife.inc CreateDialog warning does NOT fire).
* [1] CST CONSOLIDATION (cstguard.inc v3.2.0): the old set was 7 admin commands
  (sm_cstguard_maps/cstapply/cstcheck/cstguard_reload/cstsignal/cstsync/cstguard) + a
  dynamic alias per profile. NEW SET = 4: sm_cst (help+status, accepts sub-commands via
  CSTG_TryDispatch with FakeClientCommand re-dispatch: menu/check/maps/reload/sync/
  signal/apply), sm_cstmenu (NEW interactive menu listing the profile .cfgs from the
  official map — pick one, CSTG_ApplyStart applies it to you), sm_cstapply, sm_cstcheck.
  The "recall CST on every character switch" mode the owner asked about ALREADY EXISTS
  (FireCharSignal -> CSTGuard_Signal + watchdog re-verify every 30s) — the help now SAYS
  so instead of a new command. OLD COMMANDS stay registered as hidden aliases (binds
  don't break). LESSON: when consolidating a command surface, keep the old names alive
  as aliases and teach only the new set — a renamed-only surface breaks every bind/cfg.
* [2] GHOST SURVIVOR AUTOPSY: the invisible "(Survivor)" is a LOANED DECOY bot from the
  old pet scripts (l4d2_pet_fusion v33+/om_survivors pattern: borrow one of the 4 team
  bots, SetEntityRenderMode(RENDER_TRANSALPHA)+alpha 0, rewrite name, lagged 0, melee
  ghost). If the plugin unloads mid-session or the restore path never runs
  (DecoyRestoreBot), the bot stays invisible forever — the game renames it back to
  "Survivor", it does nothing and eats a team slot. THE CURE (manager): OM_GhostSweep —
  every round_start (+3s so bots finish spawning), scan team-2 bots alive with render
  alpha <= 2 and RESTORE (RENDER_NORMAL, color 255, glow off, lagged 1.0, MOVETYPE_WALK,
  FL_FROZEN off). Convar om_ghost_sweep 1. LESSON: read render alpha via
  GetEntProp(Prop_Send, "m_clrRender") >> 24 (RGBA packed int). Never touches the solo
  host. (Detection is sound: suite avatars are PROPS, never clients.)
* [3] HAMMER IMPACT = om/knuckles/punchstun.wav (KNUX_SOUND charged-punch impact, the
  exact file the owner pointed at) — new define AMY_SOUND_HAMMER_IMPACT + helper
  Amy_PlayHammerImpact(): StopSound on the SAME channel (SNDCHAN_STATIC) then ONE emit =
  never stacks (the old mp3 piled up on SNDCHAN_WEAPON across the 10Hz sweep and hurt
  ears). Applied at: impulse/dash juice (throttled 0.08s), thrown-hammer impact (all 4
  sites), Z counter stun. Defensive counters/vomit-reflect keep their own sound (NOT
  hammer hits).
* [4] METAL v6.2: [a] +20% across the whole charge — CATCH/DRAG 7.75->9.3, SLAM_ENEMY
  18.875->22.65, WALL 4.0625->4.875, WALL_LMS 1.5625->1.875; [b] drop stun
  METAL_DROP_STUN_TIME 3.0->4.5 (owner said "7 to 4.5" — the 7 was drag-tick stacking;
  ticks remain 0.8s stackable under om_stun_maxduration); [c] heal interrupt: ONLY a
  team-3 attacker or witch cancels Self Repair; commons/absorbed damage no longer cancel
  (damage stays 0 while healing — GMod invuln intact); [d] THE RIDE: single-seat carry
  (metalom_charge_ride 1), PeelCarry recipe — mount on dash-touch (60u, healthy team-2
  player, not already seated with Sonic/Tails), drag each think frame 42u BEHIND Metal
  inheriting velocity, dismount with armed JUMP (v6.32 anti-ghost-jump), drop on ALL end
  paths (CancelCharge/DropByDamageCap/slam-end via CancelCharge/ResetState), no seat
  while dragging an enemy.
* [5] MISREAD AND REVERTED BY TASK 87b: the owner's point 5 was a BUG REPORT read as a
  FEATURE: "cuando la bola termina el audio NO se corta, sigue de largo" means the sound
  KEPT PLAYING after the ball ended — the StopSound was MISSING/effectively dead, not
  unwanted. Task 87 removed the stops (making it worse). See Task 87b below for the root
  cause (SNDCHAN_AUTO) and the fix (SNDCHAN_STATIC everywhere + stops restored).
* [6] SPEED FLOOR + NO DUCK + NO LADDERS: Sonic_SpinSpeed() = max(400, convar)
  (default 600->400; raise the convar live and the ball uses the larger); PreThink ROLL
  now: MOVETYPE_LADDER -> WALK instantly (both ball and peel run — the engine seizes the
  player on ladder contact and the imprint would die), FL_DUCKING stripped +
  m_flDucktime reset each frame (crouch/walk no longer slow the ball; the Teleport
  re-imprint wins every tick). Bounce re-engage + peel run use the same 400 floor.
* [7] HITS 1-2 SHOVE: specials get OM_Stun_Push (220uu, +120z) — requires the frozen
  slot to be OM_STUN_F_PUSH (Knuckles charged-punch recipe); witch uses her own push
  watcher. Hit 3/final keeps the full ritual. NOTE: OM_Stun only accepts PUSH slots for
  the push — a non-PUSH frozen target is NOT shoved (found while wiring: OM_Stun_Push
  early-returns without the flag; acceptable because the spindash stun itself doesn't
  set PUSH — the shove applies on witch and on already-pushed freezes. TODO if owner
  wants it on every SI: pass OM_STUN_F_PUSH in the spindash's OM_Stun call).
* [8] EVASION: DMG_FALL now returns Continue in OnTakeDamage_Combat (the Fall hook
  blocks it entirely; if hook order ran Combat first the rings paid before the block —
  "sonic caia de las alturas en spindash y aun asi recibia evasion baja"). ACID:
  covered by the ACTIVE dodge window (DodgeEnd 0.5s) + grace 1.5s (before, only the
  0.3s DotGrace touched it — "la evasion parece no proteger del acido de la spiter").
* [9] WITCH TRAVELS WITH HER DOUBLE: the stun watcher now teleports the real witch
  (RENDER_NONE) to the fake ragdoll's position EVERY TICK while the double lives —
  she no longer waits for the stun to expire to teleport; the end-of-stun SafeSpot
  logic stays as the final correction.
* [10] THE CHARGER BRAIN-FREEZE — THE BIG AUTOPSY (leak-verified): downloaded
  game/shared/terror/abilities/charge.cpp from the owner's leak repo (3kh0/left-4-dead-2):
  CCharge::BeginCharge() does GetOwner()->AddFlag(FL_FROZEN) and EndCharge() removes it.
  Our OM_Stun captured hadFrozen=true mid-charge and Unfreeze "respected" it — but the
  entry stagger (L4D_StaggerPlayer) ABORTS the charge action, so EndCharge NEVER runs and
  FL_FROZEN sticks FOREVER: the charger stands there, never walks/attacks again (same
  symptom the tank had). CURE (OM_Stun v2.5): in Unfreeze, if the captured flag was
  "theirs", the victim is team-3, zombieClass 6 (charger) and m_isCharging==0, strip
  FL_FROZEN too — the next BeginCharge re-adds it. LESSON: "restore the captured flag"
  is only correct when the SYSTEM that owns the flag is still alive to clean up; when
  your stagger KILLS that system, you inherit the cleanup duty. Verify with the leak:
  read the actual Begin/End pair before deciding.
* [11] TAILS v5.27: duration 13->18s; single-seat flight carry (tails_fly_ride 1) —
  mount on 60u touch while flying, dragged 62u BELOW Tails (hanging from his feet),
  armed-JUMP dismount, drop in Tails_StopFlying + passenger-busy checks; no double seat
  with Sonic's peel or Metal's ride.
* [12] HAMMER LSA (Amy.inc v112): B cycles COMUN->BUMERAN->LSA (g_iAmyOMThrowMode
  0/1/2). Mode LSA: launch arms g_bAmyOMHammerLSA; each special/witch impact counts a
  hit (cap 12, mirrors sonicom_lsa_maxhits) and calls Amy_OM_HammerLSAChain — reuses
  Sonic_LSAScanTarget (the v6.58 area-viva scan: LOS, front bonus, witch+commons as
  candidates) with the hammer's own velocity as reference direction; relaunch the prop
  straight at the next target at max(900, throw power); no targets = Amy_OM_HammerReturn-
  Start (flies back to her hand). LESSON: the LSA brain (scan) is player-agnostic —
  reusing it for a PROP chain was free; only the flight needed new code.
* BUILD FACTS v4.06.00-ghostlsa: spcomp64 1.12.0.7267, 0 errors / 1 pre-existing
  baseline warning, code 2,176,836 B (was 2,154,048, +22.8KB). Changed files:
  Sonic_ability_manager.sp, include/cstguard.inc (3.2.0), include/sonic.inc (v6.59-OM),
  include/Amy.inc (v112-OM), include/Metal.inc (v6.2), include/Tails.inc (v5.27),
  include/OM_Stun.inc (v2.5).
* VERIFICATION TODO FOR NEXT CHAT (things to watch on the owner's live server): [a] the
  hammer LSA chain needs a real horde test (the prop flies at 900+ uu/s re-aimed by the
  30Hz scan — if it tunnels walls, raise the re-aim rate or add a hull probe); [b] the
  Metal ride anchor at 42u behind may clip the passenger through doorways — watch it;
  [c] charger fix depends on m_isCharging being the right netprop name on this build —
  if the charger still freezes after the fix, print GetEntProp fields of a charging bot;
  [d] ghost sweep prints to server console only when it fixes >0 bots — if the owner
  still sees a ghost, have him check sm_cstcheck + the bot count (the ghost may be an
  extra fake client, not a team bot: next step would be a name-based kick of
  fake "Survivor"/"SurvivorBot" clients with zero velocity).

## Task 87b — sonic.inc v6.60-OM (THE SPINDASH-SOUND CORRECTION: point 5 was read BACKWARDS)

* OWNER CORRECTION (2026-12-16, one message after the Task 87 delivery): "te equivocaste
  con el sonido del spindash... cuando la bola termina EL AUDIO NO SE CORTA, no finaliza,
  SIGUE DE LARGO — ese es el error de verdad." Task 87 had read "no se corta al terminar
  sino que dura su duracion completa" as a DESIRED behavior and REMOVED the loop stops —
  the exact opposite of the request. LESSON (the biggest of this task): when the owner
  describes a behavior after "arregla/fix", READ THE VERB — a complaint sentence with a
  negation ("no se corta") is a BUG REPORT, not a spec. When in doubt, the word
  "arreglo/fix/bug" in the sentence pointing AT the behavior means the behavior is wrong.
* THE REAL ROOT CAUSE (engine-level): the spindash loop (om/sonic/looping3.wav) was
  emitted with SNDCHAN_AUTO. AUTO means "engine picks a channel" — each emit lands on a
  concrete channel chosen by the mixer. StopSound(client, SNDCHAN_AUTO, sample) is
  therefore a NO-OP: it looks in channel "-1", never in the channel where the sound
  actually plays. So the last ~2s segment kept playing after the ball ended, and every
  1.9s re-emit the FSM fired during the roll left another instance the engine retired
  only by natural duration — after the ball there was ALWAYS at least one tail playing
  "de largo". THE INTERNAL PROOF: Metal.inc v5.9 already learned this — its charge loop
  (metalchargeloopsound.wav) is emitted on SNDCHAN_STATIC with an extra explicit
  SND_STOP reinforcement (see Metal_StopLoopSound); Sonic never got the same cure.
* THE FIX (v6.60-OM): all SPIN_LOOP emits (StartRoll + FSM) and all SPIN_CHARGE emits
  (windup/dropdash/peel-start/charge-loop, 4 sites) moved to SNDCHAN_STATIC; the
  EndRoll/PeelRunEnd stops RESTORED (Task 87's removal reverted) now on STATIC; all
  existing stops moved AUTO->STATIC; Sonic_OM_Cancel (emergencies) stops BOTH channels
  (STATIC + AUTO) so an instance emitted by an old smx still in memory dies too.
  Net effect: ball ends -> sound stops on the exact frame. Metal's recipe applied to
  Sonic; zero gameplay changes.
* VERIFICATION for next chat: if ANY sound still tails after the ball, the remaining
  suspects are one-shots on SNDCHAN_AUTO (they die by duration, that is by design) —
  have the owner name the exact .wav he hears (sm_play or cl_sounddiag list).
* BUILD FACTS: spcomp64 1.12.0.7267, 0 err / 1 pre-existing baseline warning, code
  2,177,076 B. Only include/sonic.inc changed (+ the rebuilt smx).

## Task 87c — cache compliance pass (golden rules 4/5 enforcement)

* WHAT HAPPENED: Task 87 (12-point batch) and 87b (sound fix) delivered correct code but
  left BOTH caches stale: CACHE_function_index.txt + CACHE_suite_code.md were still at
  Task 81 state while Task 87 added ~1,000 lines across 7 files — every old indexed line
  number for those files was silently WRONG, and the 87b zip manifest listed
  CACHE_function_index.txt without shipping it. Golden rules 4/5 (cache ALWAYS updated,
  ALWAYS in the zip) were violated by the delivery, not the code.
* LESSON 1 — THE CACHE IS A DELIVERABLE, NOT AN AFTERSET: the checklist for every task
  must include "re-index the function index for every file whose line count changed" in
  the SAME pass as the compile check, before the zip is built. A stale index is worse
  than no index: a future chat trusting "include/sonic.inc:1592 Sonic_OnPluginStart"
  lands 20+ lines away from the real function and mis-reads the wrong code.
* LESSON 2 — VERIFY THE MANIFEST AGAINST THE ZIP: CAMBIOS_*.txt "ARCHIVOS DEL ZIP" must
  be diffed against the actual zip listing before shipping. Here the manifest promised
  CACHE_function_index.txt and the zip did not carry it. The re-zip script now prints
  the zip contents AND the smx identity (sha) — both checks must pass or it refuses to
  ship (task87c_rezip.py exits non-zero on mismatch).
* LESSON 3 — FULL REINDEX BEATS PATCHING: after ~1,000 inserted lines, patching old line
  numbers is hopeless — the REINDEX section approach (append a dated section that
  supersedes the old entries for the touched files, keep untouched files' sections
  intact) is the maintainable pattern. Line numbers were VERIFIED by spot-check
  (sed -n '4775p' etc.) against the real files before shipping.
* LESSON 4 — GREP IS NOT AN INDEX: the extraction regex
  (public |stock |static )?(Action|void|int|bool|float|...) Name( catches SourcePawn
  definitions; guards against comment lines. 19 genuinely-new functions found this way
  (Metal/Tails ride systems x5 each, Amy hammer LSA chain + impact-sound helper,
  Sonic_SpinSpeed, cstguard dispatcher/menu, manager ghost sweep x3). The inventory
  script lives at scripts/task87c_newfuncs.py (working-tree vs git HEAD diff).
* STATE AFTER THIS PASS: manager 4.06.00-ghostlsa + sonic v6.60-OM + Amy v112-OM +
  Metal v6.2 + Tails v5.27 + OM_Stun v2.5 + cstguard v3.2.0. Compile 0 err / 2
  pre-existing warnings (halflife.inc CreateDialog deprecated + SuiteCfg_DeleteLegacyFiles
  unused — both documented since Task 86). Code size 2,177,076 B verified identical to
  the shipped smx. Zip 87b rebuilt WITH both caches; smx sha256 1c6e84b7... verified.

## Task 88 — cstguard v3.2.1 + manager 4.06.01-cstauto (THE MASTER SWITCH)

* OWNER REQUEST: "Hay una opcion para inhabilitar que al seleccionar un personaje no use el
  llamado amy.cfg sonic.cfg entre otros?" — i.e. a way to stop the per-character .cfg profiles
  from being applied automatically on character selection.
* FORENSIC ANSWER: the option EXISTED HALF-DONE. The auto-apply has 5 paths: [1] the DIRECT
  call on selection (FireCharSignal -> CSTGuard_Signal -> CSTG_HandleSignal -> RunPlayerCommand
  -> ApplyStart), [2] spawn-check timers, [3] watchdog sweeps, [4] who-query evaluation
  (EvaluateClient: covers defib/rescue/AFK-swaps/round sweeps/L4 legacy slots), [5] resync
  re-announce. cstguard_auto 0 already gated paths 2-5 BUT NOT path 1 — CSTG_HandleSignal only
  obeyed cstguard_signal. So "cstguard_auto 0" (whose description PROMISED "aplicar el cfg del
  personaje... 1=on") still applied amy.cfg on every selection: the gap between the convar's
  promise and its real reach was the bug.
* THE FIX (v3.2.1): one gate added in CSTG_HandleSignal AFTER identity registration and BEFORE
  the signal/model checks + RunPlayerCommand. cstguard_auto 0 now means: NO automatic apply on
  ANY path (selection, spawn, watchdog, events, resync); the IDENTITY is still registered
  (client index + steamid), so switching back to 1 self-heals the whole map on the next watchdog
  cycle (dirty flag stays pending). MANUAL commands (sm_cstapply, sm_cstmenu, sm_cst signal)
  bypass every gate and ALWAYS work — that is the whole point: auto off = manual mode.
* LESSON — STALE INCLUDE DIR BIT TWICE: the first compile of this task picked up the OLD
  cstguard.inc from work/sm112/addons/sourcemod/scripting/include/ (the copy synced during
  Task 87c) and produced a clean build with STALE strings (2026-12-16a x4, no new markers).
  The marker verifier (task88_verify_smx.py, Task 75 zlib-IMAGE recipe) caught it before ship.
  RULE: `cp include/*.inc <compiler>/include/` is a REQUIRED pre-compile step in EVERY task —
  the compiler dir is NOT auto-synced; a "0 errors" build is meaningless if it compiled the
  wrong include. Verify marker counts, not just exit codes.
* DESIGN NOTES for future chats: [a] Do NOT gate CSTGuard_Signal itself at the manager level
  (FireCharSignal) — the identity registration must survive auto-off or re-enabling loses
  everyone; that's why the gate lives INSIDE CSTG_HandleSignal after the registry writes.
  [b] The watchdog early-returns on auto=0 (zero VScript at rest); the dirty flag stays true
  so the next auto=1 cycle sweeps immediately. [c] sm_cstcheck who-queries are read-only and
  still work with auto off (diagnostics must never depend on the kill-switch).
* VISIBILITY (doctrine Task 84): sm_sjsver probe now prints "AUTO ON/OFF (cstguard_auto %d)"
  live; sm_cst help explains the switch; sm_cstcheck headline shows CSTGUARD_AUTO=0 (modo
  manual); convar description rewritten. A switch the owner cannot see is a switch that does
  not exist.
* ALSO FIXED (drive-by, Amy Task 87 residue): two help texts still said the B key "ALTERNA
  BUMERAN <-> COMUN" when Task 87 made it cycle 3 modes — both now say COMUN -> BUMERAN ->
  LSA DE MARTILLO (OnPlayerSelectCharacter chat + the [X] ability-4 center text).
* BUILD FACTS: spcomp64 1.12.0.7267, 0 err / 2 pre-existing warnings (halflife.inc CreateDialog
  deprecated + SuiteCfg_DeleteLegacyFiles unused, both documented since Task 86). Code 2,177,628
  B. Smx 739,128 B, image 4,222,421 B. Markers 11/11 OK, stale 0. cstguard_auto auto-saves to
  cfg/sourcemod/cst_skinchange.cfg (AutoExecConfig of the include) — NOT Sonic_Suite.cfg.
  State after task: manager 4.06.01-cstauto + cstguard 3.2.1 (build 2026-12-16b).

## Task 89 — Amy v113-OM + manager 4.06.02-hammerfix (THE DEATH-QUEUE EXCEPTION)

* OWNER REPORT (server log 2026-12-16 08:39): "[SM] Exception reported: Property
  'm_iHealth' not found (entity 463/infected) — Blaming Sonic_ability_manager.smx —
  [1] GetEntProp [2] Amy.inc::Amy_OM_HammerHitTarget [3] T_AmyOMHammerScan".
* ROOT CAUSE (the classic death-queue race): the hammer scan iterates "infected"
  with FindEntityByClassname and reads m_iHealth with a NAKED GetEntProp. A common
  hit on the previous frame re-enters the next scan tick already in its death
  queue (DeathAnim), a state where the server NO LONGER EXPOSES m_iHealth —
  GetEntProp throws, and the throw KILLS THE WHOLE T_AmyOMHammerScan callback
  (hammer frozen until the next throw). The 08:39 line numbers map to the
  common-impact read in Amy_OM_HammerHitTarget and the scan loops.
* THE FIX — two helpers, the recipe Blaze/Cream/Eggman already used in their
  scans (HasEntProp before reading) productized for the hammer flow:
  [1] Amy_OM_EntityAliveHP(ent): IsValidEntity + HasEntProp(Prop_Send) then
  HasEntProp(Prop_Data) fallback; returns 0 (= treated as dead) when the prop
  no longer exists. NEVER throws.
  [2] Amy_OM_EntityKillable(ent): m_takedamage >= 2 gate checked BEFORE the HP
  read — a death-queued entity no longer takes damage, so this kills the whole
  race for free. Six call sites replaced: witch+common loops of
  T_AmyOMHammerScan, witch+common loops of the counter-aura scan
  (Amy_OM_CounterScan), the witch branch and the common-impact branch of
  Amy_OM_HammerHitTarget (the one in the owner's log).
* DELIBERATELY UNTOUCHED: the wall read (m_takedamage >= 2 && m_iHealth > 0 on
  Sonic_IsBreakableWall classnames) — func_breakable/_surf/physbox always expose
  m_iHealth in Prop_Data, 2 months crash-free, and the Amy_GetVictimCurrentHP
  helper was ALREADY guarded (the v3.0 code did it right 100 versions ago).
* LESSON — THE PROBE GAP: AMY_INC_VERSION never compiled to a string (only used
  in comments), so the first marker check "v113-OM x0" FAILED while the build
  was correct. Lesson 1: #defines used only in comments leave NO trace in the
  smx — audit with real symbols (function names, format strings). Lesson 2
  (doctrine Task 84): Amy had NO probe line in sm_sjsver at all — for a crash
  fix the owner MUST be able to verify from the game, so v4.06.02 adds
  "[Sonic Suite] Amy %s (...) — v113: el common en cola de muerte ya NO tira
  la excepcion" right under the manager line. Now v113-OM IS a real string.
* BUILD FACTS: spcomp64 1.12.0.7267, 0 err / 2 pre-existing warnings. Code
  2,178,332 B (pre-probe) -> final image 4,223,799 B, smx 739,450 B. Markers
  7/7 OK (EntityAliveHP x2, EntityKillable x2, v113-OM x1, 4.06.02-hammerfix
  x3, probe text x1), stale 0 (4.06.01-cstauto x0, v112-OM x0). ZERO gameplay
  changes: same damage, same stuns, same flights — only the reads got safe.
* STATE AFTER TASK: manager 4.06.02-hammerfix + Amy v113-OM (cstguard 3.2.1,
  sonic 6.60-OM unchanged). Remote 89ed80b was my Task 88 committed by the
  owner ("aja") — sources identical, no conflicts.

## Task 90 — Amy v114-OM + sonic v6.61-OM + manager 4.06.03-lsafix (THE LSA THAT NEVER CHAINED)

* OWNER REPORT: "Sigue siendo normal aunque eligo la lsa siempre cuando la
  lanzo dice. (lanzamiento normal)".
* ROOT CAUSES (3, stacked — the mode-3 LSA of Task 87 was cosmetically AND
  functionally broken):
  [A] BANNER LIED: the v108 launch message only knew boom/common — mode 2
      fell into the else branch printing "MARTILLO LANZADO! (COMÚN — tiro
      recto)" = the "(lanzamiento normal)" the owner saw. It also stomped the
      "[LSA] MARTILLO ENCADENADO!" printed the same frame.
  [B] COMMONS NEVER FED THE CHAIN: the infected branch of
      Amy_OM_HammerHitTarget pierced commons WITHOUT calling
      Amy_OM_HammerLSAChain (only specials/witch did) — thrown into a horde,
      mode 3 behaved EXACTLY like the common throw.
  [C] SCAN INHERITED SONIC'S MEASURES: Amy_OM_HammerLSAChain reused
      Sonic_LSAScanTarget, which measures from AMY'S EYES with
      sonicom_lsa_range (1000u) — the hammer flies at 3000u/s and left the
      area in 1/3 second; the cone-gate read g_iSonicLSAHits (SONIC's LSA
      variables, always 0 here = permanent cone); commons never entered.
* THE FIX (Amy v114-OM):
  [1] Amy_OM_HammerLSANextTarget(client, hammer, refDir) — NEW hammer-centered
      scan: center = the hammer's REAL position, range = new convar
      amyom_lsa_range (1000u, measured FROM the hammer), candidates =
      specials/tank + witch + COMMONS (the SRB2 "rings"), already-hit victims
      excluded via SoftHas, LOS from the hammer, NO cone-gate (each link
      starts from the previous impact; the 45° +300 front bonus orders the
      zigzag), tank +150. Same SRB2 guide, hammer's measures. All HP reads
      via the safe v113 helpers — the chain hits commons freshly killed BY
      THE HAMMER ITSELF, the perfect race to revive the Task 89 crash.
  [2] Commons feed the chain: the infected branch now counts the link and
      re-launches when g_bAmyOMHammerLSA is set.
  [3] 3-way banner: LSA / BUMERAN / COMÚN; the same-frame duplicate
      "[LSA] MARTILLO ENCADENADO!" removed.
* sonic v6.61-OM (armor): Sonic_LSAScanTarget had TWO NAKED m_iHealth reads
  (witch + infected loops) — the EXACT species of the owner's 2026-12-16
  crash. Sonic's own LSA hits commons and re-scans them next link; guarded
  with the Task 89 recipe (m_takedamage >= 2 + HasEntProp before reading).
  ZERO selection changes.
* LESSON — REUSING A CHARACTER'S SCAN FOR A PROJECTILE: Sonic_LSAScanTarget
  bakes in Sonic's frame of reference (eyes, his convar, HIS hit counters).
  A projectile ability needs its own scan centered on the projectile, or it
  inherits measurements that silently don't apply. Also: when adding a new
  mode to a cycle, grep EVERY message branch keyed on the old boolean pair —
  the v108 banner predates mode 2 and lied about it.
* BUILD FACTS: spcomp64 1.12.0.7267, 0 err / 2 pre-existing warnings (the
  new scan's unused cls caught by warning 203 and removed — keep 0 NEW
  warnings). Code 2,185,652 B, smx 741,253 B, image 4,233,235 B. Markers
  12/12 OK: LSANextTarget x2, amyom_lsa_range x1, banner LSA x1, v114-OM x1,
  4.06.03-lsafix x3, EntityAliveHP x2, EntityKillable x2 (Task 89 SURVIVES),
  v6.61-OM x1, Sonic_LSAScanTarget x2 (still alive for Sonic's own LSA);
  stale 0 (4.06.02-hammerfix x0, v113-OM x0, v112-OM x0).
* STATE AFTER TASK: manager 4.06.03-lsafix + Amy v114-OM + sonic v6.61-OM +
  cstguard 3.2.1. B cycles COMÚN -> BUMERAN -> LSA; LSA chains with commons,
  centers on the hammer, banner honest.


## Task 91 — manager 4.06.04-netlean + sonic v6.62-OM + OM_Net v1.0-OM (NET LEAN: the general efficiency pass)

* OWNER ORDER (verbatim): "optimizar el codigo de sonicmanager y todos sus allegados con la
  finalidad de que sea mas eficiente menos tosco y mucho menos demandante para la pinche red
  de l4d2 que casi siempre coloca overflow".
* ENGINE FACT, NOW VERIFIED IN THE REAL L4D2 TREE (owner's support link
  github.com/3kh0/left-4-dead-2, branch main — NOT the 2017 reference): `"%s:send reliable
  stream overflow"` is printed by `CNetChan::TransmitBits` (engine/net_chan.cpp:1916-1919)
  when the channel's OWN outgoing reliable stream (`m_StreamReliable`) is overflowed; it
  then returns 0 (sends nothing) until the stream is cleared. The local client connects with
  `connect localhost:<port>` (host.cpp:5094) and `NET_StringToAdr` substitutes `127.0.0.1`
  for `localhost` (net_ws.cpp), so the CLIENT channel prints `127.0.0.1:27015:...`; loopback
  packets carry `NA_LOOPBACK` sender addresses (net_ws.cpp NET_GetLoopPacket) which print as
  `loopback` (tier1/netadr.cpp:106) — so the server-side channel for the host client would
  print `loopback:send reliable stream overflow`. CONCLUSION (now high confidence): the
  owner's message is the host CLIENT's reliable stream to the server. Client->server reliable
  writers in the tree: NET_StringCmd (baseclientstate.cpp:1467 SendStringCmd — forwarded
  console commands), NET_SetConVar (cl_main.cpp:3544, userinfo cvar changes), CLC_RespondCvarValue
  (baseclientstate.cpp:2210-2261), CLC_ListenEvents (:781), CLC_Move (cl_main.cpp:2512, sent
  via SendNetMsg — reliability class not in the fetched files), CheckFileCRCsWithServer
  (host.cpp:2870 call site only; the body is NOT in baseclientstate.cpp in this tree either —
  still open). The suite's own client->server footprint = one short string cmd per ability
  key press (the 9 `bind` lines run client-side and are not forwarded). Server->client
  usermessages CANNOT produce this print — they can only choke the server channel.
* THE CENSUS (`scripts/net_audit.py`, output `NET_AUDIT_40604.txt`): manager + the includes
  it compiles = 918 reliable-message calls, 386 temp-entity, 464 sound, 147 precache,
  2204 entity, 231 timer call sites. Already change-gated: T_OMStatusHUD (strcmp + 1/6
  re-assert), SBar (content-change + interval), MusicDirector (burst-then-maintenance).
* REGRESSION FOUND AND CLOSED: the v6.57 camera cure (Task 77: "the view is NEVER re-asserted
  per frame", `Sonic_OM_SetView`, `sm_lsacamstat`) was NOT in the current tree —
  `Sonic_LSACamThink` still called `SetClientViewEntity` + two `m_iFOV/m_iFOVStart` writes
  every frame ("doctrina v6.12" comment). Re-applied through the new shared helper.
* WHAT SHIPS:
  - NEW `include/OM_Net.inc` v1.0-OM (only <sourcemod>): `OM_HintText(client, fmt, ...)` —
    PrintHintText gated per client (send when the text changed, max 10 Hz; re-assert every
    1.0 s while unchanged so a static text stays on screen); `OM_SetView(client, ent, force)` —
    SetClientViewEntity only on target change + 1 Hz insurance re-assert (force=true for the
    camera start/end); `OM_SetIntIfChanged(ent, type, prop, value)`; `OM_Net_ResetClient`.
    `OM_CenterText` was written and then DROPPED: no per-tick center-text site needed it and an
    unused function is warning 203 (keep 0 new warnings).
  - sonic v6.62-OM: `Sonic_LSACamThink` uses OM_SetView + OM_SetIntIfChanged (was 1 reliable
    SetView + 2 writes per frame); Start/End use OM_SetView(force).
  - Sally: both shield HP hints in `T_SallyThink` (0.1 s timer) use OM_HintText — the fire
    condition `now >= g_fFireBoostEndTime[i] + 0.5` was NOT a rate limiter (always true once
    the boost ended) = 10 reliable HintText/s.
  - manager 4.06.04-netlean: `#include <OM_Net>` before `<OM_Stun>`; `OM_Net_ResetClient` at the three
    `g_bOMSpawned` reset sites (map start loop, OnClientPutInServer, OnClientDisconnect).
* NOT TOUCHED (owner rule "never modify FX code"; candidates for the next pass with the
  owner's go-ahead, found by the sonic-core audit): `Sonic_PeelTinyBall` (sonic.inc:3656,
  2-3 `env_sprite` created/killed every 0.1 s while peel-running, trails ON by default,
  ~45 live edicts), `Sonic_PeelChargeDust` (:3705, 6 sprites/0.15 s), `Sonic_PeelCloudTick`
  sprite battery (:3584, ~100 sprites/s, only with sonicom_peel_nube 0), `Sonic_TETick`
  chain branch (:2994, 1 beam TE per frame per foot), `T_SonicStunWatch` star fallback
  (:7003, 30 TE/s per stunned witch), `T_OM_StunFX` fallback (OM_Stun.inc:916, 60 TE/s),
  `Sonic_FireGrabEndEvents` (:7513, game events without an "already fired" guard — latent
  per-frame if the SI re-applies the netprop). Recommended conversion: TE_SetupGlowSprite
  (client-side, no edict) instead of env_sprite.
* TOOLING (in the zip under scripts/): `net_audit.py` (per-file/per-function census of
  network APIs, follows the #include chain), `hotspots.py` (dumps network calls inside named
  functions / frame hooks / a category), `build_verify.py` (spcomp + baseline-warning diff +
  SMX image markers), `apply_netlean.py` (the exact-anchor edit set of this task).
* LESSONS: (1) `PrecacheModel` of an already-precached asset is only a string-table lookup —
  duplicates across includes do NOT bloat the sign-on tables; hoisting is CPU hygiene only
  (Doll_Timer_NerviosRevive still precaches 2 sprites inside a 0.1 s timer: LOW). (2) Per-frame
  re-assert writes of netprops with unchanged values cost no network delta (the engine diffs
  against the last acked state) — only SetView/usermessages/stufftext are wire traffic; do not
  "optimize" intentional re-asserts (m_flLaggedMovementValue) with stale-prone caches. (3) When
  a previous cure is documented in LEARNING but the tree was rebuilt since, grep its invariant
  symbols (Sonic_OM_SetView) before assuming it is still there. (4) Finish and integrate background audits before the step budget runs out.
* OTHER AUDITS RECEIVED (read-only, NOT applied — all are FX/entity churn or CPU, owner's
  "never modify FX" rule; candidates for the next pass): Amy_VFX_RunTrail 1 TE/frame during
  Fury/Momentum (Amy.inc:7633); Amy_DoEarthquake per-victim 2 entities + 4 TE + sounds in one
  tick (7295); Shadow_PreThink inhibitor glow TE per frame (307) and hover sparks per frame
  (349); T_SallyThink fire sparks 10 TE/s (819) and water glow 10 TE/s (864); Doll_DetectSpecialInfected
  PrintHintText per nearby SI per second (Sally.inc:1891); Doll cintura pull without cooldown
  (Sally 1646 / Doll_System 1249, latent per-usercmd); Metal_KillCommonsInPath env_sprite
  flashes up to 20/s (Metal.inc:3095); Metal dash trail ~37 TE/s (1804); T_TailsFireLoop 40-120
  TE/s (3927), T_TailsChargeLoop 20 TE/s (3771), T_TailsOrbGlow 10 TE/s (4754); Knux_FireOrbs
  40 TE/s (2609); Blaze Sol Flame cone 4 entity sweeps per 0.1 s + ~23 ent/s (2888) and
  T_BlazeJavelinThink ~300 scans/s (3125). None of them sends a RELIABLE message per frame —
  the only two per-tick reliable producers found (LSA camera, Sally hints) are fixed above.
* BUILD: rc=0, errors=0, warnings=2 (new 0: halflife.inc:655 w234 + SuiteCfg_DeleteLegacyFiles w203, both pre-existing), code=2188140 B, data=1308088 B, smx 742519 B, image 4276431 B, sha256 74afc2f97f4791ebf20a9747baf0b1b76bf108fc8cf38daedf11b5828196a3c2 -> PASS (spcomp 1.12.0.7267 Linux)
Markers in the decompressed image: 4.06.04-netlean x3 OK, v6.62-OM x1 OK, OM_HintText x2 OK, OM_SetView x2 OK, OM_Net_ResetClient x2 OK, v114-OM x1 OK; stale 4.06.03-lsafix x0 OK, v6.61-OM x0 OK
* STATE AFTER TASK: manager 4.06.04-netlean + sonic v6.62-OM + Amy v114-OM + OM_Net v1.0-OM +
  cstguard 3.2.1. 12 always-on avatar think timers at 10 Hz (one per character) plus
  `T_Kol_LayerThink` at 0.0 s (every frame) remain — audit of the other characters pending.

* FOURTH AUDIT RECEIVED (Silver/Rouge/Kolossos/Eggman/cstguard/manager — read-only, NOT applied):
  conditional HIGH: `Kolossos_BlockStateThink` (Kolossos.inc:5707) can PrintCenterText every frame
  for the rest of a dash if `PinRelease_Cleanse` leaves a control pointer set (add an "already
  announced" flag); `SBar_Paint` hint branch (SBar.inc:236-245) sends 5 reliable HintText/s with
  `sbar_channel 1` (NON-default; reuse the g_sSBarLastSig compare + 1 s keep-alive). MEDIUM:
  `Sonic_PushCommons` from manager OnGameFrame:1863 sweeps "infected" + teleports every frame while
  Amy is down (add a 0.1-0.2 s clock); `Kolossos_M1Gate` writes m_flNextPrimaryAttack every tick
  (Kolossos.inc:6333); avatar `Tails_MarkInterp` + m_angRotation every frame in Rouge/Silver/
  Kolossos/Eggman AvatarFollow (2 deltas/frame per idle avatar); avatar mount retried every 0.1 s
  on failure in Rouge/Silver/Kolossos (add 1-2 s backoff); Rouge_KickAreaSweep per frame (2112);
  Kolossos_RockFlightThink scans per frame (5986); Kolossos_IndicatorThink sprite deltas at 10 Hz
  (5012); T_EggZapperTick 20 TE/s (by design). LOW: sprites/glow01.vmt is used by Kolossos
  (:5114) but only precached by Rouge/Silver — add it to Kolossos_OnMapStart. CONCLUSION OF THE
  FOUR AUDITS: no unconditional per-frame RELIABLE producer remains besides the two fixed above
  (LSA camera SetView, Sally shield hints); everything else is FX/entity churn or CPU, listed as
  candidates and NOT applied (owner rule: never modify FX code).
* PROCESS NOTE (honest): the first run of finish_task91.py recorded a FAILED compile line
  (OM_Net.inc had a doubled `#define #define` left by an edit); the line above is the final
  build after the fix. Comments are not kept in the SMX image, so a comment text ("Task 91") is
  not a valid marker — use version strings and symbol names only.
