# TANK ROCK BOUNCE — the L4D2 bounce reference (guide #3 for the LSA flight)

Source: the owner's `l4d_tank_rock_bounce.sp` ("[L4D & L4D2] Tank Rock Bounces" by SilverShot,
v1.1, 27-Jul-2023, 386 lines, uploaded 2026-12-12 with the idea: "al igual que trace tank este
permite a rebotar la roca del tank. aqui la estrategia seria usando la tecerccion del suelo y las
paredes hara que sonic rebote (de manera bastante lebe para evitar que este evite quedarse
atascado. crees que es bueno eh?"). Kept at `/home/z/my-project/upload/l4d_tank_rock_bounce.sp`.
Companion of `LSA_SRB2_REFERENCE.md` (guide #1, the chain) and `TRACEROCK_L4D_REFERENCE.md`
(guide #2, the flight). This is the COMPLETE breakdown so no future chat re-analyzes it.

## 1. What the plugin does

Lets the tank's thrown rock BOUNCE off objects instead of stopping/breaking on the first touch:
world geometry always, plus an optional classname list (default prop_dynamic, prop_physics,
prop_door_rotating, weapon_gascan). Bounces are capped (`repeat`, default 3 — after that the rock
explodes as normal), each bounce scales velocity (`scale`, default 0.75), only rocks moving faster
than `speed` (400) bounce, a chance cvar (default 100%), and `TIME_BOUNCE 0.1` ignores duplicate
touches within 100 ms.

The hook is Left4DHooks (>= 1.134) forwards around the game's OWN rock-touch handling:
`L4D_TankRock_BounceTouch` (pre: return `Plugin_Handled` = "I take this bounce myself") and
`L4D_TankRock_BounceTouch_PostHandled` (post: apply our own bounce). Note the plugin never
blocks the physics — the game's rock touch already knows how to bounce; the forwards just decide
WHETHER, and the post-hook REPLACES the result with the SilverShot math below.

## 2. The bounce math (the recipe — credited to asherkin's [TF2] RocketBounce)

`L4D_TankRock_BounceTouch_PostHandled`, step by step:

1. Read the rock's `m_vecOrigin`, `m_angRotation`, `m_vecAbsVelocity`.
2. **One trace from the rock along its facing** (`TR_TraceRayFilterEx(origin, angles, MASK_SHOT,
   RayType_Infinite, exclude-self)`) — MASK_SHOT hits world AND props (the plugin's bounceable
   list is decided in the pre-forward; the trace just finds the plane).
3. `TR_GetPlaneNormal(trace, normal)` — **the surface normal at the impact, pointing OUT of the
   surface** (toward the tracer).
4. **The specular reflection: `v' = v − 2·(n·v)·n`** — literally: `dot = n·v` (how much of the
   velocity points INTO the wall), `n ×= 2·dot`, `v' = v − n`. The tangential component survives
   untouched; only the into-the-wall component flips. This is THE formula, the same mirror
   reflection of optics.
5. `v' ×= scale` (0.75 default — the liveliness/damping control).
6. `TeleportEntity(rock, NULL_VECTOR, newAngles, v')` — new angles = `GetVectorAngles(v')` so the
   rock FACES where it flies (the trace in step 2 uses angles as the DIRECTION — important: the
   rock's "angles" and its velocity direction are kept in sync).
7. **The de-stick nudge**: `MoveForward(origin, angles, out, 5.0)` with `fDistance *= -1` = move
   the rock 5u BACK along its (pre-bounce) velocity = 5u AWAY from the wall, written straight to
   `m_vecOrigin` (NOT TeleportEntity — the comment: "Setting here instead of TeleportEntity that
   causes a delay to the object in motion"). Reason (comment): "Move away from object, as it can
   cause multiple hits and get stuck" — the rock is already TOUCHING; reflecting velocity alone
   leaves it inside the touch range and it can re-trigger/re-stick.
8. Reset per-rock state on the non-handled post-forward.

Guards worth stealing: **TIME_BOUNCE 0.1s** (multi-touch filter — one wall contact can fire
several touch callbacks), the **repeat cap** (a rock that bounces 3 times is spent), the **min
speed** (a slow rock doesn't bounce — it's landing, not ricocheting), the **per-rock state
arrays** (`g_iBounces[2048]` / `g_fBounce[2048]`, reset on round end / map end).

## 3. The translation into the LSA (what we took, what we changed, and WHY)

The owner's strategy: use the ricochet off floor and walls so the LSA character bounces
("bastante leve" = fairly light) and never grinds stuck. Verdict: YES — it is the missing FIRST
layer: the v6.51 anti-stuck is REACTIVE (it notices the grind after 0.4s), a bounce is PROACTIVE
(it cuts the stick in the SAME frame, before the touch). Implemented in sonic.inc v6.52:

| Piece | The rock plugin | The LSA v6.52 | Why different |
|---|---|---|---|
| The reflection | `v' = v − 2(n·v)n` | **EXACT same** (TR_GetPlaneNormal + the specular formula) | — |
| Timing | POST-touch (Left4DHooks forwards on the game's touch) | **PRE-emptive** (trace the FINAL heading before printing the velocity; if the plane is <40u, reflect NOW) | The LSA flight RE-IMPRINTS velocity every PreThink — it can redirect BEFORE penetration, so it never needs the post-touch recovery |
| The de-stick nudge | +5u back along the old velocity, direct `m_vecOrigin` write | NOT needed | Pre-emptive = never penetrates (also: direct origin writes are fine for a rock prop, not for a player) |
| Damping | `scale 0.75` PER BOUNCE (compounds) | `KEEP 0.85` but ONLY the bounce frame (speed is recomputed from the convar every frame) | "Bastante leve": momentary loss, the attraction re-curves instantly = a soft BANK, not rubber; compounding would starve the chain |
| Trace mask | MASK_SHOT (world + props) | **MASK_SOLID + the homing filter** (players/infected/witch/props transparent) | The LSA body is COLLISION_GROUP_DEBRIS = collides with WORLD ONLY — it must bounce off exactly what physically blocks it, and pass through what it already passes through |
| Multi-touch filter | TIME_BOUNCE 0.1s | same 0.1s cooldown (`g_fSonicLSABounceCd`) | — |
| The cap | `repeat 3` → the rock EXPLODES | `BOUNCE_MAX 4` → every bounce past the budget IS a stuck episode (the v6.51 ladder: detour → skip), respecting the detour window | A character can't explode; and the ping-pong resonance (bouncing between two walls looks like healthy movement to the v6.51 progress detector — 60u per round trip!) is EXACTLY the hole the bounce budget closes |
| Min speed | 400 u/s | n/a | The LSA always flies at convar speed (>= 700) |
| Chance | cvar % | convar `sonicom_lsa_bounce` 0/1 | A kill-switch for live tuning, the suite pattern |

## 4. The anti-stuck architecture as it now stands (3 layers, two signals)

1. **BOUNCE (v6.52, instant)** — the specular reflection of the final heading at <40u from any
   world plane. Handles glancing hits, floors, most pockets: the grind never starts. The
   attraction re-curves toward the target immediately = the "bank shot" navigation the owner
   wants (and it is very Sonic: pinball).
2. **DETECTOR + DETOUR (v6.51, 0.4s)** — for what bouncing can't fix: the slow flush grind
   (sliding parallel along a wall has no normal component to reflect — signal [A]: 0.4s without
   advancing 30u) and the resonance (signal [B]: bounce budget exceeded — the ping-pong the
   progress detector can't see). Both signals now feed ONE factored episode function
   (`Sonic_LSAStuckEpisode`): episodes 1-2 = the 24-probe longest-clear-run detour + kick, episode
   3 = skip (chain moves to the next victim).
3. **SKIP (v6.51)** — the truly unreachable (invisible walls, specials-only holes): the chain
   moves on; no target = clean natural end.

Constants (v6.52): `SONIC_LSA_BOUNCE_DIST 40` / `SONIC_LSA_BOUNCE_KEEP 0.85` /
`SONIC_LSA_BOUNCE_MAX 4` / `SONIC_LSA_BOUNCE_CD 0.1`. Convar: `sonicom_lsa_bounce` (1; 0 = the
v6.51 exact behavior, no bounces). The healthy flight (13 rays, commit doctrine 80/1500,
attraction 0.5→1.0, turn clamp π×1.5, lead) is UNTOUCHED — the bounce only engages within 40u
of a plane, where the old code ground.

Honest note: the plugin's step 2 uses the rock's ANGLES as the trace direction (rocks face where
they fly). Our flight uses the velocity DIRECTION (the heading IS the velocity in this flight) —
same thing, cleaner source of truth. And the plugin's `TeleportEntity` also writes new ANGLES;
we don't (a player's view angles are the camera's business, and the v6.50 chase camera already
follows the velocity).
