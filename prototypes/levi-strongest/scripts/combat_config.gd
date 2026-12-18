class_name CombatConfig
extends Resource
## Spec §9 tuning defaults. Edit data/combat_config.tres in the inspector; values are px, px/s, seconds.

@export_group("Player")
@export var body_radius := 10.0
@export var input_hit_radius := 40.0

@export_group("Launch")
@export var drag_dead_zone := 10.0
@export var drag_max := 150.0
@export var min_launch_speed := 390.0
@export var max_launch_speed := 960.0
@export var speed_cap := 1280.0
@export var reference_speed := 685.0
@export var damping := 0.32
@export var stop_speed := 120.0
@export var max_flight_time := 12.0
@export var recovery_time := 0.12
@export var max_impacts_per_tick := 4

@export_group("Grapple")
## ODM gear (user 2026-12-11): every launch, bounce and air turn first fires a hook straight ahead to the first solid
## (wall, tree, titan body). Levi creeps at `hook_creep` of his speed for `hook_fire_time` while it flies out, then the
## reel and the waist gas pull him at full speed. 0 time = no creep.
@export var hook_fire_time := 0.08
@export var hook_creep := 0.3
## Cable length is finite. If the intended flight line has no solid in reach, the hook searches nearby side angles
## and anchors to the first wall/tree there and swings through the tangent.
@export var rope_max_length := 500.0
@export_range(0.0, 25.0, 1.0) var hook_assist_angle_deg := 8.0
@export_range(0.0, 35.0, 1.0) var rebound_assist_angle_deg := 22.0
@export var hook_assist_width := 48.0
@export var rope_side_angle_deg := 90.0
@export_range(0.0, 1200.0, 10.0) var jet_acceleration := 390.0
@export_range(5.0, 110.0, 1.0) var release_angle_deg := 36.0

@export_group("Surfaces")
@export var wall_restitution := 0.92
## Giant tree = speed bumper: bounce at max(speed * restitution, tree_min_speed), paid with gas. No boost when gas is out.
@export var bumper_restitution := 1.08
@export var tree_min_speed := 850.0
@export var tree_gas_cost := 0.2
@export var bumper_cooldown := 0.25
## Pinball guard: `trap_bounces` impacts within `trap_window` seconds, all within `trap_radius` px of their centre,
## mean Levi is stuck in a pocket (trunk next to a wall, dead-end alley): the shot ends there.
@export var trap_bounces := 6
@export var trap_window := 1.0
@export var trap_radius := 60.0

@export_group("Gas")
## Gas carries over between shots (user decision 2026-12-08, replaces spec §6.1 per-shot refill). Drops refill it.
## At 0 Levi can still launch, but only at min power and without tree boosts.
@export var gas_max := 10.0
@export var gas_drain := 0.20
@export var kill_speed_multiplier := 1.05

@export_group("Blades")
## Sharpness 1 -> 0 per blade; at 0 a spare is swapped in automatically. With no spares the dull blade stays.
@export var blade_wear_per_hit := 0.1
@export var dull_damage_multiplier := 0.4
@export var spare_blades := 4

@export_group("Drops")
@export var pickup_radius := 26.0
@export var gas_pickup_amount := 3.0
@export var normal_gas_drop_chance := 0.3
@export var normal_blade_drop_chance := 0.12
@export var armored_blade_drop_chance := 0.6

@export_group("Time")
@export var aim_time_scale := 0.08
@export var hit_stop_hit := 0.045
@export var hit_stop_kill := 0.07
@export var hit_stop_max := 0.09
@export var hit_stop_cooldown := 0.05

@export_group("Attack")
@export var slash_reach := 15.0
## Basic slash still pierces normal titans but each hit costs this share of speed; spinning pierces for free.
@export var pierce_speed_loss := 0.12
## Titans (30 HP) take several hits (user request 2026-12-07, overrides spec §6.1 one-hit kills); only a hit boosted
## past launch speed by a tree or kills can one-shot.
## damage = base_damage * clamp(speed / reference_speed, 0.75, 2.0): 15 at min launch, 28 at max, 37 at speed cap.
@export var base_damage := 20.0
@export var rehit_cooldown := 0.25

@export_group("Spin skill")
## Spin is an active skill: energy fills from hits and kills; the skill button starts it while flying.
@export var spin_radius := 36.0
@export var spin_duration := 3.0
## Ultimate: the spin bursts forward along the current path, keeps that speed (no damping) and cuts harder.
@export var spin_speed_boost := 1.35
@export var spin_min_speed := 1100.0
@export var spin_damage_multiplier := 1.6
## Cut-in banner: combat runs at `spin_cut_in_scale` for this many real seconds.
@export var spin_cut_in_time := 0.6
@export var spin_cut_in_scale := 0.12
@export var energy_max := 100.0
@export var energy_per_hit := 6.0
@export var energy_per_kill := 14.0

@export_group("Pursuit")
## Grapple pursuit: after a kill, prefer a visible target in the forward cone, reel in faster and home in
## on it for up to `pursuit_hook_time` seconds without damping.
@export var pursuit_radius := 320.0
@export var pursuit_half_angle_deg := 58.0
@export var pursuit_hook_time := 0.6
@export var pursuit_cooldown := 0.15
@export var pursuit_max_per_shot := 5
@export var pursuit_min_speed := 950.0
@export var pursuit_speed_boost := 1.3

@export_group("Survival")
@export var player_max_hp := 5
@export var invulnerable_time := 1.5
## Archero-style chapters: stages do not heal; the angel (stages 2 and 7) offers this many hearts.
@export var angel_heal := 2
@export var spawn_safety_radius := 140.0

@export_group("Enemies")
@export var normal_hp := 30.0
@export var normal_speed := 38.0
@export var abnormal_hp := 60.0
@export var abnormal_speed := 55.0
## Abnormal = moving bumper: bounces Levi like a tree; killing one restores gas and speed.
@export var abnormal_kill_gas := 2.0
@export var abnormal_kill_speed_multiplier := 1.15
## Hardened = reflect type: the armored front bounces Levi unless he is fast enough or comes from the side/back.
@export var armored_hp := 90.0
@export var armored_speed := 22.0
@export var armored_turn_speed := 0.9
@export var armored_front_half_angle_deg := 70.0
@export var armored_break_speed := 865.0
## Titans walk along their facing and turn slowly (rad/s), and only start an attack on Levi in front of them, so
## flanking works. A hit entering from behind (within `nape_half_angle_deg` of the back) is a nape critical.
@export var titan_turn_speed := 1.3
@export var titan_attack_half_angle_deg := 70.0
@export var nape_half_angle_deg := 55.0
@export var nape_damage_multiplier := 2.5
@export var attack_reach := 28.0
@export var attack_windup := 0.6
@export var attack_cooldown := 2.5
## Seconds after spawning before a titan moves or attacks.
@export var spawn_grace := 1.0

@export_group("Boss")
## Phase 1: three weak points (arms, eyes) around a solid body; phase 2: the nape, one hit wins (spec §8).
@export var boss_weak_hp := 80.0
@export var boss_body_radius := 58.0
@export var boss_kneel_radius := 36.0
@export var boss_attack_interval := 3.6
@export var boss_attack_windup := 1.1
@export var boss_attack_radius := 85.0
## Boss attacks also land on a slow flight below this speed (spec §7.2).
@export var boss_vulnerable_speed := 350.0

@export_group("Preview")
@export var preview_rebounds := 2
@export var preview_length := 520.0
