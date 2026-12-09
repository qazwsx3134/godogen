# LEVI — HUMANITY'S STRONGEST
## Game Design & Technical Specification

- Version: 0.1.0 (Prototype / Vertical Slice)
- Status: Ready for implementation; balance values and unconfirmed design decisions are provisional.
- Engine: Godot 4.x, GDScript
- Genre: Slingshot Action Roguelite / Arcade
- Target: Single-player, offline, mobile-first controls with desktop mouse support
- Visual target: Pixel Art; prototype uses 2D placeholder graphics

---

## 0. Coding Agent Instructions

Read this entire specification before writing code. The goal is to produce a playable combat prototype, not a complete commercial game.

1. Inspect the existing repository, engine version, project conventions, scenes, and assets. If no project exists, initialize a minimal Godot 4.x project. Do not upgrade an existing compatible Godot version without approval.
2. Treat sections marked **REQUIRED** as product requirements; treat **DEFAULT** values as tunable starting points; treat **DEFERRED** items as outside the current scope.
3. Implement milestones sequentially, keeping the game runnable at the end of each milestone. Start with M1. Do not create all systems in advance or spend time on polished assets before core combat passes its acceptance criteria.
4. Use typed GDScript, small focused scripts, reusable scenes, signals for cross-system events, and Godot Resources for gameplay tuning where useful. Avoid unnecessary frameworks, dependency injection containers, ECS, networking, and speculative abstractions.
5. Preserve existing user code and assets; do not delete unrelated files. Use original placeholders and do not retrieve or redistribute copyrighted official game/anime assets.
6. Maintain `README.md` (run instructions, controls, Godot version), `docs/PROGRESS.md` (completed requirements, tests, blockers, next milestone), and this specification. Record deviations rather than silently changing game rules.
7. After each milestone, run the project and applicable tests if the environment supports them. Report the actual result, files changed, and any unverified visual/device behavior. If Godot is unavailable, clearly say so; do not claim that a runtime test passed.
8. Prioritize a fun launch, legible collision, satisfying impact, and fast retry. Do not implement optional features until their prerequisite milestone is accepted.

## 1. Product vision

A tribute to Levi Ackerman from Attack on Titan. The player launches Levi through crowds of Titans, enjoying increasingly powerful chain kills before facing a giant boss. The fantasy is to become humanity's strongest soldier without having to learn a complicated 3D maneuver system.

References (design inspiration, not assets or implementation to copy): Monster Strike (drag-to-launch, ricochet, penetration, weak points); Angry Birds (simple slingshot); World Flipper (pixel combat presentation); pinball (bumpers, rebound, combo feedback); Vampire Survivors (run-based power growth).

### 1.1 Design pillars — REQUIRED

- One primary interaction: drag in the opposite direction of the intended launch and release.
- Relaxed, satisfying combat; a poor shot should not immediately end a run.
- Semi-real-time: Titans move in normal combat; aiming slows the battlefield substantially; release resumes normal speed.
- One controllable character, Levi. No four-character party, gacha, friendship skills, multiplayer, or turn-based party rotation.
- Ordinary Titans are targets to cut through, not obstacles that constantly interrupt momentum.
- Reflection, penetration and chain pursuit create distinct and readable attack behaviors.
- Start with limited movement/attack capabilities; unlock stronger abilities during a run. Late-game power should be visually apparent.
- Several ordinary enemy waves precede a boss. A boss fight is the climax, not the entire game.

### 1.2 Interpretation of the user's latest instruction

The instruction “一開始不可以轉，到後面解鎖能力” is ambiguous between rotation attacks and airborne steering. For this implementation, use the conservative interpretation below so neither is available at the start:

- Starting Levi can launch, perform a simple directional slash, penetrate ordinary Titans, and reflect off scenery.
- Starting Levi cannot perform an active spinning slash or manually redirect while flying. Reflection from collisions is always allowed; it is not manual steering.
- Unlock spinning slash first, automatic chain pursuit later, then optional active airborne redirection. Spin animation/attack radius and direction-changing are separate capabilities, flags and tuning values.
- If the designer later confirms that “不能轉” only refers to steering, make spinning slash available from the start by changing the initial ability data; do not rewrite the controller.

