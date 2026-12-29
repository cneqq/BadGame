extends RefCounted

signal audio_cue(id: String)
signal impact_cue(heavy: bool)

const Spawn := preload("res://game/foe_spawn.gd")
const CreepContact := preload("res://game/creep_contact.gd")
const CreepActions := preload("res://game/creep_behaviors.gd")
const AllyTargets := preload("res://game/human_ally_enemy.gd")
const STATS = preload("res://game/stats.gd")
const World = preload("res://game/world.gd")
const Shop = preload("res://game/shop.gd")
const ShopNext = preload("res://game/shop_next.gd")
const FieldTools = preload("res://game/field_tools.gd")
var tools := FieldTools.new()
const ArenaChallenge := preload("res://game/arena_challenge.gd")
const BloodAltar := preload("res://game/blood_altar.gd")
const DrowBoss := preload("res://game/drow_boss.gd")
const IceIcicle := preload("res://game/ice_icicle.gd")
const MineLift := preload("res://game/mine_lift.gd")
const ManaWell := preload("res://game/mana_well.gd")
const GearDash = preload("res://game/gear_dash.gd")
const Night = preload("res://game/night_butcher.gd")
const Mine = preload("res://game/mine_seeker.gd")
const Butcher = preload("res://game/butcher_player.gd")
const Passives = preload("res://game/hero_passives.gd")
const FLOOR := World.FLOOR
const EliteCreeps := preload("res://game/elite_creeps.gd")
const MARK_DAMAGE := 178.0
const MARK_RANK_DAMAGE := 36.0
const MARK_DELAY := 0.42
const MARK_RADIUS := 150.0
const MARK_BONUS := 0.25
const MARK_RANK_BONUS := 0.05
const MARK_DURATION := 4.0
const MARK_RANK_DURATION := 0.35
const FURY_DAMAGE := 1.18
const FURY_RANK_BONUS := 0.08
const FURY_DURATION := 3.5
const FURY_RANK_DURATION := 0.7
const FROST_DAMAGE := 150.0
const FROST_RANK_DAMAGE := 40.0
const FROST_ROOT := 1.2
const FROST_ROOT_PER_RANK := 0.25
const FROST_SEARCH_RADIUS := 465.0
const FROST_SEARCH_HEIGHT := 150.0
const FROST_TURN_SPEED := 3.8
const FROST_TURN_LIMIT := 0.78
const VOLLEY_DAMAGE := 250.0
const VOLLEY_RANK_DAMAGE := 70.0
const ARCHER_DRAW := 0.09
const ARCHER_PLANT := 0.16
const START_GOLD := 20
const MAX_SKILL_RANK := 6
# Skills grow together through rank VI. The original hero XP curve continues beyond that.
const XP_STEP := [30,50,64,100,140,200,200,210,220,230]
const FOE_STAGGER := 0.18
const FOE_MEMORY_ON_HIT := 9.0
const FOE_ALERT_RANGE := 880.0
const FOE_LEASH := 940.0
const FOE_RETURN_TRIGGER := 925.0
const FOE_REENGAGE_RANGE := 575.0
const PLAYER_JUMP_SPEED := 422.0
const PLAYER_GRAVITY := 1040.0
const PLAYER_SPEEDS := [260.0,228.0,205.0,220.0,265.0]
const SHIELD_ATTACK_INTERVAL := .64
const SHIELD_GUARD_COOLDOWN := 9.0
const SHIELD_GUARD_TIME := 1.8
const SHIELD_GUARD_REDUCTION := .40
const SHIELD_BASH_DAMAGE := 88.0
const PLAYER_HALF := 19.0
const PLAYER_HEIGHT := 55.0

const CreepRide := preload("res://game/creep_ride.gd")
const CreepRoam := preload("res://game/creep_roam.gd")
var creep_ride := CreepRide.new()
var creep_contact := CreepContact.new()
var butcher = Butcher.new()
var passives = Passives.new()
var butcher_chain: Dictionary:
	get: return butcher.chain

func butcher_hook_frame() -> int: return butcher.hook_frame()
func butcher_hook_hand() -> Vector2: return butcher.hand(self)
func butcher_hook_damage(rank:int) -> float: return (96.0+26.0*rank_steps(rank))*(Passives.HEAVY_HOOK_MULT if passives.has("heavy_hook") else 1.0)
func butcher_cleave_damage(rank:int) -> float: return (145.0+38.0*rank_steps(rank))*(Passives.MEAT_CLEAVE_MULT if passives.has("meat_cleave") else 1.0)

var world = World.new()
var next_shop := false
var shop = Shop.new()
var loot = World.LootProps.new()
var _arena_challenge := ArenaChallenge.new()
var _blood_altar := BloodAltar.new()
var _ice_icicle := IceIcicle.new()
var _mine_lift := MineLift.new()
var _swing := World.SwingPlatform.new()
var _crumble := World.CrumbleSlope.new()
var mana_well := ManaWell.new()
var timed_room := World.TimedIceRoom.new()
var _fork:Dictionary={}
var _fork_ice := [World.IceBridge.new(),World.IceBridge.new()]
var _ice_bridge := World.IceBridge.new()
var _ice_slide := World.IceSlide.new()
var haste_left:=0.0
var guard_left:=0.0
var haste_scale:=0.0
var guard_scale:=0.0
var last_supply_effect:=""
var gear_dash := GearDash.new()
var dash_contact_frame := false
var dash_resolved_guard := false # final travel segment, only until this collision pass finishes
var dash_hit_ids: Dictionary[int,bool] = {}
var dash_turn:=0
var dash_attack_queued:=false
func _init(enable_new_shop: bool=false) -> void:
	next_shop=enable_new_shop
	if next_shop: shop=ShopNext.new()

var state := "menu"
const Chapter=preload("res://game/swamp/chapter.gd")
var swamp:Chapter
var boss_line:=-1
var boss_spoken:=false

func start_boss_dialogue()->bool:
	if swamp or boss_spoken or stage<1 or stage>3 or phases.cinematic: return false
	for e in foes:
		if not e.is_boss or e.mini_boss or e.hp<=0 or e.get("mirror",false): continue
		if absf(e.x-p.x)>395 or absf(e.y-p.y)>185: continue
		boss_spoken=true
		boss_line=0
		return true
	return false

var stage := 0
var pending_stage := -1
var mine_boss_defeated := false
var boss_defeated := false # Actual Drow defeat in this run.
var final_boss_defeated := false
const HumanPlayer=preload("res://game/human_player.gd")
var human:=HumanPlayer.new()
var hero := 0
var climbing := false
# Touch: jump at a ladder footing commits to this rail only. Never latch on a walk-by.
var ascent_rail := Rect2()
var dropping_through := false
var arrows: Array[Dictionary] = []
var gate_flash := 0.0
var p := Vector2(130,FLOOR)
var v := Vector2.ZERO
var face := 1
var grounded := true
const Challenge=preload("res://game/challenge.gd")
const GhostTrace=preload("res://game/ghost_trace.gd")
var ghost_trace:=GhostTrace.new()
var ghost_enabled:=false

func replay_seed_for(which:int)->int:
	return int(ghost_trace.best(which,difficulty).get("seed",-1)) if ghost_enabled else -1

func optional_ghost()->Dictionary:
	return ghost_trace.sample(self)

func ghost_replay_active()->bool:
	return ghost_enabled and ghost_trace.replay_active()

var difficulty:=Challenge.NORMAL
var run_kills:=0
var low_hp:=INF
var next_jump:=0.0
var hp := 0.0:
	set(value):
		hp=value
		if value>0: low_hp=minf(low_hp,value)

func attack_clock(dt:float)->float:
	if difficulty==Challenge.EASY: return dt/1.3
	return dt*1.2 if difficulty==Challenge.HARD else dt

func hide_guide(e:Dictionary)->bool:
	if e.wind<=0 or difficulty!=Challenge.NORMAL: return false
	var cast:Dictionary=e.get("creep_cast",{})
	return e.wind>float(cast.get("duration",e.windup))*.75

func hazard_damage(amount:float)->float:
	return amount*.4 if difficulty==Challenge.EASY else amount

func reward_amount(amount: int) -> int:
	return roundi(amount*.75) if difficulty==Challenge.HARD else amount

func reward(amount:int)->void:
	shop.add_gold(reward_amount(amount))

func health_cap()->float:
	return human.max_hp(normal_cap()) if hero==STATS.HUMAN else normal_cap()

func normal_cap()->float:
	return (stats().hp+shop.bonus("max_hp")+butcher_growth)*(.9 if cursed else 1.0)*(.8 if difficulty==Challenge.HARD else 1.0)

var max_hp := 0.0
var mana := 0.0
var max_mana := 0.0
var cooldowns: Array[float] = [0.0,0.0]
var skill_ranks: Array[int] = [1,1]
var hit_cd := 0.0
var attack_anim := 0.0
# Presentation only: does not gate attacks, hits, or projectile flight.
var visual_attack_at := -1.0
var visual_attack_duration := 0.0
var visual_attack_face := 1
var visual_attack_grounded := false
var visual_attack_kind := "attack"
# Cosmetic rotation: never consumed by a rejected tap or by an ability.
var visual_basic_variant := -1
var visual_skill_kind := ""
var visual_skill_at := -1.0
var visual_skill_face := 1
var archer_plant := 0.0
var archer_release := 0.0
var archer_burst: Array[Vector3] = []
var frost_pending_id := -1
var frost_pending_direction := Vector2.RIGHT
var jump_after_arrow := false
var immunity := 0.0
var chill_left := 0.0
var slow := 0.0
var fury := 0.0
var elapsed := 0.0
var kills := 0
var level := 1
var xp := 0
var mana_flash := 0.0
var foes: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var marks: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var night_hook_latched := false
var rupture_left := 0.0
var gust_push := 0.0

func tick_rupture(dt:float, from:Vector2, walking:bool, ascending:bool)->void:
	if rupture_left<=0.0: return
	var fraction:=minf(1.0,rupture_left/maxf(dt,.00001))
	rupture_left=maxf(0.0,rupture_left-dt)
	# Pay no movement damage for the actual dash step, including its final step.
	if dash_resolved_guard: return
	var delta:=p-from
	var distance:=Vector2(delta.x if walking else 0.0,delta.y if ascending else 0.0).length()
	# Ignore teleports, free fall and forced displacement. No extra hit immunity.
	if distance>0 and distance<900.0*dt+1:
		hp=maxf(0.0,hp-distance*fraction*.18*(1.1 if difficulty==Challenge.HARD else 1.0))

const BossPhases = preload("res://game/boss_phases.gd")
var phases := BossPhases.new()
const HiddenHall = preload("res://game/hidden_hall.gd")
var hall := HiddenHall.new()
const Encounter = preload("res://game/encounter.gd")
var encounter := Encounter.new()
var cursed := false
var blessing := ""
var night_stun_left := 0.0
const DIVE_RADIUS:=108.0
var jumped:=false
var diving:=false
var dive_ready:=0.0
var butcher_growth:=0
var hook_bonus:=false
var dive_stun:=0.0
var down_until:=-1.0

func reset_dive()->void:
	jumped=false
	diving=false
	down_until=-1
	dive_stun=0

func can_prime_dive()->bool:
	return elapsed>=dive_ready and state=="combat" and jumped and not grounded and not climbing and not diving and not night_controls_locked()

func press_down()->void:
	if can_prime_dive():
		down_until=elapsed+.55
	else: drop_one_level()

func press_attack()->void:
	if can_prime_dive() and elapsed<=down_until and archer_release<=0 and butcher.action.is_empty():
		cancel_dash()
		down_until=-1
		diving=true
		v.y=maxf(840,v.y)
		audio_cue.emit("swing")
	elif gear_dash.active():
		# A Human charge requires a new press, not an already completed or
		# canceled gesture queued for release after the dash.
		if hero!=STATS.HUMAN: dash_attack_queued=true
	else: attack()

func dive_damage()->float:
	var interval:float=[.30 if fury>0 else .56,.57,.66,SHIELD_ATTACK_INTERVAL,.43][hero]
	if hero==0: interval*=passives.hunter_swing_recovery(hp,max_hp)
	var base:float=(stats().damage_min+stats().damage_max)*.5+shop.bonus("damage")
	if hero==0 and fury>0: base*=fury_damage_multiplier(skill_ranks[0])
	# One hit divided by attacks per second, as in the 10 / 1.1 example.
	return base*interval/basic_attack_rate()

func finish_dive()->void:
	dive_ready=elapsed+5.0
	diving=false
	dive_stun=.30
	var damage:=dive_damage()
	var center:=p-Vector2(0,22)
	for e in foes:
		var at:=foe_center(e)
		if at.distance_squared_to(center)<=DIVE_RADIUS*DIVE_RADIUS and clear_line(center,at):
			harm(e,damage,false,"dive")
			if e.hp>0:
				e.stun=maxf(float(e.get("stun",0.0)),.5)
				e.wind=0.0
				e.charge_timer=0.0
				e.erase("rapid_started_at")
	effects.append({"kind":"dive_wave","pos":p,"life":.32,"amount":0})
	audio_cue.emit("hit")

