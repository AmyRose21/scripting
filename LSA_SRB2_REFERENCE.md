# LSA — THE SRB2 REFERENCE (how the real Light Speed Attack is made)

Source: the owner's RAR "Nueva carpeta (7).rar" (2026-12-12) — an SRB2 character mod ("Modern Amy",
usable also by the skin "Aether"), 12 Lua files, 6,772 lines. Extracted at
`/home/z/my-project/work/lsa_srb2/` (kept between sessions; the RAR is in `upload/`).
This file is the COMPLETE breakdown so no future chat has to re-analyze it. Line numbers below
are the ones in the extracted `.txt` files.

The interesting part is the **Smart LSA v2.0** (the chain attack, "cadencia Frontiers"). The mod also
keeps a CLASSIC system (`lsacharge`/`lsadash`/`lsahoming`/`lsaattack`, Sonic-Adventure-style charge,
guarded in `AmyCustomAction`) whose deep code is NOT in the shared files — only the Smart LSA is.

## 1. The big picture (one activation, end to end)

```
press BT_CUSTOM3 (not while super-chargeable)      MAIN.txt:60-86 / 146-164
  -> if grounded: small hop (momz 10) + S_PLAY_JUMP
  -> smart_lsa.active = true, timer = 90, combo = 0, state = S_PLAY_ROSY_SEARCH
  -> MF_NOGRAVITY on, LSA_EnforceHover every frame
  -> press SPIN again = manual cancel (full flag cleanup)
        |
        v
SMARTLSA_THINKER (every PlayerThink)              NEWFUNCTIONS 1249-1462
  state ROSY_SEARCH: SmartLSA_Search -> first target?
        no target  -> hop out: S_PLAY_FALL + reverse thrust (10) + full cleanup, LSA ends
        yes        -> ROSY_TRACK, timer=90, mode = "ring" | "enemy"
  state ROSY_TRACK: move to the target every frame
        ring mode  -> ApplyLSARingMovement          (serpentine dash to the ring)
        enemy mode -> ApplyLSAEnemyMovement         (the acrobatic AI brain)
        reach it   -> ExecuteLSAChain               (the hit + chain bookkeeping)
                       -> next target found? ROSY_TRACK again (chain continues)
                       -> none? hop out + cleanup, LSA ends
  every frame: timer--, stuck-detection (moved < 5u = stuck_frames++)
```

The chain NEVER touches the ground: `MF_NOGRAVITY` + `LSA_EnforceHover` (min 32u above floor).
Time budgets: first target 90 tics; after each hit the timer RESETS to `min(90 + combo*10, 160)`
— the chain lives as long as it keeps hitting (Frontiers cadence).

## 2. Target search — `SmartLSA_Search` (NEWFUNCTIONS 394-526)

Phase 1 (collect, max 24 candidates): `searchBlockmap` around the player, each object must be
- a ring/coin/blue sphere/team ring/token/emblem (`IsRingType`), alive; OR
- an enemy/boss/monitor (`MF_ENEMY|MF_BOSS|MF_MONITOR`), a player in Ringlinger, a turret, an
  `LSA_CustomTargets` entry (statues, Metal Sonic Battle, the EXE, etc.); missiles excluded,
  `health <= 0` excluded (except turret/TNT barrel); AND
- inside the DYNAMIC RANGE: `1800 + min(chain_count, 8) * 100` (max 2600u; the range GROWS with
  the chain), halved distance for enemies; AND
- in the 90° cone in front (drawangle) OR closer than 200u; AND
- with LINE OF SIGHT (`P_CheckSight`).

Phase 2 (score, pick the max):
```
score = (range - dist)                          -- closer = better
      + 300                     if angle_diff < 45°    -- front alignment bonus
rings :  + neighbors * 120      (other ring candidates within 350u = the LINE/cluster of rings
                                 has priority, "like the real Light Speed Dash")
enemies: + combo_hits * 90      (an active streak makes enemies bind the offensive chain)
        + 150 + combo*40        if MF_BOSS
        - 250                   if dist > 900u and combo >= 2 (far lone rings lose to streaks)
```

## 3. Target classification — `LSATargetAction` (NEWFUNCTIONS 127-195)