### 1.3 Unconfirmed defaults, not product commitments

2D fixed arena, portrait-first 9:16 framing, 3 ordinary waves + 1 boss, run-based upgrades, HP/failure rules, exact progression, timing, and numerical balance are prototype defaults. A 3D pixel-rendered presentation and larger scrolling stages remain future options. No public release or commercialization is assumed.

## 2. Scope and gameplay loop

```
Title / Start
  → Wave 1 (ordinary Titans)
  → Upgrade selection / unlock spin
  → Wave 2 (dense crowd)
  → Upgrade selection / unlock pursuit
  → Wave 3 (mixed enemies)
  → Upgrade selection / optional redirection
  → Boss fight
  → Results → Retry / Title
```

Within a wave:

```
READY → AIMING → FLYING → RECOVERING → READY
                    ├─ Pierce enemy / kill → continue
                    ├─ Reflect off wall or bumper → continue
                    ├─ Chain pursuit (if unlocked) → continue
                    └─ Re-aim (if unlocked and charge available) → AIMING
```

A wave is complete only when all scheduled enemies are spawned and defeated. After the current shot settles (or is safely stopped at wave completion), disable gameplay inputs, display upgrade selection, then reset Levi to a safe spawn for the next wave. Never progress twice for the same wave.

## 3. Arena, camera and UI

- DEFAULT: virtual viewport 540×960; fixed orthographic 2D view. Playfield roughly 540×760 with HUD outside the combat boundary. Exact dimensions configurable. Fit/stretch with aspect-ratio preservation; use safe-area padding on mobile when needed.
- Entire arena visible while aiming; camera follows neither every reflection nor every hit. Minor presentation-only shake is allowed; it must not alter gameplay coordinates.
- Rectangular solid boundary, 3–5 circular tree/structure bumpers, spawn areas, player spawn at the bottom. No out-of-bounds loss in MVP.
- Keep character and targets readable: starting Levi body radius ~10 px; normal enemy radius ~18–25 px, boss much larger; collision and visible scale should agree.
- HUD: player HP, wave, remaining Titans, current shot kill combo, gas/flight duration. Air-redirection indicator appears only after unlock. Avoid excessive persistent text.
- Title: Start; in-game: pause; results: cleared/failed, kills, best shot combo, retry. Upgrade screen: 3 options when pool permits, each with a short effect description. No extra menus or accounts.

## 4. Input and state machines

### 4.1 Input — REQUIRED

Mouse left button or first active touch. Do not double-handle emulated mouse events from touch. Convert pointer coordinates to arena coordinates (including viewport stretch and camera transforms). UI consumes its own input.

- READY: press within an expanded hit area around Levi (~40 px logical radius) to capture one pointer.
- AIMING: keep Levi's actual position fixed; drag away to show opposite launch direction and clamped power. Only the pointer that started the gesture controls it. Release launches if distance exceeds dead zone, otherwise cancels.
- FLYING: no drag, steering or boost at the start. After `air_redirect` unlock, a press on Levi with a remaining charge starts re-aim. Temporarily freeze Levi's position and preserve incoming velocity; slow enemies. Valid release spends one charge, changes velocity, preserves current shot combo and remaining gas. Cancel restores incoming velocity without spending the charge. Do not reset per-shot resources.
- RECOVERING: brief ~0.12 s settle window, then READY. No accidental launches from a held pointer.
- Escape, touch cancellation, focus loss and pause must cancel a captured gesture without firing. If paused during re-aim, restore flight on resume (or explicitly cancel to the prior state). Clear captured pointer IDs.

### 4.2 State ownership

`RunDirector`: TITLE, WAVE_ACTIVE, UPGRADE_SELECTION, BOSS_ACTIVE, PAUSED, VICTORY, DEFEAT.

`PlayerController`: READY, AIMING, FLYING, RECOVERING, DISABLED. For AIMING store origin state (READY or FLYING), pointer ID and prior velocity when needed.