func aimed_point(origin:Vector2,speed:float)->Vector2:
	var target:=p-Vector2(0,30)
	var lead:=clampf(origin.distance_to(target)/speed+.13,.16,.43)
	target.x=clampf(target.x+clampf(v.x*lead,-97,97),0,width())
	if not grounded: target.y+=clampf(v.y*lead+520*lead*lead,-45,45)
	target.y=minf(target.y,floor_y_at(target.x)-12)
	return target


func night_controls_locked() -> bool:
	return (swamp!=null and swamp.locked()) or phases.cinematic or night_hook_latched or night_stun_left>0.0 or dive_stun>.000001

func begin_night_reel(duration: float) -> void:
	night_hook_latched=true
	night_stun_left=duration+Night.STUN_TIME
	_interrupt_for_night_stun()

func stun_on_night_impact(duration:float)->void:
	night_stun_left=maxf(night_stun_left,duration)
	_interrupt_for_night_stun()

func _interrupt_for_night_stun()->void:
	_crumble.detach(self)
	_swing.detach(self)
	creep_ride.leave(self)
	reset_dive()
	cancel_dash()
	v.x=0.0
	ascent_rail=Rect2()
	climbing=false
	# Cancel uncommitted actions; projectiles that already left the hand continue.
	jump_after_arrow=false
	archer_plant=0.0
	archer_release=0.0
	archer_burst.clear()
	if hero==2 and not butcher.committed: butcher.reset()
	visual_attack_at=-1.0
	visual_attack_duration=0.0
	attack_anim=0.0

func end_night_reel(arrived: bool) -> void:
	night_hook_latched=false
	night_stun_left=Night.STUN_TIME if arrived else 0.0

var rng := RandomNumberGenerator.new()
var elites := EliteCreeps.new()
var combat_solids: Array = []
var creep_pools: Array[Dictionary] = []
var route_edges: Array[Dictionary] = []

func hero_data() -> Dictionary: return STATS.HEROES[hero]
func stats() -> Dictionary: return hero_data().stats
func hero_name() -> String: return hero_data().name
func skill_name(i: int) -> String: return hero_data().skills[i]
func short_skill(i: int) -> String: return hero_data().shorts[i]
func mana_cost(i: int) -> float:
	if hero==STATS.HUMAN: return 65.0 if human.altered and i==0 else 0.0
	var cost: float = hero_data().cost[i]
	if hero==STATS.SHIELDBEARER and i==1 and passives.has("calm_breath"): cost-=10.0
	return cost

func shield_guarding() -> bool:
	var duration := SHIELD_GUARD_TIME + (.7 if passives.has("steady_guard") else 0.0)
	return hero==STATS.SHIELDBEARER and cooldowns[1] > SHIELD_GUARD_COOLDOWN-duration
func rank_steps(rank: int) -> int: return clampi(rank,1,MAX_SKILL_RANK)-1
func fury_damage_multiplier(rank: int) -> float: return FURY_DAMAGE+FURY_RANK_BONUS*rank_steps(rank)
func fury_duration(rank: int) -> float: return FURY_DURATION+FURY_RANK_DURATION*rank_steps(rank)
func mark_bonus_fraction(rank: int) -> float: return MARK_BONUS+MARK_RANK_BONUS*rank_steps(rank)
func mark_duration(rank: int) -> float: return MARK_DURATION+MARK_RANK_DURATION*rank_steps(rank)
func mark_direct_damage(rank: int) -> float: return MARK_DAMAGE+MARK_RANK_DAMAGE*rank_steps(rank)
func frost_root_duration(rank: int) -> float: return FROST_ROOT+FROST_ROOT_PER_RANK*rank_steps(rank)+(Passives.DEEP_FREEZE_TIME if passives.has("deep_freeze") else 0.0)
func frost_damage(rank: int) -> float: return FROST_DAMAGE+FROST_RANK_DAMAGE*rank_steps(rank)
func volley_damage(rank: int) -> float: return (VOLLEY_DAMAGE+VOLLEY_RANK_DAMAGE*rank_steps(rank))*(Passives.VOLLEY_MULT if passives.has("sharp_volley") else 1.0)
func hp_regen() -> float: return stats().hp_regen*(1.0+gear_modifier("hp_regen_bonus"))
func mana_regen() -> float: return stats().mana_regen*(1.0+gear_modifier("mana_regen_bonus"))+(Passives.COLD_FOCUS_REGEN if passives.has("cold_focus") else 0.0)

func has_mana_pool() -> bool:
	return hero!=STATS.HUMAN or human.altered

func missing_mana() -> float:
	if not has_mana_pool(): return 0.0
	var current:=human.usable_mana() if hero==STATS.HUMAN else mana
	return maxf(0.0,max_mana-current)

func restore_mana(amount: float) -> float:
	if amount<=0.0 or not has_mana_pool(): return 0.0
	if hero==STATS.HUMAN:
		var before:=human.usable_mana()
		human.restore_mana(amount)
		mana=human.usable_mana()
		return mana-before
	var before:=mana
	mana=minf(max_mana,mana+amount)
	return mana-before
func width() -> float: return Chapter.LENGTH if swamp else world.width(stage)
func floor_y_at(x: float) -> float: return swamp.floor_at(x) if swamp else world.floor_y_at(stage,x)
func rocks() -> Array: return [] if swamp else world.rocks(stage)
func scaffolds() -> Array:
	if swamp: return swamp.solids()
	var gap=world.short_gap(stage)
	if gap and gap.solid_deck(): return world.scaffolds(stage)+[gap.deck()]
	if stage!=2: return world.scaffolds(stage)
	if _fork.is_empty() and not _ice_bridge.solid() and timed_room.layout.is_empty(): return world.scaffolds(stage)
	var decks:=world.scaffolds(stage).duplicate()
	if _ice_bridge.solid(): decks.append(_ice_bridge.deck())
	for tile in _fork_ice:
		if tile.solid(): decks.append(tile.deck())
	decks.append_array(timed_room.solid_panels())
	return decks

func _escape_steps() -> Array[Rect2]:
	if swamp: return []
	var steps:Array[Rect2]=world.crossing(stage).escape_steps()
	var gap=world.short_gap(stage)
	if gap: steps.append_array(gap.escape_steps())
	return steps

func optional_arena_challenge() -> Dictionary:
	return _arena_challenge.snapshot(self)

func optional_blood_altar() -> Dictionary:
	return _blood_altar.snapshot(self)

func optional_ice_icicle() -> Dictionary:
	return _ice_icicle.snapshot(PLAYER_HALF) if stage==IceIcicle.STAGE else {}

func optional_crumble()->Dictionary: return _crumble.snapshot(elapsed)

func optional_swing()->Dictionary: return _swing.snapshot()

func optional_mine_lift() -> Dictionary:
	return _mine_lift.snapshot() if stage==MineLift.STAGE else {}

func fork_ice_states()->Array:
	var snapshots:=[]
	if stage==2 and not _fork.is_empty():
		for tile in _fork_ice: snapshots.append(tile.snapshot(elapsed))
	return snapshots

func optional_timed_room()->Dictionary:
	var view:=timed_room.snapshot(elapsed) if stage==2 else {}
	if not view.is_empty():view.retry_pending=timed_room.retry_pending(self)
	return view
func timed_room_panels()->Array[Dictionary]: return timed_room.panel_states(elapsed) if stage==2 else []

func optional_ice_bridge() -> Dictionary:
	# Rendering reads a fresh value, never owns the phase or collider.
	return _ice_bridge.snapshot(elapsed) if stage==2 else {}
func ladders() -> Array: return [] if swamp else world.ladders(stage)
func props() -> Array: return world.props(stage)
func gate_x() -> float: return world.gate_x(stage)
func near_ladder() -> bool: return not swamp and world.ladder_for(stage,p) != null
func ascent_candidate():
	if state!="combat" or not grounded or dropping_through: return null
	for rail in ladders():
		var rail_x: float = rail.get_center().x
		if absf(p.x-rail_x)>27.0: continue
		# An angled footing is still enterable from the whole reach of the
		# current jump button, not only the few pixels of matching altitude.
		var on_joined_ground := absf(rail.end.y-floor_y_at(rail_x))<=.08 and absf(p.y-floor_y_at(p.x))<=.08
		if absf(p.y-rail.end.y)<=1.0 or on_joined_ground:
			return rail
	return null

func jump_or_climb() -> void:
	if swamp:
		jump()
		return
	if creep_ride.attached() or _swing.riding or _crumble.standing:
		jump()
		return
	if state!="combat" or night_controls_locked(): return
	if archer_release>0.0:
		jump()
		return
	var candidate=ascent_candidate()
	if candidate!=null and not ascent_rail.has_area():
		audio_cue.emit("rung")
		ascent_rail=candidate
		p.x=ascent_rail.get_center().x
		p.y=ascent_rail.end.y
		climbing=true
		grounded=false
		v=Vector2.ZERO
	else:
		jump()

func _feet_touch_top(r:Rect2) -> bool:
	return absf(p.y-r.position.y)<=0.08 and p.x+PLAYER_HALF>r.position.x+0.02 and p.x-PLAYER_HALF<r.end.x-0.02

func can_drop() -> bool:
	if state!="combat" or night_controls_locked() or dropping_through: return false
	if p.y>=floor_y_at(p.x)-.08: return false
	# A solid lip under the feet wins even if a scaffold shares its edge.
	for rock in rocks():
		if _feet_touch_top(rock): return false
	if climbing and near_ladder(): return true
	if not grounded: return false
	if creep_ride.attached() or _swing.riding or _crumble.standing: return true
	if _mine_lift.player_support() and _feet_touch_top(_mine_lift.deck()): return true
	for deck in scaffolds()+_escape_steps():
		if _feet_touch_top(deck): return true
	return false

func drop_one_level() -> bool:
	if not can_drop(): return false
	_crumble.detach(self)
	_ice_slide.reset()
	_swing.detach(self)
	creep_ride.leave(self)
	ascent_rail=Rect2()
	climbing=false
	grounded=false
	dropping_through=true
	jump_after_arrow=false
	# Select the entered side of *this* one-way surface. From the next tick onwards
	# ordinary gravity and the ordinary (including lower deck) collision pass run.
	p.y+=0.12
	v.y=maxf(52.0,v.y)
	audio_cue.emit("drop")
	return true

func total() -> int: return world.enemies(stage).size()

func has_passive_draft() -> bool:
	return state=="preparing" and pending_stage==stage+1 and pending_stage<World.NAMES.size() and passives.needs_choice(pending_stage)

func passive_draft_options() -> Array[Dictionary]:
	return passives.options(pending_stage) if has_passive_draft() else []

func choose_passive(id: String) -> bool:
	return has_passive_draft() and passives.choose(pending_stage,id)

func active_passive_info() -> Array[Dictionary]:
	return passives.active_info()

func buy(id: String) -> bool:
	if state != "preparing" or pending_stage < 0 or has_passive_draft(): return false
	if not next_shop and pending_stage >= 2 and not shop.is_consumable(id): return false
	if not shop.buy(id): return false
	refresh_equipped_caps()
	return true

func equipment_tier_cap() -> int:
	if state!="preparing": return 1
	if next_shop: return ShopNext.MAX_TIER
	match pending_stage:
		2: return 2
		3: return Shop.MAX_TIER
		_: return 1

func gear_modifier(stat: String) -> float:
	return shop.modifier(stat) if next_shop else 0.0

func basic_attack_rate() -> float: return (1.15 if blessing=="speed" else 1.0)*(1.0+(haste_scale if haste_left>0.0 else 0.0))*(.75 if chill_left>0 else 1.0)

func branch_released(_id: String,_branch: String) -> bool: return true


## Body contact only. No flags that grant protection from damage or scenery.
func gear_dash_active() -> bool: return gear_dash.active() or dash_contact_frame

func has_dash_sigil() -> bool:
	return next_shop and shop.dash_sigil

# Unlike body contact, enemy damage/status must resume as soon as the dash ends.
func combat_hit_blocked() -> bool:
	return immunity>0.0 or (state=="combat" and hero==1 and has_dash_sigil() and (gear_dash.active() or dash_resolved_guard))

func press_gear_dash(direction: int) -> bool:
	if gear_dash.active():
		if direction!=face: dash_turn=direction
		return false
	var allowed:=not diving and state=="combat" and hp>0.0 and not night_controls_locked() and not climbing and not ascent_rail.has_area() and archer_plant<=0.0 and archer_release<=0.0
	var cooldown:=GearDash.COOLDOWN*(ShopNext.SEEKER_DASH_FACTOR if hero==0 and has_dash_sigil() else 1.0)
	if hero==STATS.HUMAN: cooldown*=.45 if passives.has("rift") else .6
	if has_dash_sigil() and shield_guarding(): cooldown=2.5
	if not gear_dash.press(direction,elapsed,allowed,cooldown,hero==STATS.HUMAN and human.altered): return false
	dash_hit_ids.clear()
	var gap=world.short_gap(stage)
	if gap: gap.note_dash(not grounded)
	_swing.detach(self)
	creep_ride.leave(self)
	dash_turn=0
	dash_attack_queued=false
	face=direction
	return true

