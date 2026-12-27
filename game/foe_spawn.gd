extends RefCounted

const STATS = preload("res://game/stats.gd")
const World = preload("res://game/world.gd")
const Night = preload("res://game/night_butcher.gd")
const Mine = preload("res://game/mine_seeker.gd")
const Mini = preload("res://game/optional_minibosses.gd")
const STAGE_XP_MULTIPLIERS := [1,1,2,2]
const FOE_HP_SCALE := [1.23,1.80,1.96,2.10]
const FOE_DAMAGE_SCALE := [1.35,2.15,2.35,2.48]
const FOE_SPEED_SCALE := [1.14,1.24,1.26,1.27]
const FOE_RECOVERY_SCALE := [0.87,0.82,0.80,0.80]
const REGULAR_FOE_HP_BUMP := 1.05
const REGULAR_FOE_DAMAGE_BUMP := 1.04 * 1.20
const REGULAR_FOE_BODY_SCALE := 0.92

static func populate(world: World, stage: int, foes: Array[Dictionary]) -> void:
	for spawn in world.enemies(stage):
		var e: Dictionary
		match spawn[0]:
			World.NIGHT_BOSS_SPECIES: e = Night.SPEC.duplicate()
			World.CAVE_BOSS_SPECIES: e = Mine.SPEC.duplicate()
			World.PLAINS_MINIBOSS_SPECIES,World.CAVE_MINIBOSS_SPECIES: e = Mini.SPECS[stage].duplicate()
			_: e = STATS.NEUTRALS[spawn[0]].duplicate()
		e.x = float(spawn[1])
		e.y = float(spawn[2])
		e.low = float(spawn[3]) if spawn[3] > 0 else 18.0
		e.high = float(spawn[4]) if spawn[4] > 0 else world.width(stage)-18.0
		e.gold = int(e.get("gold",9+spawn[0]*2))
		e.xp *= STAGE_XP_MULTIPLIERS[stage]
		e.chill = 0.0
		e.mini_boss = spawn[0] in World.EARLY_MINIBOSSES
		e.optional_spawn = e.mini_boss or (spawn.size()>5 and spawn[5]==true)
		e.is_boss = e.mini_boss or spawn[0] in [World.CAVE_BOSS_SPECIES,World.ICE_BOSS_SPECIES,World.NIGHT_BOSS_SPECIES]
		e.mist_life = 0.0
		e.mist_tick = 0.0
		e.boss_mode = "aim"
		e.boss_cast = ""
		e.boss_cast_timer = 0.0
		e.boss_cast_count = 0
		e.hook_phase = ""
		e.hook_frame = 0
		e.marked = 0.0
		e.mark_total = 0.0
		e.mark_bonus = 0.0
		e.rooted = 0.0
		e.root_total = 0.0
		e.combat_id = foes.size()
		e.body_scale = 1.0 if e.is_boss else REGULAR_FOE_BODY_SCALE
		e.h *= e.body_scale
		if e.style in ["dig","slam"]: e.range *= e.body_scale
		# Reference numbers remain in stats.gd; stronger PvE tiers are applied once at spawn.
		var health_bump := 1.0 if e.is_boss else REGULAR_FOE_HP_BUMP
		var damage_bump := 1.0 if e.is_boss else REGULAR_FOE_DAMAGE_BUMP
		e.hp = ceilf(e.hp*FOE_HP_SCALE[stage]*health_bump)
		e.damage_min *= FOE_DAMAGE_SCALE[stage]*damage_bump
		e.damage_max *= FOE_DAMAGE_SCALE[stage]*damage_bump
		e.speed *= FOE_SPEED_SCALE[stage]
		e.recovery *= FOE_RECOVERY_SCALE[stage]
		e.windup = maxf(e.windup,0.46)
		e.max_hp = e.hp
		e.max_mana = e.mana
		e.home = e.x
		e.home_y = e.y
		e.aggro_time = 0.0
		e.returning = false
		e.motion_vx = 0.0
		e.motion_vy = 0.0
		e.drop_y = NAN
		e.drop_dir = 0.0
		e.falling = false
		e.ladder_exit = NAN
		e.landing_pause = 0.0
		e.aim_point = Vector2.ZERO
		e.cooldown = 0.4
		e.wind = 0.0
		e.charge_timer = 0.0
		e.flash = 0.0
		e.facing = -1
		e.aim = -1
		e.alert = false
		e.charge_hit = false
		foes.append(e)