RunDirector is the only authority for run transitions. PlayerController is the only authority for player motion/shot transitions. Gameplay input is enabled only during active waves/boss. Terminal state wins over wave progression if triggered in the same simulation tick; document and test this priority. Ignore stale signals after reset.

### 4.3 Semi-real-time clock

Use `_physics_process(delta)` as the simulation tick (60 Hz default). A single `CombatClock` exposes combat delta (`delta * aim_time_scale` while aiming; 0 during hit-stop, pause or upgrade selection; normal otherwise). Apply the scaled delta consistently to enemy movement, attacks, cooldowns, gas drain, and flight. Do not also modify `Engine.time_scale` when using this clock. UI/input and presentation timers use unscaled time, so hit-stop can end and aiming can respond. Pause/upgrade takes precedence over aim/hit-stop. When READY outside aiming, combat time progresses normally.

DEFAULT: aiming time scale 0.08 (8% speed); no hard aiming timeout. Enemy attacks cannot hit Levi while he is aiming in the first prototype, to keep it relaxed. The slow-time assist is deliberate; tune later if exploitable.

## 5. Slingshot movement and collision

### 5.1 Launch / momentum

Launch direction = normalized `(drag_start_world - drag_current_world)`; drag distance clamped to max. Anchor is the actual pointer position on capture (not necessarily player center), so a tap on an offset hit area does not create phantom power. Draw the arrow/trajectory from Levi's center. On initial release, start a new shot ID; reset shot combo, gas, hit bookkeeping and unlocked per-shot charges. Do not reset run totals.

```
strength = clamp((drag_distance - dead_zone) / (max_drag - dead_zone), 0, 1)
launch_speed = lerp(min_launch_speed, max_launch_speed, strength)
velocity = launch_direction * launch_speed
```

During flight, reduce speed using frame-rate-independent damping or deceleration. Clamp to a maximum speed after bonuses. End flight when speed is below threshold or gas is depleted or max flight duration is reached. Settle in a legal position and permit next shot from that position. No character teleport between shots; reset position between waves only.

### 5.2 Collision interactions

| Target | Interaction | Result |
| --- | --- | --- |
| Arena wall | Reflect | Mirror velocity along normal; slight speed loss |
| Tree / bumper | Reflect + boost | Preserve/increase speed, small gas refund; per-bumper cooldown |
| Ordinary Titan | Pierce | Deal damage; do not bounce, apply small speed loss only if configured |
| Abnormal Titan | Pierce + kill bonus | Faster enemy; bonus gas/momentum on kill |
| Armored Titan | Reflect unless vulnerable | Front/armored sector blocks; exposed sector accepts damage |
| Boss | Mixed | Body may reflect; eligible weak point deals damage, phase rules below |

Wall reflection formula: `v = (v - 2 * v.dot(n) * n) * restitution` only if moving into the surface. Prevent repeated collision events while separating. Handle remaining motion within tick, cap impacts/substeps, enforce safe separation. Avoid adding bounce energy every frame while overlapping.

Normal Titans must not stop Levi's solid-body movement. Separate solid collision (walls, bumpers, armored/boss blocker shapes) from damage targets. A high-speed attack must not tunnel through targets without detection. Use swept segment/circle or shape queries between previous and new positions (including each reflected segment); do not rely solely on `Area2D.body_entered` for fast flight. If moving targets require it, use relative motion from previous to current target position. Process hits in path order, stop querying past a solid collision, and deduplicate hits per target per shot with configurable short cooldown for intentional re-hits. Dead targets become non-hittable immediately. Use stable IDs for tie-breaks.

### 5.3 Trajectory preview

Show initial direction and power, plus a dotted short path with up to two predicted solid rebounds. Use the same collision masks, geometry, launch settings and reflection rules as real movement for stationary objects. Preview is approximate for moving enemies and later chain pursuit; never promise a full future route. Do not mutate game state while predicting. Limit preview steps and redraw only on input/geometry changes as needed. Initial M1 may use a direction arrow first, then accurate preview in M2.

## 6. Combat and abilities

### 6.1 Damage and kill chain