func clear_dash_taps() -> void: gear_dash.clear_taps()

func cancel_dash() -> void:
	dash_resolved_guard=false
	gear_dash.cancel()
	dash_contact_frame=false
	dash_turn=0
	dash_attack_queued=false

func can_upgrade_item(id: String, branch: String=ShopNext.STANDARD) -> bool:
	if state!="preparing" or has_passive_draft() or not branch_released(id,branch): return false
	if next_shop: return shop.can_upgrade(id,equipment_tier_cap(),0,branch)
	return branch==ShopNext.STANDARD and shop.can_upgrade(id,equipment_tier_cap())

func upgrade_item(id: String,expected_tier: int=0,branch: String=ShopNext.STANDARD) -> bool:
	if not can_upgrade_item(id,branch): return false
	var ok: bool = shop.upgrade(id,equipment_tier_cap(),expected_tier,branch) if next_shop else shop.upgrade(id,equipment_tier_cap(),expected_tier)
	if not ok: return false
	refresh_equipped_caps()
	return true

func refresh_equipped_caps() -> void:
	var cap_hp := max_hp
	var cap_mana := max_mana
	max_hp = health_cap()
	max_mana = stats().mana + shop.bonus("max_mana")
	hp = minf(max_hp,hp+maxf(0.0,max_hp-cap_hp))
	if hero==STATS.HUMAN:
		human.configure_mana_cap(max_mana)
		mana=human.usable_mana()
	else:
		mana = minf(max_mana,mana+maxf(0.0,max_mana-cap_mana))

func use_item(slot: int) -> Vector2i:
	last_supply_effect=""
	if state != "combat" or night_controls_locked(): return Vector2i.ZERO
	var hp_missing:=maxi(0,ceili(max_hp-hp))
	var mana_missing:=ceili(missing_mana())
	var effect := Vector2i.ZERO
	if next_shop:
		if slot<0 or slot>=shop.consumables.size(): return effect
		var id: String=shop.consumables[slot]
		var accepted:=not ((id=="haste_potion" and haste_left>0.0) or (id=="guard_potion" and guard_left>0.0))
		var receipt: Dictionary=shop.consume(slot,hp_missing,mana_missing,accepted)
		if receipt.is_empty(): return effect
		effect=Vector2i(receipt.hp,receipt.mana)
		last_supply_effect=receipt.effect
		if receipt.effect=="attack_speed":
			haste_left=receipt.seconds
			haste_scale=receipt.amount
		elif receipt.effect=="incoming_reduction":
			guard_left=receipt.seconds
			guard_scale=receipt.amount
	else: effect=shop.use(slot,hp_missing,mana_missing)
	if effect.x > 0:
		hp = minf(max_hp,hp+effect.x)
		effects.append({"pos":p-Vector2(0,84),"kind":"heal","life":0.76,"amount":effect.x})
	if effect.y > 0:
		restore_mana(effect.y)
		effects.append({"pos":p-Vector2(0,112 if effect.x > 0 else 84),"kind":"mana","life":0.76,"amount":effect.y})
	if effect!=Vector2i.ZERO or not last_supply_effect.is_empty(): audio_cue.emit("drink")
	return effect

# Direct start remains available for deterministic combat/terrain fixtures.
func start(which: int = 0, explicit_seed: int = -1) -> void:
	setup_run(which,explicit_seed)
	enter_stage()

# Prepare a fresh run, preserving its starting wallet.
func prepare_run(which: int, explicit_seed: int = -1) -> void:
	var chosen_seed:=explicit_seed if explicit_seed>=0 else replay_seed_for(which)
	setup_run(which,chosen_seed)
	if not ghost_trace.begin_run(self,ghost_enabled) and explicit_seed<0 and chosen_seed>=0:
		# A stale layout is not a replay: return to the ordinary random seed.
		setup_run(which,-1)
		ghost_trace.begin_run(self,ghost_enabled)
	foes.clear()
	effects.clear()
	marks.clear()
	bolts.clear()
	creep_pools.clear()
	night_hook_latched=false
	night_stun_left=0.0
	arrows.clear()
	combat_solids.clear()
	route_edges.clear()
	shop.add_gold(START_GOLD)
	pending_stage = 0
	state = "preparing"

func begin_prepared_stage() -> bool:
	if merchant_shop: return false
	if state != "preparing" or pending_stage < 0 or pending_stage >= World.NAMES.size() or has_passive_draft():
		return false
	stage = pending_stage
	enter_stage()
	return true

func setup_run(which: int, explicit_seed: int) -> void:
	cursed=false
	blessing=""
	tools = FieldTools.new()
	ghost_trace.reset_run()
	_crumble.reset()
	_ice_slide.reset()
	_swing.reset()
	creep_ride.reset()
	merchant_shop=false
	gear_dash.reset()
	dash_resolved_guard=false
	dash_hit_ids.clear()
	dash_contact_frame=false
	swamp=null
	butcher_growth=0
	hook_bonus=false
	dive_ready=0
	human=HumanPlayer.new()
	hero = clampi(which,0,STATS.HEROES.size()-1)
	butcher.reset()
	visual_basic_variant = -1
	shop = ShopNext.new() if next_shop else Shop.new()
	shop.equipment_limit=3 if difficulty==Challenge.EASY else 2
	run_kills=0
	low_hp=INF
	next_jump=0
	haste_left=0.0
	guard_left=0.0
	haste_scale=0.0
	guard_scale=0.0
	last_supply_effect=""
	loot.reset()
	mana_well.reset()
	_mine_lift.enter(world,-1)
	_ice_bridge.reset()
	timed_room.reset()
	for tile in _fork_ice: tile.reset()
	_ice_icicle.reset()
	_blood_altar.reset()
	_arena_challenge.reset()
	stage = 0
	mine_boss_defeated = false
	boss_defeated = false
	final_boss_defeated = false
	state = "combat"
	p = Vector2(130,FLOOR)
	v = Vector2.ZERO
	grounded = true
	face = 1
	max_hp = health_cap()
	hp = max_hp
	max_mana = stats().mana
	mana = 0.0 if hero==STATS.HUMAN else max_mana
	cooldowns = [0.0,0.0]
	skill_ranks = [1,1]
	hit_cd = 0.0
	attack_anim = 0.0
	immunity = 0.0
	slow = 0.0
	fury = 0.0
	elapsed = 0.0
	kills = 0
	level = 1
	xp = 0
	mana_flash = 0.0
	if explicit_seed < 0:
		rng.randomize()
	else:
		rng.seed = explicit_seed
	var world_seed := rng.randi() if explicit_seed < 0 else explicit_seed
	world.generate(world_seed)
	passives.reset(hero,world_seed)
	pending_stage = -1

func enter_stage() -> void:
	boss_line=-1
	boss_spoken=false
	human.room()
	phases=BossPhases.new()
	_crumble.enter(world,stage)
	_ice_slide.reset()
	_swing.enter(world,stage)
	creep_ride.reset()
	reset_dive()
	chill_left=0.0
	merchant_shop=false
	rupture_left=0.0
	gust_push=0.0
	var path=world.crossing(stage)
	path.configure(stage,path.origin_x,path.hinge_near)
	creep_contact.reset()
	cancel_dash()
	butcher.reset()
	if stage==1: mine_boss_defeated=false
	pending_stage = -1
	visual_attack_at = -1.0
	visual_attack_duration = 0.0
	visual_attack_face = 1
	visual_attack_grounded = false
	visual_attack_kind = "attack"
	visual_skill_kind = ""
	visual_skill_at = -1.0
	visual_skill_face = 1
	archer_plant = 0.0
	archer_release = 0.0
	archer_burst.clear()
	frost_pending_id = -1
	frost_pending_direction = Vector2.RIGHT
	jump_after_arrow = false
	p = Vector2(130,FLOOR)
	v = Vector2.ZERO
	grounded = true
	climbing = false
	ascent_rail = Rect2()
	dropping_through = false
	face = 1
	kills = 0
	state = "combat"
	gate_flash = 0
	foes.clear()
	effects.clear()
	marks.clear()
	bolts.clear()
	creep_pools.clear()
	night_hook_latched=false
	night_stun_left=0.0
	arrows.clear()
	loot.enter(stage,world.loot_props(stage))
	mana_well.enter(world,stage)
	_mine_lift.enter(world,stage)
	_fork=world.fork_layout(stage)
	timed_room.enter(world.timed_room_layout(stage))
	if stage==2:
		_ice_bridge.enter(world.ice_bridge_layout(stage))
		for i in _fork_ice.size():
			_fork_ice[i].enter({"rect":_fork.decks[i]} if not _fork.is_empty() else {})
		_ice_icicle.enter(world)
	if stage==BloodAltar.STAGE: _blood_altar.enter(world)
	_refresh_combat_geometry()
	tools.enter(self)
	Spawn.populate(world,stage,foes)
	elites.assign(self)
	var candidates:Array=[]
	for foe in foes:
		if foe.is_boss or not EliteCreeps.kind(foe).is_empty() or path.inside(foe.x): continue
		if foe.x>550: candidates.append(foe)
	if not candidates.is_empty():
		var first:=posmod(hash([world.run_seed,stage,"peaceful"]),candidates.size())
		for j in range(0,candidates.size(),5):
			candidates[(first+j)%candidates.size()].peaceful=true
	CreepRoam.assign(self)

	# Keep affix selection, original combat IDs and peaceful rolls intact.
	_arena_challenge.enter(self)
	encounter=Encounter.new()
	hall=HiddenHall.new()
	if next_shop:
		encounter.enter(self)
		hall.enter(self)
	ghost_trace.enter(self)

var merchant_shop:=false
const CABIN_SIDE:=174.0

func cabin_reveal()->float:
	# The doors are on the horizontal route, in the same coordinates as the hero.
	var dx:=absf(p.x-world.cabin(stage))
	return 1.0-smoothstep(CABIN_SIDE+3,CABIN_SIDE+69,dx)

func near_trader()->bool:
	return state=="combat" and grounded and not climbing and not night_controls_locked() and not gear_dash_active() and archer_release<=0 and absf(p.x-world.cabin(stage))<82

func close_merchant()->void:
	if merchant_shop and state=="preparing":
		merchant_shop=false
		pending_stage=-1
		state="combat"

func world_action() -> String:
	if swamp:
		if swamp.locked(): return ""
		if hall.near(self): return "hall"
		if encounter.near(self): return "encounter"
		return ""
	if phases.cinematic: return ""
	if tools.nearby(self): return "take_tool"
	if encounter.near(self): return "encounter"
	if near_trader(): return "merchant"
	if world.crossing(stage).lever(self): return "bridge"
	var gap=world.short_gap(stage)
	if gap:
		var interaction:String=gap.action(self)
		if not interaction.is_empty(): return interaction
	var timed_action:String=timed_room.action(self)
	if not timed_action.is_empty(): return timed_action
	if mana_well.status(self)==ManaWell.READY: return ManaWell.READY
	if World.MineSecretRoom.nearby(self): return World.MineSecretRoom.ACTION
	var action:String=loot.interaction(self)
	if not action.is_empty(): return action
	if _blood_altar.can_use(self): return BloodAltar.ACTION
	if _arena_challenge.can_use(self): return ArenaChallenge.ACTION
	var lift:String=_mine_lift.status(self)
	if lift=="" and hall.near(self): return "hall"
	return "" if lift==MineLift.BOARD_HINT else lift

func mine_lift_boarding_hint() -> bool:
	return _mine_lift.status(self)==MineLift.BOARD_HINT

func interact_world() -> bool:
	if encounter.near(self): return false
	if tools.take(self): return true
	if near_trader():
		_crumble.detach(self)
		_swing.detach(self)
		creep_ride.leave(self)
		merchant_shop=true
		state="preparing"
		pending_stage=stage
		return true
	if world.crossing(stage).lever(self):
		world.crossing(stage).opened=0
		audio_cue.emit("tap")
		return true
	var gap=world.short_gap(stage)
	if gap and gap.use(self): return true
	if timed_room.use(self): return true
	return World.MineSecretRoom.use(self) or mana_well.use(self) or loot.interact(self) or _blood_altar.use(self) or _arena_challenge.use(self) or _mine_lift.use(self)

func near_gate() -> bool:
	if (stage==1 and phases.seeker_active()) or (stage==2 and phases.archer_active()): return false
	return stage+1 < World.NAMES.size() and absf(p.x-gate_x()) < 126.0 and absf(p.y-(FLOOR+world.crossing(stage).depth() if stage==2 else floor_y_at(gate_x())))<100.0

func gate_open() -> bool:
	# Neither the first exit nor normal/optional enemies block onward travel.
	return state == "combat" and stage+1 < World.NAMES.size() and (stage!=1 or mine_boss_defeated) and (stage!=2 or boss_defeated)