On the hit, each target gets ONE of four verbs — this is the anti-stall doctrine (never try to
destroy the indestructible):
- `"destroy"` → `P_DamageMobj` (normal enemies/bosses with health)
- `"kill"`    → `P_KillMobj`   (monitors: break and drop contents)
- `"interact"`→ no damage, effect only (statues, gargoyle, the boss shield, indestructible turret) —
  the chain just moves on
- `"skip"`    → dead/misflagged scenery: go to the next target immediately

## 4. Ring mode — `ApplyLSARingMovement` (NEWFUNCTIONS 531-597)

- Speed 75u/tic (95 super). Approach: horizontal + z/2 vertical, velocity halves toward the
  destination each frame (smooth arrival).
- SERPENTINE: with AI on, the heading oscillates `target_ang + sin(t*20°)*25°` (a soft zig-zag
  drawn by `style_timer`); CLASSIC toggle (`smart_lsa_enabled`) = straight line.
- ANTI-STUCK "phantom pass": >2 stuck frames → `MF_NOCLIPHEIGHT` (floors/ceilings still solid —
  bars and gratings can be passed, NO `MF_NOCLIP` ever: full noclip = quicksand through floors)
  + `MF2_DONTDRAW` (invisible while phasing), restored when the position is safe again.
- Ghost trail every 2 tics, color by chain: GOLD (0-2) → YELLOW (3-5) → SUPERGOLD2 (6+).
- Stuck >25 frames in ring mode → the LSA ends cleanly.

## 5. Enemy mode — the acrobatic AI brain, `ApplyLSAEnemyMovement` (NEWFUNCTIONS 759-1091)

Per-frame: dist2d/z_dist/total_dist to target, floor distance, stuck, super, combo
(`base_speed = 70 + combo*10`, super 100). TERRAIN is sensed every 3 frames (cache), HAZARDS
every 4 frames (`LSA_DetectHazards` range 180).

**Prediction (AI on):** aim where the target WILL BE — `lead_tics = dist/speed` (clamped 24),
`pred = target.pos + target.mom * lead_tics`, steer to that point. CLASSIC = aim at the body.

**The state table** (priority order, top wins):

| State | Enters when | Moves | Notes |
|---|---|---|---|
| SPIN_SLASH | boss reached (see §7) | orbit the victim | vortex, boss-only |
| DODGE | missile < 80u (30-tic cd) | perpendicular thrust ×1.4 speed | dodges FORWARD-side (cos>0 test) |
| PHANTOM_STEP | stuck + LOS | NOCLIP straight through ×1.2 | black SUBTRACT ghost; ≤15 steps |
| WALL_CLIMB | stuck, no LOS / no LOS state | momx/momy = 0, momz = +40 straight up | exits to DIVE when LOS returns |
| PREDICT_AVOID | wall < 120u ahead | steer to `LSA_FindDetour` angle | orange trail; ≤20 steps |
| JUMP_HOP | pit ahead + floor < 50u | momz +50, thrust predictively | ≤10 steps |
| DIVE | dist > 700u and high above | thrust/2, momz −60 | floor hit → quake+stomp → RICOCHET (momz +70) |
| RICOCHET | after DIVE floor hit | ×1.3 speed thrust | until falling or < 400u → CHASE |
| ORBIT | 300-600u, CHASE, every 25 steps 25% chance, combo < 3 | orbit approach at ±45° | 15 steps → STRIKE |
| STRIKE | dist < 300u | ×1.2 speed thrust at the PREDICTED point | momz = z_dist/2 near, decay far; zoom sfx |
| CHASE | default | smooth steer (`LSA_SteerAngle`, 20/tic) toward predicted point, velocity /4 lerp | the travel state |

Trail colors per state (every 2 tics): cyan default, orange DIVE/RICOCHET, yellow JUMP_HOP,
purple WALL_CLIMB. The hit itself happens in the THINKER, not here: `dist_3d < radii + hit_range`
(150u normal, 190u boss) → §6.

## 6. The hit & the chain — `ExecuteLSAChain` (NEWFUNCTIONS 1096-1244)