- Start: a forward slash hit volume (swept along the path), not a constant full circular aura. Basic ordinary Titans die in one valid starting hit.
- Spin unlock: enable automatic rotating slash during sufficiently fast flight. Use an expanded radial damage volume; render blade arc separately from body collision. No new mandatory attack button.
- Damage formula DEFAULT: `damage = base_damage * speed_multiplier * damage_upgrade_multiplier`; `speed_multiplier = clamp(speed / reference_speed, 0.75, 2.0)`. Apply only during valid attack state. Normal HP should be low enough that starting launch can kill a normal Titan. Weak point bonus is separate.
- Every unique kill increments current shot combo and run kills exactly once. Combo persists through reflections, pursuit, and re-aim; resets only on a new initial launch. Track best shot combo separately.
- Every eligible kill refunds a small amount of gas and boosts speed (capped). Gas is a per-shot flight budget, not a permanent ammo cost. It refills on a new launch. Boss part hits do not count as ordinary kills and do not grant the kill bonus; boss death counts once.
- Chain pursuit is an unlock. On a qualifying kill, choose a living eligible target within radius and angle, reject paths blocked by solid geometry, choose the nearest with deterministic tie-break, then redirect toward it with a bounded speed boost. Respect pursuit cooldown/charges, gas, and flight duration. Never teleport or select an invulnerable/dead target. No valid target = continue current motion unchanged.

### 6.2 Ability progression — REQUIRED behavior

| Ability ID | Initial | Effect / unlock |
| --- | --- | --- |
| `basic_slash` | ON | Directional slash while flying |
| `pierce` | ON | Ordinary enemy penetration |
| `reflect` | ON | Solid reflection |
| `spin_slash` | OFF | Automatic high-speed rotating slash; guaranteed after wave 1 |
| `chain_pursuit` | OFF | Automatic target-to-target pursuit; guaranteed after wave 2 |
| `air_redirect` | OFF | One mid-flight re-aim per shot; offered after wave 3 |
| `gas_efficiency` | OFF | Slower gas drain |
| `blade_reach` | OFF | Larger attack radius, capped |
| `launch_power` | OFF | Higher launch speed, capped |
| `kill_boost` | OFF | Improved kill momentum/gas refund, capped |
| `afterimage` | OFF | Optional future damaging trail (DEFERRED) |

To ensure the prototype demonstrates its growth, grant `spin_slash` and `chain_pursuit` automatically when clearing waves 1 and 2. Show the unlocked ability with a short explanation, plus a separate three-choice minor upgrade selection. After wave 3, offer `air_redirect` and two eligible passive choices; choosing a passive leaves manual steering locked for that run. Debug mode may unlock everything for testing; not available in the regular run. Do not offer duplicate one-time abilities. Numeric upgrades have explicit rank caps and prerequisites. If fewer than three choices remain, show available choices only; no softlock. No meta-progression or save requirement in MVP.

## 7. Enemies, waves and player damage

### 7.1 Enemy behaviors

- Normal: slow movement toward Levi's last/current position, simple wind-up and contact attack, one-hit target, no movement while dead.
- Abnormal: faster movement, telegraphed short dash, higher HP or gas reward; does not need a complex navigation system.
- Armored: exposed rear sector and protected front; front impact reflects, rear slash damages. Orientation must be visible using a sprite/arrow in the prototype. For M3 may substitute a simple static armored object until sector logic is implemented in M4.
- Ordinary enemies should not overlap excessively; use inexpensive separation and spawn spacing. Do not build full navigation/pathfinding for MVP. Enemies do not walk through solid trees/boundaries.

### 7.2 Player survival defaults

Levi has 5 HP, no passive drain. Enemy attacks are visibly telegraphed (0.6 s) before damage. On hit, lose 1 HP and receive 1.5 s invulnerability, with no additional hit from the same attack event. Basic enemy attacks cannot damage Levi during aiming or high-speed attack flight; stationary READY/RECOVERING is vulnerable. Boss attacks can threaten low-speed flight but must preserve a generous escape window. Avoid making standing still lethal in seconds: attack cooldown ~2.5 s, spawn spacing, slow foes. On 0 HP → DEFEAT. Wave clear restores 1 HP up to max (tunable). No limited launch count, energy purchase, or mandatory precision challenge.