func enter_gate() -> bool:
	if not near_gate(): return false
	if not gate_open():
		gate_flash = 1.8
		return false
	ghost_trace.capture(self,true)
	pending_stage = stage+1
	_crumble.detach(self)
	_swing.detach(self)
	creep_ride.leave(self)
	butcher.reset()
	state = "preparing"
	return true

func xp_target() -> int:
	if level > XP_STEP.size(): return 0
	return XP_STEP[level-1]

func gain_xp(amount: int) -> void:
	if amount<=0 or xp_target()==0: return
	xp += amount
	var target := xp_target()
	while target > 0 and xp >= target:
		xp -= target
		level += 1
		# Only the two basic abilities belong to the automatic rank track.
		for i in range(2):
			skill_ranks[i] = mini(skill_ranks[i]+1,MAX_SKILL_RANK)
		audio_cue.emit("level_up")
		target = xp_target()
	if target==0: xp=0

func player_run_speed() -> float:
	var speed:float=human.speed(float(PLAYER_SPEEDS[hero])+shop.bonus("speed"))
	speed*=.85 if difficulty==Challenge.HARD else 1.0
	speed*=1.31 if fury>0 else 1.0
	return speed*(.65 if slow>0 or chill_left>0 else 1.0)

func jump() -> void:
	if difficulty==Challenge.HARD and elapsed<next_jump: return
	if state == "combat" and not night_controls_locked() and (grounded or climbing):
		if archer_release > 0.0:
			jump_after_arrow = true
			return
		archer_plant = 0.0
		_crumble.detach(self)
		_swing.detach(self)
		creep_ride.leave(self)
		ascent_rail = Rect2()
		climbing = false
		jumped=true
		_ice_slide.reset()
		v.y = -PLAYER_JUMP_SPEED
		if difficulty==Challenge.HARD: next_jump=elapsed+1.1
		grounded = false
		effects.append({"pos":p,"kind":"dust","life":0.29,"amount":0})
		audio_cue.emit("jump")

func harm(e: Dictionary, amount: float, amplify: bool = true, shot_kind:String="", shot_dir:Vector2=Vector2.ZERO, critical:=false) -> void:
	if e.hp <= 0.0 or amount <= 0.0 or state != "combat" or phases.protected(self,e): return
	var boosted: bool = amplify and float(e.get("marked",0.0)) > 0.0
	var direct:=_blood_altar.damage_scale(stage,elapsed,shot_kind)
	if cursed: direct*=1.2
	var backstab:=false
	if shot_kind in ["","attack"] and not e.get("peaceful",false):
		var facing:int=e.aim if float(e.get("wind",0.0))>0.0 else e.facing
		var incoming:=shot_dir.x if absf(shot_dir.x)>.05 else signf(e.x-p.x)
		if incoming*facing>.05 and (absf(shot_dir.x)>.05 or absf(e.x-p.x)>10):
			backstab=true
			direct*=1.45 if e.style=="night_butcher" else 1.30
	var dealt: float = EliteCreeps.incoming(e,elapsed,amount * direct * (1.0+float(e.get("mark_bonus",MARK_BONUS)) if boosted else 1.0))
	var before: float=e.hp
	e.hp = maxf(0.0, before-dealt)
	if e.style=="archer_boss" and phases.archer.is_empty() and before>=e.max_hp*.4:
		e.hp=maxf(e.hp,e.max_hp*.4)
	var real_loss:=before-float(e.hp)
	if real_loss>0 and e.is_boss:
		e.returning=false
		e.facing=1 if p.x>=e.x else -1
		e.pursue_until=elapsed+8.0
		e.aggro_time=maxf(e.aggro_time,8.0)
		e.alert=true
	if real_loss>0 and e.get("peaceful",false):
		e.peaceful=false
		e.aggro_time=3.8
		e.alert=true
	if not e.get("elite_add",false) and (shot_kind in ["attack",""] or (hero==STATS.HUMAN and shot_kind in ["fist","charged_fist","snap"])) and real_loss>0.0:
		hp=minf(max_hp,hp+real_loss*gear_modifier("lifesteal"))
	if not e.get("elite_add",false) and real_loss>0.0:
		if shot_kind in ["frost","volley","blood_mark","butcher_hook","butcher_cleave","shield_bash",HumanPlayer.SUMMON_DAMAGE_SOURCE]:
			restore_mana(real_loss*gear_modifier("ability_damage_to_mana"))
	# Only harm() represents a hit by the player. A removed/despawned creep is not a kill heal.
	if e.hp <= 0.0:
		e.slain_by_hero=shot_kind!="loot_blast"
		e.slain_by_kind=shot_kind
		if hero==STATS.HUMAN: human.record_kill(e)
		if shot_kind not in ["passive_mark_burst","loot_blast"] and not e.get("elite_add",false) and passives.has("mark_burst") and float(e.get("marked",0.0))>0.0:
			e.pending_mark_burst=true
	if shot_kind!="passive_bleed":
		e.flash = 0.17
		e.alert = not e.returning
		if not e.returning: e.aggro_time = maxf(e.aggro_time,FOE_MEMORY_ON_HIT)
	var impact := {"pos":foe_center(e),"kind":"damage","life":0.46,"amount":roundi(dealt),"boosted":boosted}
	if not shot_kind.is_empty():
		impact["shot_kind"] = shot_kind
		impact["shot_dir"] = shot_dir
	impact["backstab"]=backstab
	impact["critical"]=critical
	impact["lane"]=0
	for recent in effects:
		if recent.kind=="damage" and recent.life>.27 and Vector2(recent.pos).distance_squared_to(impact.pos)<2500:
			impact.lane = 1 if recent.get("lane",0)==0 else -1
	effects.append(impact)
	if real_loss>0 and shot_kind!="passive_bleed" and absf(e.x-p.x)<540 and (critical or backstab or dealt>=100 or e.hp<=0):
		impact_cue.emit(true)
	if shot_kind!="passive_bleed": audio_cue.emit("hit")

func take_hit(e: Dictionary) -> void:
	if combat_hit_blocked() or state != "combat": return
	_apply_incoming(EliteCreeps.outgoing(e,rng.randf_range(e.damage_min,e.damage_max)),e)
	if e.style == "slam" and e.mana >= 40:
		e.mana -= 40
		slow = 0.78

func take_environment_hit(amount:float) -> void:
	# Same mitigation and i-frames as a combat hit, without a fictitious
	# attacking creep, vampire heal or draw from the combat RNG.
	if immunity <= 0.0 and state=="combat" and hp>0.0 and amount>0.0:
		_apply_incoming(amount,{})

func _apply_incoming(base:float,e:Dictionary) -> void:
	if difficulty==Challenge.HARD and not e.is_empty(): base*=1.1
	if blessing=="armor": base*=.88
	var damage := base*(Passives.IRON_HIDE_MULT if passives.has("iron_hide") else 1.0)
	damage *= (1.0-gear_modifier("incoming_reduction"))*(1.0-guard_scale if guard_left>0.0 else 1.0)
	if not e.is_empty() and shield_guarding():
		damage *= 1.0-SHIELD_GUARD_REDUCTION-.03*rank_steps(skill_ranks[1])
	var before := hp
	hp = maxf(0.0,hp-damage)
	if not e.is_empty(): elites.after_hit(self,e,before-hp)
	immunity = 0.34
	effects.append({"pos":p-Vector2(0,83),"kind":"hurt","life":0.46,"amount":roundi(damage)})
	impact_cue.emit(false)
	audio_cue.emit("hurt")

func show_attack(duration: float, art_kind: String="attack") -> void:
	visual_attack_at = elapsed
	visual_attack_duration = duration
	visual_attack_face = face
	visual_attack_kind = art_kind

func frost_target(origin: Vector2):
	var best = null
	var best_sq := INF
	var best_facing := false
	var radius_sq := FROST_SEARCH_RADIUS*FROST_SEARCH_RADIUS
	for e in foes:
		if e.hp <= 0.0: continue
		var point := foe_center(e)
		var offset := point-origin
		var distance_sq := offset.length_squared()
		if absf(offset.y) > FROST_SEARCH_HEIGHT or distance_sq > radius_sq: continue
		if not clear_line(origin,point): continue
		var in_front := offset.x*face >= -0.02
		# Facing is only a deterministic tie breaker, never a search filter.
		var tie := absf(distance_sq-best_sq) <= 0.001
		if best == null or (not tie and distance_sq < best_sq) or (tie and (in_front and not best_facing or in_front == best_facing and e.combat_id < best.combat_id)):
			best = e
			best_sq = distance_sq
			best_facing = in_front
	return best

func foe_for_arrow(target_id: int):
	if target_id < 0: return null
	for e in foes:
		if e.combat_id == target_id and e.hp > 0.0: return e
	return null

func archer_shot(burst: Array[Vector3],aimed:=false) -> void:
	frost_pending_id = -1
	frost_pending_direction = Vector2(float(face),0)
	if burst[0].y > 0.0:
		var origin := p-Vector2(0,39)
		var aim = frost_target(origin)
		if aim != null:
			var offset := foe_center(aim)-origin
			frost_pending_id = aim.combat_id
			if absf(offset.x) > .02: face = 1 if offset.x > 0 else -1
			if offset.length_squared() > .001: frost_pending_direction = offset.normalized()
	# Name the painted motion without changing the existing projectile or timing.
	var art_kind := "frost" if burst[0].y>0.0 else ("volley" if aimed else "attack")
	show_attack(.43,art_kind)
	if grounded and not climbing:
		visual_attack_grounded = true
		archer_burst.assign(burst)
		archer_plant = ARCHER_PLANT
		archer_release = ARCHER_DRAW
		v.x = 0.0
	else:
		visual_attack_grounded = false
		for a in burst: shoot(a.x,a.y,a.z,art_kind)

func attack() -> void:
	if diving or gear_dash.active(): return
	if state != "combat" or night_controls_locked() or hit_cd > 0.0 or archer_release > 0.0: return
	if hero==STATS.HUMAN:
		if not phases.cinematic and not (swamp and swamp.locked()): human.begin_attack()
		return
	if hero == 2:
		if not butcher.action.is_empty(): return
		hit_cd=.66/basic_attack_rate()
		butcher.begin(self,"attack")
		return
	if hero==STATS.SHIELDBEARER:
		hit_cd=SHIELD_ATTACK_INTERVAL/basic_attack_rate()
		shield_strike(false)
		return
	visual_basic_variant = (visual_basic_variant+1)%3
	if hero == 1:
		attack_anim = 0.16
		hit_cd = 0.57/basic_attack_rate()
		archer_shot([Vector3(rng.randf_range(stats().damage_min,stats().damage_max)+shop.bonus("damage"),0.0,0.0)])
		return
	var recovery_mult: float = passives.hunter_swing_recovery(hp,max_hp)/basic_attack_rate()
	show_attack((.28 if fury>0 else .40)*recovery_mult)
	audio_cue.emit("swing")
	attack_anim = 0.17*recovery_mult
	hit_cd = (0.30 if fury > 0 else 0.56)*recovery_mult
	var swing_bonus := 0.0
	var aim := p - Vector2(0,35)
	for e in foes:
		var ahead: float = (e.x-p.x)*face
		if e.hp > 0 and ahead >= -25 and ahead <= 108 and absf(aim.y-foe_center(e).y) < 76 and clear_line(aim,foe_center(e)):
			if swing_bonus==0.0: swing_bonus=passives.hunter_swing_multiplier()
			harm(e,(rng.randf_range(stats().damage_min,stats().damage_max)+shop.bonus("damage"))*(fury_damage_multiplier(skill_ranks[0]) if fury>0 else 1.0)*swing_bonus,true,"",Vector2.ZERO,swing_bonus>1)
			passives.refresh_bleed(e,elapsed)
			break
	loot.melee(self,aim,face,25.0,108.0,76.0)

func shield_strike(bash: bool) -> void:
	var duration := .36 if bash else minf(hit_cd,.36)
	show_attack(duration,"shield_bash" if bash else "attack")
	attack_anim=duration
	audio_cue.emit("swing")
	var reach := 116.0 if bash else 88.0
	var origin := p-Vector2(0,39)
	for enemy in foes:
		var target := foe_center(enemy)
		var offset := target-origin
		var forward := offset.x*face
		if enemy.hp<=0 or forward < -10.0 or forward > reach or absf(offset.y)>64.0: continue
		if not clear_line(origin,target): continue
		if bash:
			var damage := SHIELD_BASH_DAMAGE+12.0*rank_steps(skill_ranks[0])
			if passives.has("heavy_shield"): damage*=1.25
			harm(enemy,damage,true,"shield_bash")
			if enemy.hp>0 and not enemy.is_boss and not enemy.mini_boss:
				var stun := .55+(.25 if passives.has("shield_bell") else 0.0)
				enemy.stun=maxf(float(enemy.get("stun",0.0)),stun)
		else:
			harm(enemy,rng.randf_range(stats().damage_min,stats().damage_max)+shop.bonus("damage"))
	loot.melee(self,origin,face,10.0,reach,64.0)