```
chain_count++ ; zero the velocity ; stuck_frames = 0
boss        -> StunSystem.Apply(target, 3s) ; (Metal Sonic Battle: direct damage 1 every hit,
               every 3rd hit = crit 3 dmg + 4s stun + gold burst + quake — never wait for STRIKE
               against a fast boss: damage lands ON THE CHAIN, not on arrival)
hit FX      -> sound + shield burst + 4 additive ghost sparks (gold/super)
combo_hits  -> min(combo+1, 10)  (GROWS with the chain, never resets mid-chain — feeds speed,
               search priority AND the ring-trail color)
HUD streak  -> lsa_combo_count++ with 90-tic decay after the last hit
bounce out  -> vertical boost (momz >= hover boost * 2) so the next hop starts airborne
next        -> SmartLSA_Search(ignore the victim just hit)
   found    -> mode ring|enemy, timer = min(90 + combo*10, 160), ai = nil (fresh brain), +12 momz
   none     -> S_PLAY_FALL, momz +8, reverse thrust 10, ALL flags cleaned (see §9), LSA ends
```

Rings on hit: `+1 ring`, `P_KillMobj(ring)`, itemup sfx.

## 7. SPIN_SLASH — the boss vortex (NEWFUNCTIONS 869-920, entry 1367-1417)

Triggered ONLY vs bosses when the strike range is reached: orbit at
`radius = target.radius + 65u` (smoothed /4), `orbit_speed = 40 ANG1/frame`, z eases to the
target's mid-height, drawangle = tangent. Every 3 steps: brake sfx + spark at the target;
**every 12 steps: 1 damage** (i-frames stripped first). Every 5 steps: an expanding wave FX.
The thinker grants +25 tics of timer so the animation completes; after ~20 steps the finisher
massive hit lands (`P_DamageMobj 1` + quake 10 + big flash), then the chain proceeds to the next
target. Non-boss enemies skip the vortex: straight `destroy/kill/interact/skip` on arrival.

## 8. The guidance quad (NEWFUNCTIONS 605-746)

- `LSA_SenseTerrain` (5 samples along the heading, 250u): floor/ceiling distance, on-ground,
  underwater, LOS to target, wall ahead (first non-passable sample), pit ahead (sample floor
  80u+ below and player low), low ceiling (<40u), narrow space, sector specials 5-11 = lava/spike.
- `LSA_FindDetour`: probe ±15/30/45/60/80°, keep the angle with the longest clear run.
- `LSA_DetectHazards`: nearest `MF_MISSILE` within 180u + its angle.
- `LSA_SteerAngle`: turn toward a heading at max rate/frame, 32-bit wraparound.

## 9. The exits & the flag-cleanup doctrine

The LSA ends (always with FULL cleanup — `MF_NOCLIP|MF_NOCLIPHEIGHT` off, `MF2_DONTDRAW` off,
`MF_NOGRAVITY` off, pflags THOKKED/SPINNING/STARTDASH cleared) when: no next target, spin button
pressed, timer out (enemy: stuck >40 or timer ≤2 → back to ROSY_SEARCH), damage taken
(COLLIDE.txt 200-230: hurt/spring/bumper → `AmyYuStopLSA`), carried/nocontrol (excluded at
activation). LESSON (their comment, verbatim): leaving only ONE noclip flag on made Amy fall
through floors afterwards — every exit cleans ALL the flags, and `MF_NOCLIPHEIGHT` (not
`MF_NOCLIP`) is what the phantom pass uses so floors stay solid.

## 10. Camera & presentation

During the LSA the camera slows (`cam_speed 0.03999`, restored to the saved value after) and
pulls out (`camerascale` eases to 35000, back to FRACUNIT after). Entry sounds s3k7e; enemy-track
yells yusfx5+yusfx6 ("Lightspeed Attack!"); ring hops itemup; per-state sprites (LIGH run, FALL,
RUN). The per-player table `smart_lsa` (SETUP.txt:231) = { active, timer, mode, target,
chain_count, stuck_frames, style_timer, acro_style, sound_played } + `ai` created on demand.

## 11. Constants (all in one place)