### 7.3 Prototype encounter composition

| Wave | Enemies | Purpose |
| --- | --- | --- |
| 1 | 12 normal | Teach launch, reflection, penetration |
| 2 | 24 normal | Show first spin upgrade and larger combos |
| 3 | 24 normal + 6 abnormal + 2 armored | Test pursuit and mixed interactions |
| Boss | 1 boss, optional 4 normal adds (off by default) | Show accumulated abilities and finisher |

Spawn by authored layout with seeded random variation, outside obstacle and player safety radii. If no valid random location after bounded attempts, use a validated fallback slot or delay spawn. Track pending spawns; wave does not clear just because the current living list is empty. Use configurable WaveDefinition data. Enemy count and 3–8 minute run length are test targets, not final balance.

## 8. Boss encounter

First vertical slice: generic giant boss proxy, with presentation inspired by the Beast Titan later. Fixed arena, same launch controls; no separate combat engine.

- Phase 1 (DEFENDED): boss has a solid body blocker and three exposed weak-point targets (e.g. eyes, left/right arm). Place target shapes such that their hit volumes can be reached before the blocker. A valid slash damages the selected point; after all three points are disabled, transition to phase 2. No normal-body HP damage shortcut. A single hit must not count against multiple overlapping targets unless explicitly designed.
- Phase 2 (EXPOSED): boss kneels/exposes a larger nape target. Remove/adjust blockers and make nape physically reachable from at least two tested launch positions. For MVP, vulnerability persists until killed, no punishing timer. One valid nape hit triggers victory finisher.
- Attacks: simple telegraphed sweep with a readable danger region, occasional projectile or adds deferred. During aiming the attack clock slows; attacks respect invulnerability rules. Ensure that boss defenses cannot render the arena unwinnable.
- Finisher: freeze gameplay, short slow-motion/flash/arc cut, boss defeat, results. Visuals only; no additional QTE. Can be skipped by accessibility setting. Score and victory event only once.

Future bosses (DEFERRED): Female Titan, Armored Titan, Beast Titan-specific authored combat patterns and original cinematic artwork. No story recreation or licensed assets in prototype.

## 9. Tuning parameters (DEFAULT, centralize in Resources)

All distances in logical world px; velocities px/s; times in seconds. Initial values require playtesting, not guaranteed balance.

| Parameter | Value |
| --- | ---: |
| Physics ticks | 60 Hz |
| Player body radius | 10 |
| Input hit radius | 40 |
| Drag dead zone / max | 10 / 150 |
| Min / max launch speed | 420 / 1050 |
| Absolute speed cap | 1400 |
| Reference speed | 750 |
| Speed damping (exponential coefficient) | 0.32/s |
| Stop speed | 120 |
| Wall restitution | 0.92 |
| Bumper restitution | 1.08 (cap applied) |
| Bumper gas refund / cooldown | 0.08 / 0.25 s |
| Gas maximum / drain | 1.0 / 0.20 per s |
| Kill gas refund / speed multiplier | 0.10 / 1.05 |
| Max flight duration (combat time) | 12 s |
| Aim time scale | 0.08 |
| Recovery duration | 0.12 s |
| Basic slash reach | 15 |
| Spin radius / minimum speed | 28 / 450 |
| Base damage / normal HP | 2 / 1 |
| Abnormal HP / armored HP | 3 / 4 |
| Per-target rehit cooldown | 0.25 s |
| Pursuit radius / cone (half-angle) | 140 / 65 degrees |
| Pursuit cooldown / max pursuits per shot | 0.15 s / 5 |
| Air redirect charges per shot | 1 |
| Normal / abnormal move speed | 22 / 55 |
| Boss weak-point HP / nape HP | 4 each / 1 |
| Hit-stop normal / elite | 0.025 / 0.06 s |

Air redirect uses the same drag strength mapping, does not replenish gas, and counts toward the existing 12 s shot cap. During re-aim the flight-duration timer advances using combat time even while position is frozen. If the shot cap expires during re-aim, cancel safely into recovery. Max flight cap cannot be extended by kills, boosts, hit-stop, or redirection (hit-stop pauses simulation time). A player can aim before the first shot without consuming gas.