func shoot(damage: float, root_seconds: float, spread: float, shot_kind:String="attack") -> void:
	var start := p-Vector2(0,39)
	var direction := Vector2(float(face),0)
	var target_id := -1
	if root_seconds > 0.0:
		direction = frost_pending_direction
		target_id = frost_pending_id
	else:
		var nearest := 490.0
		# Basic and volley trajectory are unchanged: no homing or rear target.
		for e in foes:
			var rel := foe_center(e)-start
			if rel.x*face >= 12 and rel.x*face < nearest and absf(rel.y) <= 100:
				if clear_line(start,start+rel):
					nearest = rel.x*face
					direction = rel.normalized()
	audio_cue.emit("arrow")
	var heading := direction.rotated(spread).angle()
	arrows.append({"pos":start,"vel":Vector2.from_angle(heading)*670.0,"damage":damage,"chill":root_seconds,
		"shot_kind":shot_kind,"root_seconds":root_seconds,"homing":target_id >= 0,"target_id":target_id,"origin":start,"launch_heading":heading,"life":0.78})

func home_frost_arrow(arrow: Dictionary, dt: float) -> void:
	if not arrow.homing: return
	var target = foe_for_arrow(arrow.target_id)
	if target == null:
		arrow.homing = false
		return
	var position: Vector2 = arrow.pos
	var offset := foe_center(target)-position
	if offset.length_squared() < .001 or not clear_line(position,position+offset): return
	# Keep the initial target and finite turning radius; never U-turn if it walks behind the arrow.
	var deviation := clampf(wrapf(offset.angle()-arrow.launch_heading,-PI,PI),-FROST_TURN_LIMIT,FROST_TURN_LIMIT)
	var current: Vector2 = arrow.vel
	var heading := rotate_toward(current.angle(),arrow.launch_heading+deviation,FROST_TURN_SPEED*dt)
	arrow.vel = Vector2.from_angle(heading)*current.length()

func ability(i: int) -> void:
	if diving or state != "combat" or night_controls_locked() or i < 0 or i >= cooldowns.size() or cooldowns[i] > 0.0 or archer_release > 0.0: return
	if hero==STATS.HUMAN:
		human.skill(self,i)
		return
	if hero==2 and not butcher.action.is_empty(): return
	if hero==STATS.SHIELDBEARER and gear_dash.active(): return
	if mana < mana_cost(i):
		mana_flash = 0.55
		return
	mana -= mana_cost(i)
	var rank := skill_ranks[i]
	if hero==STATS.SHIELDBEARER:
		if i==0:
			cooldowns[0]=4.0 if passives.has("well_drilled") else 5.0
			hit_cd=maxf(hit_cd,.36)
			shield_strike(true)
		else:
			cooldowns[1]=SHIELD_GUARD_COOLDOWN
			audio_cue.emit("fury")
		return
	if hero==2:
		butcher.begin(self,"hook" if i==0 else "cleave",rank)
		cooldowns[i]=6.0 if i==0 else 7.0
		return
	if hero == 1:
		attack_anim = 0.22
		if i == 0:
			archer_shot([Vector3(frost_damage(rank),frost_root_duration(rank),0.0)])
			cooldowns[0] = 3.5
		else:
			var damage := volley_damage(rank)
			archer_shot([Vector3(damage,0.0,0.0)],true)
			cooldowns[1] = 7.0
		return
	visual_skill_kind = "fury" if i==0 else "mark"
	visual_skill_at = elapsed
	visual_skill_face = face
	if i == 0:
		audio_cue.emit("fury")
		fury = fury_duration(rank)
		cooldowns[0] = 8.0
	else:
		var center := clampf(p.x+face*128,30.0,width()-30.0)
		marks.append({"x":center,"timer":MARK_DELAY,"radius":MARK_RADIUS,"damage":mark_direct_damage(rank),"duration":mark_duration(rank),"boost":mark_bonus_fraction(rank),"hit":false,"y":p.y})
		cooldowns[1] = 6.8

func advance(dt: float, axis: float, striking: bool, climb_axis: float = 0.0) -> void:
	if state!="combat" or phases.dialogue_ready(): return
	elapsed += dt
	if swamp:
		swamp.tick(self,dt)
		swamp.tick_eruptions(self,dt)
		if state!="combat": return
		if swamp.locked():
			if swamp.done:
				state="won"
				ghost_trace.finish(self)
			else:
				ghost_trace.capture(self)
			return
	if phases.cinematic:
		phases.scene(self,dt)
		ghost_trace.capture(self)
		return
	phases.step(self,dt)
	dive_stun=maxf(0,dive_stun-dt)
	var path=world.crossing(stage)
	var intact_ice:bool=stage==2 and not path.pit()
	if not swamp: path.step(self,dt)
	var gap=null if swamp else world.short_gap(stage)
	if gap:
		gap.return_fx=maxf(0, gap.return_fx-dt)
		if gap.advance_deck(dt): _refresh_combat_geometry()
	if intact_ice and path.pit(): _refresh_combat_geometry()
	for e in foes:
		e.marked = maxf(0.0,e.marked-dt)
		if e.marked <= 0.0: e.mark_bonus = 0.0
		e.rooted = maxf(0.0,e.rooted-dt)
	restore_mana(mana_regen()*dt)
	if hp>0: hp = minf(max_hp,hp+hp_regen()*dt)
	for prop in ["fury","hit_cd","attack_anim","immunity","chill_left","slow","mana_flash","gate_flash","haste_left","guard_left"]:
		set(prop,maxf(0.0,get(prop)-dt))
	for i in range(cooldowns.size()): cooldowns[i] = maxf(0.0,cooldowns[i]-dt)
	var planting := archer_plant > 0.0001
	archer_plant = maxf(0.0,archer_plant-dt)
	var return_time:=0.0 if swamp else maxf(path.return_fx,gap.return_fx if gap else 0.0)
	if planting or diving or night_controls_locked() or return_time>.19: _ice_slide.reset()
	var before_move:=p
	var controlled:=not planting and not night_controls_locked()
	# A touch-triggered ascent moves along its rail with a zero climb axis.
	# Capture it before move() can clear the rail on the last ascent step.
	var auto_ascent:=ascent_rail.has_area()
	var on_rail:=climbing or auto_ascent
	move(dt,0.0 if diving or planting or night_controls_locked() or return_time>.19 else axis,0.0 if planting or night_controls_locked() else climb_axis)
	if gap and gap.recall(self):
		# The bank reset is not voluntary travel and cannot trigger rupture
		# damage merely by teleporting. Preserve the existing fall hit.
		before_move=p
	if (not swamp and maxf(path.return_fx,gap.return_fx if gap else 0.0)>.40) or night_hook_latched:
		reset_dive()
	elif grounded or climbing:
		jumped=false
		down_until=-1
		if diving: finish_dive()
	var voluntary_ascent:=controlled and (auto_ascent or ((on_rail or climbing) and climb_axis!=0))
	tick_rupture(dt,before_move,controlled and (absf(axis)>.05 or dash_contact_frame or tools.active()),voluntary_ascent)
	_update_ice_bridge()
	timed_room.step(self)
	if stage==IceIcicle.STAGE: _ice_icicle.step(self,before_move,dt)
	if archer_release > 0.0:
		archer_release = maxf(0.0,archer_release-dt)
		if archer_release <= 0.0001:
			archer_release = 0.0
			for a in archer_burst: shoot(a.x,a.y,a.z,visual_attack_kind)
			archer_burst.clear()
			if jump_after_arrow:
				jump_after_arrow = false
				jump()
	for i in range(arrows.size()-1,-1,-1):
		var a := arrows[i]
		home_frost_arrow(a,dt)
		var start: Vector2 = a.pos
		a.pos += a.vel*dt
		a.life -= dt
		var point: Vector2 = a.pos
		var delete: bool = a.life <= 0 or a.pos.y > floor_y_at(a.pos.x) or a.pos.x < 0 or a.pos.x > width()
		var travel := segment_limit(start,point)
		if not delete:
			var hit_index := -1
			var hit_progress := travel
			for enemy_index in range(foes.size()):
				var e := foes[enemy_index]
				if e.hp <= 0: continue
				var target := foe_center(e)
				var around := Geometry2D.get_closest_point_to_segment(target,start,point)
				var t := start.distance_to(around)/maxf(0.001,start.distance_to(point))
				if t <= hit_progress and target.distance_to(around) <= arrow_target_radius(e) and clear_line(start,target):
					hit_progress = t
					hit_index = enemy_index
			if loot.arrow(self,start,point,hit_progress+(.000001 if hit_index<0 and travel>=1.0 else 0.0)):
				delete=true
			elif hit_index >= 0:
				var hit_foe := foes[hit_index]
				var shot_kind := str(a.get("shot_kind","attack"))
				var dmg: float = a.damage
				if shot_kind=="attack" and hero==Passives.ARCHER:
					if float(hit_foe.rooted)>0.0 and passives.has("shatter"): dmg*=Passives.SHATTER_MULT
					if passives.has("recover_arrow"): mana=minf(max_mana,mana+Passives.ARROW_MANA)
				var critical:=false
				if shot_kind=="volley":
					dmg*=1.0+.35*clampf(Vector2(a.origin).distance_to(point)/470.0,0,1)
					critical=rng.randf()<.20
					if critical: dmg*=2
				harm(hit_foe,dmg,true,shot_kind,Vector2(a.vel).normalized(),critical)
				if hit_foe.hp > 0.0 and a.root_seconds > 0.0:
					hit_foe.rooted = maxf(hit_foe.rooted,a.root_seconds)
					hit_foe.root_total = hit_foe.rooted
					hit_foe.charge_timer = 0.0
					effects.append({"pos":foe_center(hit_foe),"kind":"frost_hit","life":0.42,"amount":0})
					audio_cue.emit("frost")
				delete = true
		if travel < 1.0: delete = true
		if delete: arrows.remove_at(i)
	if hero==STATS.HUMAN: human.step(self,dt,striking)
	if hero==2: butcher.tick(self,dt)
	if hero!=STATS.HUMAN and (striking or (dash_attack_queued and not gear_dash.active())):
		if not gear_dash.active(): dash_attack_queued=false
		attack()
	for i in range(marks.size()-1,-1,-1):
		var m := marks[i]
		m.timer -= dt
		if m.timer <= 0:
			if not m.hit:
				m.hit = true
				audio_cue.emit("mark")
				m.timer = 0.28
				for e in foes:
					if e.hp > 0 and absf(e.x-m.x) <= m.radius and absf(e.y-m.y) <= 95.0 and clear_line(Vector2(m.x,m.y-29),foe_center(e)):
						# Landing a second mark refreshes the window, never boosts its own damage.
						harm(e,m.damage,false,"blood_mark")
						if e.hp > 0.0:
							e.marked = maxf(e.marked,m.duration)
							e.mark_total = e.marked
							e.mark_bonus = maxf(e.mark_bonus,m.boost)
							effects.append({"pos":foe_center(e),"kind":"blood_apply","life":0.40,"amount":0})
			else: marks.remove_at(i)
	loot.tick(self,dt)
	passives.tick_bleeds(self)
	passives.flush_death_bursts(self)
	# Consume the previous frame of stun after input but before processing a
	# new landing/latch/arrival. Neither frame steals time from the updated status.
	night_stun_left=maxf(0.0,night_stun_left-dt)
	if night_stun_left<.000001: night_stun_left=0.0
	for i in range(foes.size()-1,-1,-1):
		var e := foes[i]
		if e.get("mirror",false): continue
		if not swamp and hp>0 and e.hp>0:
			if e.style=="archer_boss" and phases.archer.is_empty() and e.hp<=e.max_hp*.4:
				phases.begin_interlude(self,e)
				return
			if e.style=="night_butcher" and not e.get("hunt_started",false) and e.hp<=e.max_hp*.5:
				e.hunt_started=true
				phases.begin_interlude(self,e)
				return
		if e.hp <= 0:
			if stage==1 and e.style=="seeker_boss" and not e.get("reborn",false) and hp>0:
				phases.begin(self,e)
				return
			if e.get("event_enemy",false) or e.get("elite_add",false):
				# Summoned helpers never grant gold, XP, kill counters or sustain.
				foes.remove_at(i)
				continue
			if stage==ArenaChallenge.STAGE and e.mini_boss: _arena_challenge.settle(self,e)
			if swamp and e.has("swamp_mutant"):
				var confirmed:bool=swamp.story.confirm_defeat(swamp.token,e)
				if confirmed and swamp.story.phase==swamp.story.Phase.SINKING: bolts.clear()
			elites.on_drop(self,e)
			if stage==1 and e.style=="seeker_boss":
				mine_boss_defeated=true
				rupture_left=0.0
			if stage==2 and e.style=="archer_boss": boss_defeated = true
			if stage==3 and e.style=="night_butcher":
				final_boss_defeated=true
				night_stun_left=0.0
			kills += 1
			gain_xp(e.xp)
			run_kills+=1
			reward(e.gold)
			audio_cue.emit("coin")
			if e.get("slain_by_hero",false) and hp > 0.0:
				if hero==2:
					butcher_growth+=5
					max_hp=health_cap()
				var heal_ratio: float = float(stats().kill_heal)+passives.kill_heal_for(str(e.get("slain_by_kind","")))
				var restored := minf(maxf(0.0,max_hp-hp),max_hp*heal_ratio)
				hp += restored
				if (hero==0 or hero==2) and restored>=.5:
					effects.append({"pos":p-Vector2(0,84),"kind":"heal","life":0.76,"amount":roundi(restored)})
			var body := e.duplicate()
			body.wind = 0.0
			body.charge_timer = 0.0
			body.boss_cast_timer = 0.0
			effects.append({"pos":foe_center(e),"kind":"dissolve","body":body,"size":e.h,"dir":signf(e.x-p.x),"life":.55,"amount":0})
			effects.append({"pos":Vector2(e.x,e.y-foe_hover(e)-85),"kind":"xp","life":0.76,"amount":e.xp})
			foes.remove_at(i)
		elif e.get("elite_add",false) and elites.expired(self,e): foes.remove_at(i)
		elif hero==2 and butcher.holding(e):
			if e.has("mine_cast"): Mine.cancel(e)
			if e.style=="night_butcher": Night.Leap.cancel(e)
			if e.has("creep_cast"): CreepActions.cancel(self,e)
			if e.falling: foe_air(e,e.x,dt,false)
			butcher_chain.pos=foe_center(e)
		elif swamp: swamp.enemy(self,e,dt)
		else: update_foe(e,dt)
	if not phases.mirror.is_empty():
		if phases.archer.hp<=0:
			foes.erase(phases.mirror)
			phases.mirror={}
			phases.rain={}
		else: phases.sync(self)
	encounter.step(self)
	creep_ride.after_foes(self,dt)
	if not swamp: elites.step(self)
	for i in range(bolts.size()-1,-1,-1):
		var bolt := bolts[i]
		if bolt.get("kind","")=="night_chain":
			if Night.projectile(self,bolt,dt): bolts.remove_at(i)
			continue
		if bolt.get("kind","")=="drow_rain":
			if DrowBoss.tick_arrow(self,bolt,dt): bolts.remove_at(i)
			continue
		if bolt.get("kind","")=="creep_spit":
			if CreepActions.spit(self,bolt,dt): bolts.remove_at(i)
			continue
		if bolt.get("kind","")=="creep_feather":
			if CreepActions.feather(self,bolt,dt): bolts.remove_at(i)
			continue
		var tail: Vector2 = bolt.pos
		bolt.pos += bolt.vel*dt
		bolt.life -= dt
		var goal := AllyTargets.point(self,bolt)
		if AllyTargets.id(bolt)>0 and not goal.is_finite():
			bolts.remove_at(i)
			continue
		if bolt.get("kind","")=="gust":
			if bolt.source.hp<=0 or not clear_line(tail,bolt.pos) or bolt.life<=0:
				bolts.remove_at(i)
			elif goal.distance_to(Geometry2D.get_closest_point_to_segment(goal,tail,bolt.pos))<41 and clear_line(tail,goal):
				if not combat_hit_blocked():
					night_stun_left=.72
					DrowBoss.landed_gust(self,bolt.source)
					gust_push=signf(bolt.vel.x)*91.0
					climbing=false
					ascent_rail=Rect2()
					gear_dash.cancel()
					v.x=0
					audio_cue.emit("hit")
				bolts.remove_at(i)
			continue
		if not clear_line(tail,bolt.pos):
			bolts.remove_at(i)
		elif goal.distance_to(Geometry2D.get_closest_point_to_segment(goal,tail,bolt.pos)) < 24 and clear_line(tail,goal):
			AllyTargets.hit(self,bolt.source,bolt)
			bolts.remove_at(i)
		elif bolt.life <= 0 or bolt.pos.y > floor_y_at(bolt.pos.x): bolts.remove_at(i)
	CreepActions.tick_pools(self,dt)
	dash_resolved_guard=false
	creep_ride.before_move(self)
	_swing.validate(self)
	_crumble.validate(self)

	for i in range(effects.size()-1,-1,-1):
		effects[i].life -= dt
		if effects[i].life <= 0: effects.remove_at(i)
	if hp <= 0:
		_crumble.detach(self)
		_swing.detach(self)
		creep_ride.leave(self)
		state = "lost"
		butcher.reset()
		night_hook_latched=false
		night_stun_left=0.0
		for i in range(bolts.size()-1,-1,-1):
			if bolts[i].get("kind","")=="drow_rain":
				bolts.remove_at(i)
			elif bolts[i].get("kind","")=="night_chain":
				bolts[i].source.hook_phase=""
				bolts.remove_at(i)
	elif not swamp and stage+1 == World.NAMES.size() and final_boss_defeated:
		_crumble.detach(self)
		_swing.detach(self)
		creep_ride.leave(self)
		# The chapter reuses the Night world's stage internally. Seat the
		# Night endpoint before changing logical trace stage (same clock).
		ghost_trace.capture(self,true)
		swamp=Chapter.new()
		swamp.enter(self)
		ghost_trace.enter(self)
	if state=="combat":
		tools.preview(self)
		ghost_trace.capture(self)
	else: ghost_trace.finish(self)

