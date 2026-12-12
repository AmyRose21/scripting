# TRACEROCK — the L4D2 tracking reference (guide #2 for the LSA)

Source: the owner's `l4d_tracerock.sp` ("tank' trace rock" by Pan Xiaohai, v1.0, 724 lines of
old-style Pawn, uploaded 2026-12-12 — "la 2, la versión mejorada de ese rastreo... trae ese
código necesario de rastreo"). Kept at `/home/z/my-project/upload/l4d_tracerock.sp`.
Companion of `LSA_SRB2_REFERENCE.md` (guide #1, the SRB2 LSA): **guide #1 is the ARCHITECTURE
(the target-chain brain), this file is the FLIGHT (the ray-field steering muscles, already native
SourcePawn for L4D2)**. This is the COMPLETE breakdown so no future chat re-analyzes it.

## 1. What the plugin does

With `l4d_tracerock_chance` (default 30%) a tank's thrown rock becomes a homing missile that
hunts a survivor: it curves around walls, commits when it has line of sight, beeps + hint-warns
the victim once per second ("Warning! Your are locked by tank's rock, Distance: %d" +
`UI/Beep07.wav`), glows (m_iGlowType 3 / glowColorOverride 11111), flies at `l4d_tracerock_speed`
(default 300, min 60) with near-zero gravity, and gives up only when it slows below 50 u/s.

Architecture: `ability_use` ("ability_throw") arms one-shot mode → `OnEntityCreated` sees
`tank_rock` → rolls chance → **1.1 s later** (rock already in flight) hooks `SDKHook_Think` →
`PreThink` runs `TraceMissile(ent, FrameDuration)` every think. `OnGameFrame` computes the real
`FrameDuration` (delta clamped 0.01–0.1 s) — the per-frame time step everything is scaled by.

## 2. The tracking recipe (TraceMissile, step by step)

1. **Bail if slow:** speed < 50 → do nothing (a landed rock stops tracking).
2. **Pick the target (GetEnemy):** among alive enemy-team clients, pick the one with the SMALLEST
   ANGLE between the missile's current heading and the direction to the client (wide cone, 4 rad;
   `GetAngle` = arccos of the dot product). NOT the nearest, NOT a LOS test — the target most
   "in front" of the current heading wins. Distance only matters later (attraction scaling).
3. **Lead prediction:** aim at `enemy_pos + enemy_vel × duration` — the original leads by ONE
   frame only. (Our v6.47 port upgraded this to a cvar: `sonicom_lsa_lead`, default 0.20 s.)
4. **LOS check:** `IfTwoPosVisible` = one ray enemy-eye → missile, MASK_SOLID, survivors pass
   through. Result = `visible`.
5. **The 13-ray obstacle field (CalRay × 13):** from the missile, along the CURRENT heading:
   - 5 orthogonal: front (0,0), up (−90 pitch), down (+90 pitch), left (+90 yaw), right (−90 yaw)
   - 8 diagonals: (±30 pitch, ±45 yaw) grid: (30,0)(30,45)(0,45)(−30,45)(−30,0)(−30,−45)(0,−45)(30,−45)
   Each = `TR_TraceRayFilterEx(pos, heading+offsets, MASK_SOLID, RayType_Infinite, filter)` →
   distance to the first wall. **Survivors are transparent to the rays** (FilterSelfAndSurvivor):
   the missile never dodges the very thing it wants to hit.
6. **THE DOCTRINE — base, the obstacle horizon:** `base = 1500` normally, but **`base = 80` when
   the target is visible**: with LOS only very close walls push (COMMIT to the chase, the
   attraction dominates); blind, every wall within 1500 u pushes (SURROUND the obstacle at all
   costs). This single flip is the plugin's personality.
7. **Repulsion per ray:** direction × `−factor1 × (base − d)/base` with factor1 = 0.2 (clamped
   d ≤ base → force ∈ [−0.2, 0], strongest touching the wall). **The author's 8 diagonals divide
   by their OWN distance instead of by base** (`(base−d)/d`) — that explodes toward ∞ near a wall
   (at d=10, base=80: −1.4 vs the orthogonal −0.2), making the diagonals dominant. Faithful note:
   shipped as-is in the original; our v6.47 port normalized all 13 to `/base` (see §4).
8. **Attraction:** `factor2 × (1000 − min(dist,500))/500` with factor2 = 0.5 → 0.5 far, 1.0 close
   — the pull toward the predicted enemy position GROWS as the distance shrinks.