## 10. Game feel and visual direction

Dark muted forest/city palette with olive green, charcoal, warm earth, pale blade arcs and bright steam. Pixel art is a direction, not a requirement for finished artwork at M1. Use original placeholders; no explicit gore needed. Titans vanish into stylized steam/particles; readable silhouettes take precedence over graphic detail.

| Event | Feedback |
| --- | --- |
| Aim | Slow world, arrow, power line, subtle tension sound |
| Launch | Gas burst, trail, cloth/cape motion, whoosh |
| Reflection | Direction change, sparks, short impact cue |
| Kill | Bright slash, steam, brief hit-stop, combo tick |
| Combo thresholds 5/10/20 | Escalating sound pitch and blade arc/trail, not constant screen flashes |
| Spin unlocked | Clear change from directional slash to rotating blades |
| Pursuit | Short cable line and gas burst toward next target |
| Boss weak point | Stronger feedback, disabled indicator |
| Boss defeat | Brief cinematic pause and finisher |

Implement feedback via events; it must never decide damage or modify authoritative collision. Throttle/coalesce hit-stop, particles, sound and shake when multiple kills happen together; repeated kills cannot indefinitely freeze the game. Clamp audio pitch, cap active particles and use pooling only when profiling shows benefit. Options: shake intensity/off, reduced flash, master volume. No audio is required for placeholder physics acceptance, but add original/generated placeholders or clearly licensed sounds for vertical slice.

## 11. Godot implementation architecture

Use 2D gameplay for M1–M6. A later 3D view may map the 2D simulation plane to a 3D world with a fixed camera; don't build a second renderer yet. Do not assume a full 3D physics simulation is necessary.

Suggested repository layout (adapt to existing conventions):

```
project.godot
README.md
docs/
  PROGRESS.md
  SPEC.md
scenes/
  main.tscn
  arena/arena.tscn
  player/levi.tscn
  enemies/titan.tscn
  enemies/boss.tscn
  ui/hud.tscn
  ui/upgrade_panel.tscn
  ui/results.tscn
scripts/
  run/run_director.gd
  run/combat_clock.gd
  run/wave_director.gd
  player/player_controller.gd
  player/launch_input.gd
  combat/attack_resolver.gd
  combat/trajectory_predictor.gd
  combat/ability_runtime.gd
  enemies/titan_controller.gd
  enemies/boss_controller.gd
  presentation/combat_feedback.gd
  data/combat_config.gd
  data/wave_definition.gd
  data/ability_definition.gd
data/
  combat_config.tres
  waves/
  abilities/
assets/placeholders/
tests/
```

Responsibilities:

- `RunDirector`: owns state, health/result lifecycle and restart; composes managers locally rather than making all systems autoloads.
- `CombatClock`: one source of scaled gameplay time; pause and hit-stop coordination. Run-owned; reset every run.
- `PlayerController`: CharacterBody2D with circle collision, motion integration, shot state, gas, momentum and redirection gate. Use `move_and_collide()` with remaining-motion handling for solid collisions. CharacterBody2D is manually controlled; use explicit collision response, not uncontrolled rigid-body bounce.
- `LaunchInput`: input capture, coordinate conversion and aim intent; no damage logic.
- `AttackResolver`: swept hits, damage, target eligibility, deduplication and kill event emission. Pure geometry/formula helpers are testable independently of scenes. Enemy controller owns HP/dead state; resolver calls a damage API returning actual hit/kill result.
- `TrajectoryPredictor`: read-only simulation of stationary solid reflections using shared motion constants/response.
- `AbilityRuntime`: run-local unlock flags and rank effects; per-shot charges reset only on new shot; no global mutable resource state. Use immutable definitions and runtime copies.
- `WaveDirector`: spawn schedule, alive/pending counts, seeded layout, clear notification, safe spawn checks.
- `TitanController` / `BossController`: actor state, telegraphed attack, HP/weak points. No direct UI calls.
- `CombatFeedback` and HUD: listen to events and state snapshots; don't own combat decisions.

### Collision layers (example)