func _refresh_combat_geometry() -> void:
	combat_solids = rocks() + scaffolds() + _escape_steps()
	route_edges = build_foe_routes()

func _update_ice_bridge() -> void:
	if stage!=2: return
	_step_panel(_ice_bridge)
	if _fork.is_empty(): return
	var reset_geometry:=false
	for tile in _fork_ice:
		_step_panel(tile)
		# Let the upper route be tried again after returning to either bank.
		# Never restore a panel under an actor still crossing the fork.
		if not tile.solid() and grounded and (p.x<_fork.left-PLAYER_HALF or p.x>_fork.right+PLAYER_HALF):
			var deck:Rect2=tile.deck()
			var occupied:=false
			for e:Dictionary in foes:
				if e.hp>0 and deck.grow(55).has_point(Vector2(e.x,e.y)): occupied=true;break
			if not occupied:
				tile.reset()
				tile.enter({"rect":deck})
				reset_geometry=true
	if reset_geometry: _refresh_combat_geometry()

func _step_panel(tile)->void:
	if not tile.step(p,grounded and not climbing,elapsed): return
	# Refresh every consumer on the fracture tick: movement, drops, ranged
	# collision, and foe support/return routes must all agree on the gap.
	_refresh_combat_geometry()
	var deck:Rect2 = tile.deck()
	timed_support_removed(deck)

# All fragile decks share the same exact support-loss path.
func timed_support_removed(deck:Rect2)->void:
	if grounded and _feet_touch_top(deck):
		var other_support := false
		for r:Rect2 in combat_solids:
			if _feet_touch_top(r):
				other_support=true
				break
		if not other_support: grounded=false
	for e:Dictionary in foes:
		if e.hp<=0.0 or e.hover>0.0 or e.falling: continue
		if absf(float(e.y)-deck.position.y)>.06 or e.x<deck.position.x or e.x>deck.end.x: continue
		if foe_support(e)!=null: continue
		e.falling=true
		e.motion_vy=0.0
		e.drop_y=NAN

func move(dt: float, axis: float, climb_axis: float) -> void:
	dash_resolved_guard=false
	dash_contact_frame=false
	if swamp:
		if night_controls_locked(): gear_dash.cancel()
		swamp.move(self,dt,axis)
		return
	creep_ride.before_move(self)
	_crumble.step(self)
	_swing.step(self,dt)
	_mine_lift.step(self,dt)
	if night_controls_locked(): gear_dash.cancel()
	if not gear_dash.active() and absf(axis) > 0.05: face = 1 if axis > 0 else -1
	if ascent_rail.has_area():
		_ice_slide.reset()
		# Don't chain two vertically aligned rails from one press.
		p.x=ascent_rail.get_center().x
		p.y=move_toward(p.y,ascent_rail.position.y,170.0*dt)
		v=Vector2.ZERO
		climbing=p.y>ascent_rail.position.y+.02
		grounded=not climbing
		if grounded:
			p.y=ascent_rail.position.y
			ascent_rail=Rect2()
		return
	if climb_axis != 0 and not dropping_through and not gear_dash.active():
		var rung = world.ladder_for(stage,p,climb_axis)
		if rung != null:
			_ice_slide.reset()
			var r: Rect2 = rung
			p.x = r.get_center().x
			p.y = clampf(p.y+climb_axis*170.0*dt,r.position.y,r.end.y)
			v = Vector2.ZERO
			climbing = (p.y > r.position.y+0.02 and p.y < r.end.y-0.02)
			grounded = not climbing
			return
	if climbing and absf(axis) <= 0.05 and near_ladder():
		_ice_slide.reset()
		v = Vector2.ZERO
		return
	climbing = false
	var run_speed:=player_run_speed()
	v.x = _ice_slide.velocity(self,axis*run_speed,run_speed,dt)
	if not _fork.is_empty() and grounded and p.x>=_fork.left-24.0 and p.x<=_fork.right+24.0 and not gear_dash.active() and dt>0.0 and absf(p.y-floor_y_at(p.x))<.08:
		v.x=World.PathFork.surface_dx(_fork,p.x,v.x*dt)/dt
	v.y += PLAYER_GRAVITY*dt
	var was_pulling := tools.active()
	tools.pull(self,dt)
	var old_p:=p
	var old_x := p.x
	if gust_push!=0.0:
		var step:=clampf(gust_push,-420*dt,420*dt)
		v.x=step/maxf(dt,.00001)
		gust_push-=step
	var dash_dx:=gear_dash.request_dx(dt)
	if dash_dx!=0.0:
		dash_contact_frame=true
		v.x=dash_dx/maxf(.00001,dt)
	var step_from:=p.y if stage==3 and grounded and v.y>=0.0 and not dropping_through else INF
	var basin=world.short_gap(stage)
	if basin and dt>0.0: v.x=basin.crossing_dx(self,p.x,v.x*dt,dt,dash_contact_frame)/dt
	p.x = clampf(p.x+v.x*dt,PLAYER_HALF,width()-PLAYER_HALF)
	for r in rocks():
		if p.y > r.position.y + 0.05 and p.y-PLAYER_HEIGHT < r.end.y-0.05:
			if old_x+PLAYER_HALF <= r.position.x+0.05 and p.x+PLAYER_HALF > r.position.x:
				p.x = r.position.x-PLAYER_HALF
			elif old_x-PLAYER_HALF >= r.end.x-0.05 and p.x-PLAYER_HALF < r.end.x:
				p.x = r.end.x+PLAYER_HALF
	p.x = creep_contact.hero_x(self,old_x,p.x,dt)
	world.crossing(stage).constrain(self,old_x)
	if basin: basin.constrain(self,old_x)
	var local_floor := floor_y_at(p.x)
	# Continuous terrain does not turn a short walk downhill into a fall,
	# and a leap (or walking off a raised deck) still follows gravity.
	if local_floor-floor_y_at(old_x)<24 and grounded and not _mine_lift.occupied and not _crumble.standing and v.y>=0.0 and absf(p.y-floor_y_at(old_x))<.08:
		p.y=local_floor
	var old_y := p.y
	var fall_speed := v.y
	var was_grounded := grounded
	p.y = maxf(69.0,p.y+v.y*dt)
	if p.y == 69.0 and v.y < 0: v.y = 0.0
	grounded = false
	var landing := local_floor
	if v.y >= 0:
		# Static supports are refreshed on terrain changes. The lift moves independently.
		for r:Rect2 in combat_solids:
			if p.x+PLAYER_HALF > r.position.x+0.02 and p.x-PLAYER_HALF < r.end.x-0.02 and old_y <= r.position.y+0.05 and p.y >= r.position.y:
				landing = minf(landing,r.position.y)
		if _mine_lift.player_support():
			var lift:Rect2 = _mine_lift.deck()
			if p.x+PLAYER_HALF > lift.position.x+0.02 and p.x-PLAYER_HALF < lift.end.x-0.02 and old_y <= lift.position.y+0.05 and p.y >= lift.position.y:
				landing = minf(landing,lift.position.y)
		landing=_swing.landing(self,Vector2(old_x,old_y),landing,was_grounded)
		landing=_crumble.landing(self,Vector2(old_x,old_y),landing,was_grounded)
		var swing_y:=landing
		landing=creep_ride.landing(self,Vector2(old_x,old_y),landing,was_grounded)
		if landing<swing_y-.05:
			_swing.riding=false
			_crumble.standing=false
	if p.y >= landing:
		if not was_grounded and fall_speed > 170.0:
			effects.append({"pos":Vector2(p.x,landing),"kind":"dust","life":0.31,"amount":0})
			audio_cue.emit("land")
		p.y = landing
		v.y = 0.0
		grounded = true
		dropping_through = false

	# Consume the last segment, then release the cable without launching the hero.
	if was_pulling and not tools.active(): v.y = 0.0
	_crumble.finish(self)

	if step_from!=INF and not world.entry_variant(stage):
		var step_y:=World.NightRoute.walking_step(old_x,p.x,step_from)
		if step_y!=INF:
			p.y=step_y
			v.y=0.0
			grounded=true

	if dash_contact_frame:
		finish_gear_dash_step(old_p,dash_dx)

	_ice_slide.finish(self,old_x,v.x*dt,dt)