| Value | Meaning |
|---|---|
| 1800 (+100/hit, max 2600) | search range, grows with the chain |
| 90° cone / 200u / 45°(+300) | candidate filter / any-direction / alignment bonus |
| 24 candidates / 350u / 120 & 90 | cap / ring-cluster range / ring & combo bonuses |
| 150u / 190u | hit range vs enemy / boss |
| 75 / 95 (super) / +10 per combo | ring-dash speed / super / enemy base speed growth |
| 32u / 18u | hover floor height / hover up-boost |
| 90 tics / min(90+combo*10, 160) | first-target budget / per-hit timer (Frontiers cadence) |
| 25 / 40 stuck frames / 5u | ring-mode bailout / enemy-mode bailout / stuck threshold |
| 3 / 4 frames | terrain cache / hazard scan cadence |
| 65u / 40ANG1 / 12 steps / 20 steps | vortex radius pad / orbit speed / damage cadence / finisher |
| 180u / 80u / 30 tics | hazard scan range / dodge trigger / dodge cooldown |
| 90 tics | HUD combo decay after the last hit |
| ±25° sin(t*20°) | the ring-dash serpentine |

## 12. Translation map — SRB2 → our suite (SourcePawn / L4D2)

What the owner's v6.46 LSA was vs what this reference actually does (for the re-implementation):

| SRB2 reference | Our suite equivalent / note |
|---|---|
| `MF_NOGRAVITY` + `LSA_EnforceHover` (32u clamp, P_CheckPosition-validated) | our homing flight = `MOVETYPE_FLY` + the bola; the TANKWAIT re-affirm per tick is the same doctrine |
| `SmartLSA_Search` cone + LOS + scoring | our `Sonic_ScanHomingTarget` (LOS + cone 0.82) has NO scoring: no front bonus, no boss/combo priority, no dynamic range. To match the reference: add the score phase on the candidate list |
| prediction intercept (`pred = pos + mom*lead`) | the v6.47 tracerock port did exactly this (`sonicom_lsa_lead 0.20`) — the owner's revert removed it; this reference CONFIRMS the lead recipe (theirs: clamp 24 tics) |
| `LSA_SenseTerrain` 5 samples + detour angles | the tracerock 13-ray evasion of v6.47 (reverted) is the SAME idea done denser; this reference uses only 10 detour angles and a wall/pit probe |
| `ExecuteLSAChain` (chain grows, timer resets, combo cap 10, HUD streak decay) | our `Sonic_HomChain*` chain: hits fixed by `sonicom_homchain_hits` (4), no combo growth, no per-hit timer reset — the Frontiers cadence (chain continues while targets exist) is the big MISSING piece vs the reference |
| SPIN_SLASH vortex (radius+65, 40ANG1, dmg every 12 steps) | our v6.45 vortex orbit (`sonicom_homspin_*`) — same design, already delivered |
| `LSATargetAction` 4-verb classifier | we have no classifier: the L4D2 equivalents (witch/common/special/tank) are already covered by type checks, but the "interact/skip don't stall the chain" doctrine is worth copying (e.g., a stunned/invulnerable target should `skip`, not eat the timer) |
| full-flag cleanup on EVERY exit | our `Sonic_CancelHoming` already funnels every exit — keep that doctrine |
| cam_speed/camerascale | DONE in v6.50 (Task 65, 2026-12-12): the LSA chase camera — `SetClientViewEntity` (server-side view entity; the L4D2 leaks of the owner confirm the client renders from the view entity's origin+angles, view.cpp 687-701) + an info_target lerped SLOWLY behind the ball (cam_speed) starting at the player's eye (camerascale ease-out), FOV 110 + viewmodel hidden, all restored on every exit. My original note said "client cvars are off-limits server-side" — WRONG: the view-entity path is 100% server-side. Convar `sonicom_lsa_cam` (0 = first person) |

The two big things this reference teaches for the LSA re-implementation: **[1] the chain is a
TARGET-CHAIN, not a fixed hit count** (search the next target after every hit; the timer per hit
grows with the streak; it only ends when no target is found), and **[2] the flight to each enemy
is a small acrobatic FSM** (predict-intercept steering + wall/pit/hazard states), not a straight
auto-guided line. The v6.46/47 attempt had [2] (tracerock) but NOT [1] — it was a single-victim
chain like the homchain.