1. `WorldSolid`: boundaries and bumpers; player solid mask includes layer 1.
2. `PlayerBody`: player movement body; enemies may query position without physically pushing it.
3. `EnemyHurtbox`: ordinary enemy target shapes; excluded from player solid mask, included in attack queries.
4. `EnemySolid`: armored/boss blocker; player solid mask includes layer 4. Armored vulnerable-side behavior may be implemented via sector-aware swept collision rules before resolving blocker, not by disabling all collisions indiscriminately.
5. `EnemyAttack`: telegraphed damaging areas; query player only.
6. `BossWeakPoint`: target shapes, processed with attack eligibility rules.

Set masks intentionally and document in project settings. Keep attack radius distinct from movement body radius. Ensure every target has a stable identity independent of pooled/reused nodes.

### Event contract (suggested)

```
shot_started(shot_id, initial_velocity)
shot_finished(shot_id, kills, reason)
player_hit(target_id, damage)
enemy_hit(target_id, damage, hit_position)
enemy_killed(target_id, shot_id, hit_position)
player_hp_changed(current, maximum)
combo_changed(current, best)
gas_changed(normalized_value)
ability_unlocked(ability_id)
wave_started(wave_index)
wave_cleared(wave_index)
boss_phase_changed(phase)
run_finished(result, stats)
```

Signals may be local to relevant owners; no need for a universal event bus. If a hit causes multiple effects, resolve damage/death once, apply kill rewards, update counters, then notify presentation and evaluate transitions at end of tick.

## 12. Quality, tests and performance

Automated checks should use Godot headless scripts or the existing project's test framework. No third-party test dependency is required for MVP. Separate pure math/geometry tests from scene integration. Use deterministic seeded test layouts, and log actual test commands and exit status. Example CLI (adapt executable/path): `godot --headless --path . --script res://tests/run_tests.gd` when that runner has been implemented.

### Required regression scenarios

- Drag left launches right; drag length maps monotonically to speed and respects limits. Tap/cancel/focus loss never launches. UI clicks never fire a shot. Mouse and touch each generate one launch.
- Initial run: spin, auto pursuit and mid-air redirect are unavailable; wall reflection and penetration work. Progression changes only the intended flags.
- Stationary wall reflection preserves tangential component, reverses normal component, applies restitution and never leaves arena. Multiple collisions in a single tick do not get stuck or tunnel.
- Fast traversal through a thin hurtbox registers a hit; a wall in front prevents damage behind it. Rebound path hits are handled in order. Dead enemy never grants a duplicate kill/refund. Multiple distinct kills in one tick each count once.
- Normal Titan is penetrated rather than reflecting player; armored front reflects and exposed side accepts damage. Bumper contact cannot generate unbounded energy. Gas and velocity remain finite and within caps.
- Aim slows enemies/attack timers consistently; release/cancel restores time. Hit-stop ends in real time even while combat delta is zero. Pause/upgrade stops combat and consumes no gas.
- New initial launch resets per-shot combo/gas; re-aim preserves them and spends one charge on valid release only. Cancel does not spend charge. Pursuit chooses eligible target, respects caps and rejects blocked paths.
- No enemies left but pending spawns exist: wave remains active. Upgrade applies exactly once; no input underneath upgrade panel. Restart clears all old enemies, signals, stats, time state and runtime upgrades.
- Boss weak-point phases are physically reachable, victory is emitted once; no normal damage bypass. HP zero fails once; terminal state prevents further spawning/attacks.
- 30 normal enemies + mixed enemies: no obvious persistent frame stalls. Profile on the actual target device later. Aim for 60 FPS at a representative mobile resolution, not a claimed benchmark. Desktop test alone does not establish mobile performance.

### Playtest metrics (manual)

For a fixed 12-enemy layout, measure 10 launches: hits, kills, seconds per shot, idle downtime, trajectory predictability, perceived control and clarity. Initial target: typical successful early shot kills 2–3; upgraded shot 5–10; dense late wave can be cleared in a particularly good shot but is not guaranteed. Typical flight 2–6 s; hard cap 12 s. A miss should enable fast retry. Observe whether the player waits too long with no meaningful action, whether aim is easy on a phone, and whether auto pursuit reduces agency too far. Tune using config, not scattered constants.