func finish_gear_dash_step(start: Vector2, requested_dx: float) -> void:
	var actual_dx := p.x-start.x
	# A crossed enemy needs a moment to respond to the flank. Normal
	# walking and future attacks keep their usual body contact.
	for e in foes:
		if e.hp>0 and (e.x-start.x)*(e.x-p.x)<0 and absf(e.y-p.y)<65:
			e.turn_lock=.33
	if gear_dash.active() and has_dash_sigil():
		if hero==2: strike_dash_path(start,p,requested_dx)
		elif hero==1:
			# Combat resolves after finish_step(). Preserve protection on the
			# final segment only if movement accepted the requested distance.
			dash_resolved_guard=absf(actual_dx)>.001 and absf(actual_dx-requested_dx)<=GearDash.CONTACT_EPS
	gear_dash.finish_step(requested_dx,actual_dx)
	if not gear_dash.active() and dash_turn!=0:
		face=dash_turn
		dash_turn=0
	if absf(actual_dx)>.04:
		effects.append({"pos":start-Vector2(0,39),"to":p-Vector2(0,39),"kind":"gear_dash","life":.19,"amount":0})

# Sweep only the displacement accepted by normal movement, never a bank recall,
# forced correction or the intended distance beyond a wall.
func strike_dash_path(start:Vector2, end:Vector2, requested_dx:float) -> void:
	var moved:float=(end.x-start.x)*signf(requested_dx)
	if moved<=.04 or moved>absf(requested_dx)+GearDash.CONTACT_EPS: return
	var from:=start-Vector2(0,30)
	var to:=end-Vector2(0,30)
	for e in foes:
		var id:int=e.combat_id
		if e.hp<=0 or dash_hit_ids.has(id): continue
		var cast:Dictionary=e.get("creep_cast",{})
		if cast.get("kind")=="mole" and cast.get("phase")=="move": continue
		var target:=foe_center(e)
		var contact:=Geometry2D.get_closest_point_to_segment(target,from,to)
		if contact.distance_to(target)>PLAYER_HALF+arrow_target_radius(e) or not clear_line(contact,target): continue
		dash_hit_ids[id]=true
		harm(e,rng.randf_range(stats().damage_min,stats().damage_max)+shop.bonus("damage"),true,"butcher_dash",Vector2(signf(requested_dx),0))

# Flying foes lower their hover when passing underneath a scaffold.
# Positions for both collision and visuals use this clearance, not a ray launched in wood.
func foe_hover(e: Dictionary) -> float:
	if e.has("creep_cast") and e.creep_cast.has("lift"): return e.creep_cast.lift
	# Active moth paths are physically clipped, so art and hits share that
	# exact center rather than independently flattening it beneath a plank.
	if e.has("creep_cast") and e.creep_cast.has("dive_center"):
		return float(e.y)-35.0*float(e.get("body_scale",1.0))-Vector2(e.creep_cast.dive_center).y
	var lift: float = e.hover
	if lift>0.0 and e.has("creep_cast"): lift=maxf(0.0,lift+CreepActions.hover_bonus(e))
	for r in combat_solids:
		if e.x >= r.position.x-17.0 and e.x <= r.end.x+17.0 and r.end.y <= e.y:
			lift = minf(lift,maxf(0.0,e.y-r.end.y-43.0))
	return lift

static func arrow_target_radius(e:Dictionary)->float:
	return 25.0*float(e.get("body_scale",1.0))

func foe_center(e: Dictionary) -> Vector2:
	return Vector2(e.x,e.y-foe_hover(e)-35.0*float(e.get("body_scale",1.0)))

# First obstructed position along the segment. Scaffold planks and solid rocks
# stop attacks/projectiles, while their decorative cross-braces don't.
func segment_limit(a: Vector2, b: Vector2, rocks_only:=false) -> float:
	var delta := b-a
	var near := 1.0
	for r in (rocks() if rocks_only else combat_solids):
		var hit_start := 0.0
		var hit_end := near
		var impossible := false
		for axis in range(2):
			if absf(delta[axis]) < 0.0001:
				if a[axis] < r.position[axis] or a[axis] > r.end[axis]:
					impossible = true
					break
				continue
			var u: float = (r.position[axis]-a[axis])/delta[axis]
			var v_cross: float = (r.end[axis]-a[axis])/delta[axis]
			hit_start = maxf(hit_start,minf(u,v_cross))
			hit_end = minf(hit_end,maxf(u,v_cross))
			if hit_end<hit_start:
				impossible = true
				break
		if not impossible and hit_end >= 0.0 and hit_start < near:
			near = hit_start
	near=minf(near,swamp.terrain_segment_limit(a,b) if swamp else world.terrain_segment_limit(stage,a,b))
	return near

func clear_line(a: Vector2,b: Vector2) -> bool:
	return segment_limit(a,b) >= 1.0

func foe_support(e: Dictionary):
	for r in combat_solids:
		var pad:=16.9 if r in rocks() else .01
		if absf(e.y-r.position.y) <= 0.06 and e.x >= r.position.x-pad and e.x <= r.end.x+pad:
			return r
	return null

func foe_slide(e: Dictionary, dx: float, dt: float) -> bool:
	var old: float = e.x
	var next := clampf(old+dx,maxf(17.0,e.home-FOE_LEASH),minf(width()-17.0,e.home+FOE_LEASH))
	var path=world.crossing(stage)
	if stage==1 and path.descent>0 and old>=path.left+path.span():
		next=maxf(next,path.left+path.span()+20)
	var basin=world.short_gap(stage)
	if basin and basin.inside(next): return true
	if path.bridge() and not path.ready_to_walk() and path.inside(next): return true
	if path.pit():
		if stage==2 and path.inside(old) and e.y>FLOOR:
			next=clampf(next,path.left+34,path.left+path.span()-34)
		if old<path.left and next>=path.left: return true
		if old>=path.left and next<path.left+17 and e.y>path.FLOOR+1:
			next=maxf(next,minf(old,path.left+17))
		elif old>=path.left and next<path.left: return true
	var feet: float = e.y-foe_hover(e) if e.hover>0 else e.y
	var left_right_gap := 17.0
	for r in rocks():
		if feet <= r.position.y+0.06 or feet-45.0 >= r.end.y-0.06: continue
		if next>old and old<=r.position.x and next+left_right_gap>r.position.x:
			next = maxf(old,r.position.x-left_right_gap)
		elif next<old and old>=r.end.x and next-left_right_gap<r.end.x:
			next = minf(old,r.end.x+left_right_gap)
	# A hero is not a rock: don't start a rock-hop or cancel a cast on body contact.
	var terrain_blocked:=absf(next-old)+0.04 < absf(dx)*0.82
	next=creep_contact.foe_x(self,e,old,next)
	if not e.falling and absf(e.y-floor_y_at(old))<=.08:
		var rise:=floor_y_at(old)-floor_y_at(next)
		if rise>20:
			next=old
			terrain_blocked=true
		e.y = floor_y_at(next)
	e.x = next
	if not e.falling:
		e.walk_distance=float(e.get("walk_distance",0.0))+absf(next-old)
	e.motion_vx = (next-old)/maxf(dt,0.001)
	return terrain_blocked

func foe_walk(e: Dictionary, dest: float, dt: float, speed_factor: float=1.0, rock_hop: bool=true) -> void:
	var dist: float = dest-e.x
	if absf(dist) < 0.08: return
	var step := minf(absf(dist),e.speed*speed_factor*EliteCreeps.walk_scale(e)*dt*(0.6 if e.chill>0 else 1.0))
	var blocked := foe_slide(e,step*signf(dist),dt)
	if blocked and rock_hop:
		e.falling = true
		e.motion_vy = -425.0
		e.drop_y = NAN
	elif e.y < floor_y_at(e.x)-0.06 and foe_support(e)==null:
		e.falling = true
		e.motion_vy = 0.0
		e.drop_y = e.y
		e.drop_dir = signf(dist)

func foe_air(e: Dictionary, target_x: float, dt: float, steer:bool=true) -> void:
	if steer and e.rooted <= 0.0:
		var dx: float = target_x-e.x
		# Don't reverse into the lip of the same platform during the first fall steps.
		if not is_nan(e.drop_y) and e.y<e.drop_y+14.0:
			foe_slide(e,e.drop_dir*e.speed*dt*0.93,dt)
		else: foe_slide(e,signf(dx)*minf(absf(dx),e.speed*dt*0.93),dt)
	var old_y: float = e.y
	e.motion_vy += 1040.0*dt
	e.y += e.motion_vy*dt
	if e.motion_vy < 0.0:
		for rock:Rect2 in rocks():
			if e.x+16.9<=rock.position.x or e.x-16.9>=rock.end.x: continue
			if old_y-45>=rock.end.y and e.y-45<rock.end.y:
				e.y=rock.end.y+45
				e.motion_vy=0
		return
	var landing := floor_y_at(e.x)
	for r in combat_solids:
		if not is_nan(e.drop_y) and absf(r.position.y-e.drop_y)<0.06: continue
		var pad:=16.9 if r in rocks() else 0.0
		if e.x >= r.position.x-pad and e.x <= r.end.x+pad and old_y <= r.position.y+0.06 and e.y >= r.position.y:
			landing = minf(landing,r.position.y)
	if e.y >= landing:
		e.y = landing
		e.motion_vy = 0.0
		e.falling = false
		e.landing_pause = FOE_STAGGER
		e.drop_y = NAN
		e.charge_timer = 0.0

func support_id(x: float, y: float) -> int:
	if absf(y-floor_y_at(x))<0.08: return combat_solids.size()
	for i in range(combat_solids.size()):
		var r: Rect2 = combat_solids[i]
		if absf(y-r.position.y)<0.08 and x>=r.position.x-0.01 and x<=r.end.x+0.01:
			return i
	return -1

func build_foe_routes() -> Array[Dictionary]:
	var routes: Array[Dictionary] = []
	for ladder in ladders():
		var x: float = ladder.get_center().x
		var above := support_id(x,ladder.position.y)
		var below := support_id(x,ladder.end.y)
		if above<0 or below<0 or above==below: continue
		routes.append({"from":above,"to":below,"x":x,"y":ladder.end.y})
		routes.append({"from":below,"to":above,"x":x,"y":ladder.position.y})
	for i in range(combat_solids.size()):
		var r: Rect2 = combat_solids[i]
		for edge in [r.position.x-19.0,r.end.x+19.0]:
			if edge<18.0 or edge>width()-18.0: continue
			var landing := floor_y_at(edge)
			for below in combat_solids:
				if below.position.y>r.position.y+2.0 and edge>=below.position.x and edge<=below.end.x:
					landing=minf(landing,below.position.y)
			var to := support_id(edge,landing)
			if to>=0 and to!=i: routes.append({"from":i,"to":to,"x":edge,"y":NAN})
	return routes

func foe_return_route(e: Dictionary,dt: float) -> bool:
	var start := support_id(e.x,e.y)
	var goal := support_id(e.home,e.home_y)
	if start < 0 or goal < 0 or goal==start: return false
	var todo: Array[int] = [start]
	var seen: Dictionary = {start: {}}
	while not todo.is_empty():
		var at: int = todo.pop_front()
		for edge in route_edges:
			if edge.from!=at or seen.has(edge.to) or absf(edge.x-e.home)>FOE_LEASH-24.0: continue
			var first: Dictionary = edge if at==start else seen[at]
			if edge.to==goal:
				var waypoint: float = first.x
				if absf(waypoint-e.x)<=3.0 and not is_nan(first.y):
					e.x=waypoint
					e.ladder_exit=first.y
				else:
					e.facing=1 if waypoint>e.x else -1
					foe_walk(e,waypoint,dt)
				return true
			seen[edge.to]=first
			todo.append(edge.to)
	return false

func foe_ladder_route(e: Dictionary, dest_y: float, dest_x: float):
	var down: bool = dest_y > e.y+34.0
	var best = null
	var cost := INF
	var support = foe_support(e)
	for r in ladders():
		var mid: float = r.get_center().x
		var start_y: float = r.position.y if down else r.end.y
		var end_y: float = r.end.y if down else r.position.y
		var at_floor := not down and absf(e.y-floor_y_at(e.x))<=.08 and absf(start_y-floor_y_at(mid))<=.08
		if (not at_floor and absf(start_y-e.y)>1.0) or absf(end_y-dest_y)>=absf(start_y-dest_y): continue
		if support != null and (mid<support.position.x or mid>support.end.x): continue
		if absf(e.x-mid)>(FOE_LEASH if e.returning else 460.0): continue
		var score: float = absf(e.x-mid)+absf(dest_x-mid)*0.35+absf(end_y-dest_y)*0.4
		if score < cost:
			best = r
			cost = score
	return best