9. **Sum + steer:** add the 13 repulsions + the attraction, normalize → desired heading. Turn-rate
   limit: `amax = π × duration × 1.5` (π×1.5 ≈ 4.7 rad/s) — the angle to the desired heading is clamped
   to amax, the turn vector is ADDED to the current heading, renormalized, rescaled to speed.
   Result: **smooth pursuit curves, never snap turns** (the same rule as SRB2's LSA_SteerAngle).
10. **Apply:** `SetEntityGravity(ent, 0.01)` + `TeleportEntity(ent, NULL_VECTOR, NULL_VECTOR, vel)`
    — direct velocity write every think, gravity almost off (SRB2's equivalent: MF_NOGRAVITY +
    the 32u hover clamp from guide #1).

## 3. The toolbelt around the recipe (reusable for any L4D2 tracker)

- The filter family `DontHitSelf / +AndPlayer / +AndPlayerAndCI / +AndSurvivor / +AndInfected /
  +AndMissile(prop_dynamic)` — pick what the rays see per purpose.
- `CalRay(pos, angle, pitchOffset, yawOffset, outDir, self, print, flag)` — one ray at a heading
  offset returning distance (and the direction vector for the force math).
- `GetRayHitPos` / `GetRayDistance` — trace + end position + entity index.
- `IfTwoPosVisible(pos1, pos2, self)` — the LOS test.
- Debug trio `ShowLaser / ShowPos / ShowDir / ShowAngle` (laserbeam.vmt beams via TE) — exactly
  how to visualize the 13 rays while tuning.
- The think-hook pattern: hook the missile's own `SDKHook_Think`, unhook when invalid, drive with
  `FrameDuration` from `OnGameFrame` so steering is frame-rate independent.

## 4. Constants and bugs (all in one place)

| Value | Meaning |
|---|---|
| 13 rays: (0,0) (±90,0) (0,±90) + (±30,±45)/(0,±45) grid | the obstacle field |
| base 80 / 1500 | obstacle horizon: visible (commit) / blind (surround) |
| 0.2 / 0.5 | repulsion factor1 / attraction factor2 |
| (1000 − min(d,500))/500 | attraction scaling 0.5→1.0 (closer = stronger) |
| π × duration × 1.5 | per-frame turn clamp (≈1.5 rad/s) |
| 300 (min 60) / <50 | convar speed / bail threshold |
| 1.1 s / 1.0 s | delay after throw before tracking / warning-beep throttle |
| 4 rad | GetEnemy angle cone |

Honest bug notes (keep them in mind when porting): the 8 diagonals' `/d` repulsion (author's copy-
paste bug — our v6.47 port normalized it), the 1-frame-only lead (weak — SRB2 clamps lead_tics to
24; our port's 0.20 s cvar is the sane middle), GetEnemy ignores both distance and LOS (a far
target in front beats a near one at the edge — SRB2 scores proximity AND alignment; for the LSA
re-implementation use the scored search from guide #1 §2 to pick the target, then THIS file's
flight to reach it).

## 5. Translation map — how the two guides compose into the LSA re-implementation

What our REVERTED v6.46/v6.47 already had vs what each guide adds:

| Piece | v6.46/47 (reverted) | Guide #1 (SRB2) | Guide #2 (this file) |
|---|---|---|---|
| target-chain (next target after each hit, timer grows) | NO — single-victim chain | YES — the missing piece §1-2 | — |
| scored target search (proximity + alignment + combo) | NO (used Sonic_ScanHomingTarget) | YES §2 | angle-only GetEnemy (§2.2) |
| acrobatic states (dodge/wall-climb/pit/dive/orbit) | NO | YES §5 table | — (stateless: the field IS the behavior) |
| ray-field evasion | YES — the 13 rays ported from this plugin | — | THE SOURCE (§2.5-7) |
| commit doctrine (base 80/1500 by LOS) | YES (ported) | — | THE SOURCE (§2.6) |
| turn clamp | YES (SONIC_LSA_TURN, ported) | LSA_SteerAngle (same idea) | THE SOURCE (§2.9) |
| lead prediction | YES — sonicom_lsa_lead 0.20 s | lead_tics clamped 24 tics | 1 frame (the weakest form) |
| hover / never touch the ground | NO (used MOVETYPE_FLY + bola) | YES — 32u clamp, P_CheckPosition-validated | gravity 0.01 analog |
| vortex vs bosses | YES (v6.45 homspin, still live) | SPIN_SLASH §7 (same design) | — |
| per-hit reset of the flight brain | n/a | ai = nil fresh per hop | n/a |

Synthesis for the re-implementation (the owner's two guides compose cleanly): **guide #1 decides
WHO and WHEN** (the target-chain: after each hit, the scored search picks the next victim and the
per-hit timer grows with the streak), **guide #2 decides HOW TO FLY THERE** (the 13-ray field +
commit doctrine + turn clamp, already SourcePawn). The reverted v6.47 port proved the flight works
in our suite — the re-implementation's new work is the chain, not the steering.