## 13. Implementation milestones and gates

| Milestone | Deliverable | Acceptance gate |
| --- | --- | --- |
| M1 — Slingshot playground | Arena, Levi placeholder, input, aim slow clock, launch, damping, wall bounce, retry | Mouse works; touch path implemented/tested where possible; no initial spin/steering; 10 consecutive shots, no stuck/out-of-bounds behavior |
| M2 — Combat feel | Normal targets, swept hit detection, penetration, bumper, gas, combo, trajectory preview, minimal slash/steam feedback | 12 targets; multiple kills per shot; no tunnel/double kill; preview agrees with stationary wall physics; misses recover |
| M3 — Wave loop | Enemy movement, HP/telegraphs, waves 1–3, upgrades, spin and pursuit unlocks | Whole ordinary-wave run playable; slow time works; upgrades change actual behavior and reset on restart |
| M4 — Advanced abilities | Air redirect unlock, abnormal/armored behavior, richer feedback | No initial steering; one valid redirect/shot only after unlock; armored and pursuit rules pass regression checks |
| M5 — Boss vertical slice | Generic giant boss, weak-point phases, finisher, results and retry | Full run from title to boss victory or defeat; boss can be beaten with/without optional redirection; no unwinnable phase |
| M6 — Polish & profiling | Touch layout, readable pixel placeholders, original sound, accessibility, performance and balance | Stable complete run on available desktop; actual mobile test if hardware/export available, otherwise report as unverified; document known issues |

Stop at a playable gate before moving to the next milestone. If asked to deliver the full vertical slice, continue in order and report the last verified milestone. Do not claim completion of later milestones based on scaffolding alone.

## 14. Out of scope / future experiments

- 3D/pixelation rendering, 2D sprite + 3D world, free-camera ODM swing physics, scrolling exploration.
- Multiple heroes, party switching, co-op, PvP, online ranking, login, backend, gacha, monetization, ad SDKs.
- Permanent skill trees, inventory, character cosmetics, save synchronization, procedural campaign, story cutscenes and elaborate boss roster.
- Advanced redirection variants, double boost, trails with damage, physics-heavy dismemberment, destructible buildings.
- Final IP artwork, official logos, music, voice clips, ripped models, public distribution or store launch. A free fan game is not automatically licensed; review rights and permissions before release.

## 15. Design decisions to revisit after testing

1. Does “一開始不可以轉” mean no spin attack, no airborne steering, or both? Current prototype locks both independently.
2. Is automatic pursuit too strong or does it create the intended Monster Strike-like chain satisfaction? Tune eligibility/range/charges before adding new mechanics.
3. Does semi-real-time combat remain relaxing when READY? Adjust enemy speed/telegraphs and aim protection before adding punishment.
4. Should a run be 3 waves + boss, or a longer multi-stage campaign? Choose after measuring session length.
5. Keep 2D or adopt 3D pixelated rendering? Decide only after the 2D combat is fun and legible.
6. Is the upgrade choice system worth its interruptions, or should signature abilities unlock through scripted progression alone?

## 16. Engine references

- Godot stable physics introduction: https://docs.godotengine.org/en/stable/tutorials/physics/physics_introduction.html
- KinematicCollision2D: https://docs.godotengine.org/en/stable/classes/class_kinematiccollision2d.html
- Touch drag input: https://docs.godotengine.org/en/stable/classes/class_inputeventscreendrag.html
- Physics interpolation (optional after core): https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_quick_start_guide.html

Use the installed engine version's documentation for exact APIs.

---

## Initial task to the Coding Agent

> Inspect the repository and this specification. Implement M1 only: a playable Godot slingshot playground with a fixed 2D arena, Levi placeholder, drag-to-launch, aiming time scale, wall reflection, speed decay, recovery, and retry. Do not enable spin attack, pursuit or mid-air direction change at the start. Use configurable parameters, run available smoke/regression tests, update README and docs/PROGRESS.md, and report the exact commands/results and remaining blockers. Keep all later milestones out of scope until M1 is playable and reviewed.