func foe_change_tier(e: Dictionary, dest_x: float, dest_y: float, dt: float) -> bool:
	if absf(dest_y-e.y) <= 34.0: return false
	if absf(dest_y-floor_y_at(dest_x))<=.08 and absf(e.y-floor_y_at(e.x))<=.08: return false
	var down: bool = dest_y>e.y
	var support = foe_support(e)
	var rung = foe_ladder_route(e,dest_y,dest_x)
	# If there's a short ladder use it; otherwise walk off a safe open edge
	# instead of waiting for the player forever.
	if rung != null:
		var mid: float = rung.get_center().x
		if absf(mid-e.x) <= 3.0:
			e.x = mid
			e.ladder_exit = rung.end.y if down else rung.position.y
		else:
			e.facing = 1 if mid > e.x else -1
			foe_walk(e,mid,dt,1.0,false)
		return true
	if down and support != null:
		var left: float = support.position.x-18.0
		var right: float = support.end.x+18.0
		var left_cost: float = absf(left-e.x)+absf(left-dest_x)*0.62 if left > 20.0 else INF
		var right_cost: float = absf(right-e.x)+absf(right-dest_x)*0.62 if right < width()-20.0 else INF
		var edge := left if left_cost < right_cost else right
		e.facing = 1 if edge>e.x else -1
		foe_walk(e,edge,dt,1.0)
		return true
	return false

func fire_boss_bow(e: Dictionary, origin: Vector2) -> void:
	var first := bolts.size()
	_release_bow(e,origin)
	phases.reflect(self,first)

func _release_bow(e: Dictionary, origin: Vector2) -> void:
	if e.boss_mode=="rain":
		DrowBoss.release(self,e)
		e.boss_cast="rain"
		e.boss_cast_timer=.34
		e.boss_cast_count+=1
		return
	if e.boss_mode=="gust":
		bolts.append({"pos":Vector2(origin.x,e.y-35),"vel":Vector2(e.aim*490,0),"source":e,"life":.76,"kind":"gust"})
		e.boss_cast="gust"
		e.boss_cast_timer=.34
		e.boss_cast_count+=1
		return
	var volley: bool = e.boss_mode == "volley"
	var direction := (Vector2(e.aim_point)-origin).normalized()
	if direction.length_squared() < .001: direction = Vector2(float(e.aim),0)
	var patterns := [-0.20,0.0,0.20] if volley else [0.0]
	var speed := 440.0 if volley else 510.0
	for angle in patterns:
		bolts.append({"pos":origin,"vel":direction.rotated(angle)*speed,"source":e,
			"life":1.30,"kind":"ice_boss","volley":volley})
	e.boss_cast = e.boss_mode
	e.boss_cast_timer = 0.34
	e.boss_cast_count += 1

func update_foe(e: Dictionary, dt: float) -> void:
	if stage==2 and e.style=="archer_boss" and not world.crossing(stage).pit(): return
	e.turn_lock=maxf(0,float(e.get("turn_lock",0.0))-dt)
	if float(e.get("stun",0.0))>0.0:
		if e.has("mine_cast"): Mine.cancel(e)
		if e.style=="night_butcher": Night.Leap.cancel(e)
		e.stun=maxf(0.0,e.stun-dt)
		e.motion_vx=0.0
		e.wind=0.0
		e.charge_timer=0.0
		if e.has("creep_cast"): CreepActions.cancel(self,e)
		if e.falling: foe_air(e,e.x,dt,false)
		return
	if e.turn_lock>0 and e.wind<=0 and e.charge_timer<=0 and not e.falling:
		e.motion_vx=0.0
		return
	if e.get("peaceful",false):
		e.alert=false
		e.aggro_time=0.0
		e.motion_vx=0.0
		if e.falling: foe_air(e,e.x,dt,false)
		elif e.rooted<=0.0: CreepRoam.step_idle(self,e,dt)
		return
	if not AllyTargets.choose(self,e):
		if e.has("creep_cast"): CreepActions.cancel(self,e)
		e.wind=0.0
		e.charge_timer=0.0
		e.cooldown=maxf(e.cooldown,e.recovery)
		e.erase(AllyTargets.KEY)
		return
	var focus:=AllyTargets.feet(self,e)
	var gap: float = focus.x-e.x
	var rooted: bool = e.rooted > 0.0
	e.motion_vx = 0.0
	e.flash = maxf(0.0,e.flash-dt)
	var bow_rate:float=DrowBoss.HASTE_RATE if e.style=="archer_boss" and DrowBoss.hasted(self,e) else 1.0
	e.cooldown = maxf(0.0,e.cooldown-bow_rate*(dt*1.2 if difficulty==Challenge.HARD else dt))
	e.chill = maxf(0.0,e.chill-dt)
	e.boss_cast_timer = maxf(0.0,e.boss_cast_timer-dt)
	e.landing_pause = maxf(0.0,e.landing_pause-dt)
	e.aggro_time = maxf(0.0,e.aggro_time-dt)
	var origin := foe_center(e)
	var target := AllyTargets.point(self,e)
	var line := clear_line(origin,target)
	var p_home_gap: float = absf(focus.x-e.home)
	var too_far: bool = p_home_gap > FOE_RETURN_TRIGGER or absf(e.x-e.home) >= FOE_RETURN_TRIGGER or absf(gap)>FOE_ALERT_RANGE
	if e.is_boss and elapsed<e.get("pursue_until",0.0):
		too_far=false
		e.returning=false
		e.aggro_time=maxf(e.aggro_time,.25)
	if e.style=="archer_boss" and not phases.mirror.is_empty(): too_far=false
	if (e.alert or e.aggro_time > 0.0 or e.charge_timer > 0.0) and too_far:
		e.returning = true
		e.alert = false
		e.aggro_time = 0.0
		e.wind = 0.0
		e.charge_timer = 0.0
	if e.returning and absf(e.x-e.home)<22.0 and absf(e.y-e.home_y)<3.0 and not e.falling:
		# Don't bounce back into combat while the target remains beyond the inner ring.
		if p_home_gap < FOE_REENGAGE_RANGE: e.returning = false
	var memory_allowed: bool = not too_far and not e.returning
	# Optional additions form small local encounters, not a second pack
	# pulled from the next room by ordinary fights. Being hit still aggroes.
	var notice: float = minf(float(e.range)+105.0,125.0) if e.get("optional_spawn",false) else float(e.range)+105.0
	if memory_allowed and absf(gap)<=notice and absf(focus.y-e.y)<=144 and (line or absf(focus.y-e.y)<=62 or absf(gap)<=82.0):
		e.aggro_time = maxf(e.aggro_time,3.8)
	e.alert = memory_allowed and e.aggro_time > 0.0
	if e.is_boss and not e.alert and not e.returning and absf(e.x-e.home)<30 and elapsed>=e.get("pursue_until",0.0):
		e.hp=minf(e.max_hp,e.hp+e.max_hp*.025*dt)
	var dest: float = focus.x if e.alert else e.home
	var dest_y: float = focus.y if e.alert else e.home_y
	if e.has("mine_cast") and (not e.alert or rooted or e.falling or not is_nan(e.ladder_exit)):
		Mine.cancel(e)
	if e.has("creep_cast") and (e.returning or e.falling or not is_nan(e.ladder_exit)): CreepActions.cancel(self,e)
	if not is_nan(e.ladder_exit):
		if rooted: return
		e.y = move_toward(e.y,e.ladder_exit,145.0*dt)
		if absf(e.y-e.ladder_exit)<0.02:
			e.ladder_exit = NAN
			e.landing_pause = FOE_STAGGER
		return
	if e.falling:
		foe_air(e,dest,dt)
		return
	if e.landing_pause > 0.0: return
	if e.style=="night_butcher":
		Night.tick(self,e,dt)
		return
	if e.style=="seeker_boss" and Mine.special(self,e,dt,line): return
	if e.has("creep_cast") and CreepActions.advance(self,e,dt): return
	if e.charge_timer > 0.0:
		if rooted:
			e.charge_timer = 0.0
			return
		e.charge_timer = maxf(0.0,e.charge_timer-dt)
		var dash := 430.0 if stage==0 else 470.0
		if foe_slide(e,e.aim*dash*dt*(0.6 if e.chill>0 else 1.0),dt):
			e.charge_timer = 0.0
		if e.y < floor_y_at(e.x)-0.06 and foe_support(e)==null:
			e.charge_timer = 0.0
			e.falling = true
			e.motion_vy = 0.0
			e.drop_y = e.y
			e.drop_dir = e.aim
		if not e.falling and not e.charge_hit and absf(e.x-focus.x)<34.0*float(e.get("body_scale",1.0)) and absf(focus.y-e.y)<44.0 and clear_line(foe_center(e),target):
			e.charge_hit = true
			AllyTargets.hit(self,e,e)
		return
	if e.wind > 0.0:
		if difficulty==Challenge.HARD and e.wind>.20 and e.turn_lock<=0:
			e.aim=1 if gap>=0 else -1
			if e.style in ["bolt","archer_boss"]:
				e.aim_point=AllyTargets.aimed(self,e,origin,440 if e.boss_mode=="volley" else 510)
		e.wind = maxf(0.0,e.wind-attack_clock(dt)*(bow_rate if e.style=="archer_boss" and e.boss_mode in ["aim","volley"] else 1.0))
		if e.wind <= 0.0:
			match e.style:
				"archer_boss": fire_boss_bow(e,origin)
				"seeker_boss":
					e.boss_cast_count+=1
					e.boss_cast_timer=Mine.SWING_ART
					audio_cue.emit("swing")
					var forward:float = gap*e.aim
					if forward>=-18.0 and forward<e.range+9.0 and absf(focus.y-e.y)<43.0 and line:
						AllyTargets.hit(self,e,e)
				"bolt":
					var vel := (Vector2(e.aim_point)-origin).normalized()*(360.0 if stage==0 else 398.0)
					bolts.append({"pos":origin,"vel":vel,"source":e,"life":1.02})
					AllyTargets.stamp(bolts.back(),e)
				"charge":
					if not rooted:
						e.charge_timer = 0.32
						e.charge_hit = false
					elif absf(gap)<40.0*float(e.get("body_scale",1.0)) and absf(focus.y-e.y)<44.0 and line:
						AllyTargets.hit(self,e,e)
				_:
					var fwd: float = gap*e.aim
					if fwd>=-18.0 and fwd<e.range+9.0 and absf(focus.y-e.y)<(53.0 if e.style=="slam" else 43.0) and line:
						AllyTargets.hit(self,e,e)
			e.cooldown = Mine.FURY_REST if e.style=="seeker_boss" and Mine.enraged(e) else e.recovery+(0.32 if e.style=="archer_boss" and e.boss_mode=="volley" else 0.0)
		return
	if not rooted and not e.alert and not e.returning and CreepRoam.step_idle(self,e,dt): return
	if not rooted and not e.alert and foe_return_route(e,dt): return
	# Don't chase thin jump arcs between tiers when a player is merely jumping.
	if not rooted and absf(dest_y-e.y)>34.0 and (not e.alert or grounded or climbing):
		if foe_change_tier(e,dest,dest_y,dt): return
	var dist: float = dest-e.x
	if absf(dist)>1.0: e.facing = 1 if dist>0 else -1
	var height_ok: bool = absf(focus.y-e.y)<(114.0 if e.style in ["bolt","archer_boss"] else 48.0)
	var reach:float=e.range
	var retreating:bool=gap*v.x>0 and elapsed<e.get("pursue_until",0.0)
	if e.style=="archer_boss" and retreating: reach=maxf(reach,475.0)
	if e.alert and height_ok and line and absf(gap)<=reach:
		if e.cooldown <= 0.0:
			if CreepActions.begin(self,e,target): return
			if e.style=="archer_boss":
				if absf(gap)>e.range:
					e.boss_mode="aim"
					e.windup=.78
				else:
					DrowBoss.prepare(self,e)
			elif e.style=="seeker_boss":
				e.windup=Mine.FURY_WINDUP if Mine.enraged(e) else float(Mine.SPEC.windup)
				e.boss_mode="slash"
			e.wind = e.windup
			e.aim = e.facing
			e.aim_point = target
			if e.style=="archer_boss" and e.boss_mode=="aim":
				e.aim_point.x+=clampf(v.x*.21,-55,55)
		elif e.style=="archer_boss" and not rooted and absf(gap)<140.0 and e.cooldown>0.22:
			# Recover a short bit of firing space, but slower than the hunter.
			foe_walk(e,e.x-e.facing*32.0,dt,0.85,false)
		return
	if e.style=="seeker_boss" and not rooted and e.alert and absf(dist)>155 and line:
		foe_walk(e,dest,dt,1.52 if Mine.enraged(e) else 1.28)
		return
	if not rooted and absf(dist) > (16.0 if e.alert else 3.0):
		foe_walk(e,dest,dt)
