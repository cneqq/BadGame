extends RefCounted
## Opt-in controller for the future Poison Swamp stage. No drawing, input, timers
## based on wall time, textures, automatic scene changes, victory or save writes.
## See docs/swamp-story.md for the lifecycle and the terminal kill callback.

const Spawn := preload("res://game/foe_spawn.gd")
const Run := preload("res://game/run_model.gd")

enum Phase { INACTIVE, OUTBOUND, DEAD_END, TURNAROUND, BACKTRACK, SEEKER, DUO_PENDING, DUO, SINKING, CLIFFHANGER }
enum EventKind { DEAD_END_LINE, WATER_RISING, SEEKER_STARTED, DUO_REQUESTED, DUO_STARTED, PULLED_UNDER, END_OF_CHAPTER }
const DEAD_END_TEXT := "Видимо, здесь тупик. Нужно возвращаться."
# Input safety cap, not a balance preset. The caller deliberately supplies both factors.
const MAX_DAMAGE_FACTOR := 4.0

class StoryEvent extends RefCounted:
	var kind: EventKind
	var token: int
	var line: String
	func _init(type: EventKind, generation: int, dialogue: String = "") -> void:
		kind = type
		token = generation
		line = dialogue

var phase := Phase.INACTIVE
var _token := 0
var _owner: WeakRef
var _entry_id := 0
var _stage := -1
var _paused := false
var _hp_factor := 0.0
var _damage_factor := 0.0
var _live: Dictionary[StringName, Dictionary] = {}
var _events: Array[StoryEvent] = []

# Construct a fresh controller per owner, or call begin again for a new attempt.
# The unique generation rejects late animation/trigger/death callbacks after a reset.
func begin(run: Run, seeker_hp_factor: float, seeker_damage_factor: float) -> int:
	if run == null or run.state != "combat" or not run.hp > 0.0:
		return 0
	if not (seeker_hp_factor > 0.0 and seeker_hp_factor < 1.0 and seeker_damage_factor > 1.0 and seeker_damage_factor <= MAX_DAMAGE_FACTOR):
		return 0
	if _token != 0:
		abort(_token)
	_token += 1
	_owner = weakref(run)
	_entry_id = run.phases.get_instance_id()
	_stage = run.stage
	_hp_factor = seeker_hp_factor
	_damage_factor = seeker_damage_factor
	_paused = false
	phase = Phase.OUTBOUND
	return _token

func _active(token: int) -> Run:
	if token != _token or phase == Phase.INACTIVE or _paused or _owner == null:
		return null
	var run := _owner.get_ref() as Run
	if run == null or run.stage != _stage or run.phases.get_instance_id() != _entry_id or run.state != "combat" or not run.hp > 0.0:
		abort(token)
		return null
	return run

func _advance(next: Phase, notice: EventKind, line: String = "") -> void:
	phase = next
	_events.append(StoryEvent.new(notice, _token, line))

func take_events(token: int) -> Array[StoryEvent]:
	var batch: Array[StoryEvent] = []
	if _active(token) != null:
		batch.assign(_events)
		_events.clear()
	return batch

func set_paused(token: int, paused: bool) -> void:
	if token == _token and phase != Phase.INACTIVE:
		_paused = paused

func abort(token: int) -> void:
	if token != _token or phase == Phase.INACTIVE:
		return
	# Do not leave active encounter actors in the room when opting out. Never
	# remove an unrelated enemy/mirror just because a combat_id was recycled.
	var run := _owner.get_ref() as Run
	if run != null:
		for i in range(run.foes.size()-1, -1, -1):
			for boss in _live.values():
				if is_same(boss, run.foes[i]):
					run.foes.remove_at(i)
					break
	_live.clear()
	_events.clear()
	_owner = null
	phase = Phase.INACTIVE
	_paused = false

func reach_dead_end(token: int) -> bool:
	if _active(token) == null or phase != Phase.OUTBOUND: return false
	_advance(Phase.DEAD_END, EventKind.DEAD_END_LINE, DEAD_END_TEXT)
	return true

func finish_dialogue(token: int) -> bool:
	if _active(token) == null or phase != Phase.DEAD_END: return false
	phase = Phase.TURNAROUND
	return true

# Call when the hero actually starts walking back (not when showing the line).
func start_return(token: int, water: RefCounted) -> bool:
	if _active(token) == null or phase != Phase.TURNAROUND or water == null or not water.has_method(&"begin_backtrack"): return false
	_advance(Phase.BACKTRACK, EventKind.WATER_RISING)
	water.call(&"begin_backtrack")
	return true

# These are the game's fully initialized actors at their canonical spawn tier,
# before hits/phase changes, not shallow copies of the previous fight's enemies.
func _fresh(run: Run, tier: int, style: StringName, feet: Vector2, bounds: Vector2) -> Dictionary:
	if not feet.is_finite() or not bounds.is_finite() or bounds.x >= bounds.y or feet.x < bounds.x or feet.x > bounds.y:
		return {}
	var sources: Array[Dictionary] = []
	Spawn.populate(run.world, tier, sources)
	for e in sources:
		if e.style != style: continue
		e.x = feet.x
		e.y = feet.y
		e.home = feet.x
		e.home_y = feet.y
		e.low = bounds.x
		e.high = bounds.y
		e.optional_spawn = false
		e.aggro_time = 8.0
		e.alert = true
		e.facing = -1 if feet.x > run.p.x else 1
		e.aim = e.facing
		return e
	return {}

func _register(run: Run, role: StringName, e: Dictionary) -> void:
	e.combat_id = run.elites.next_id
	run.elites.next_id += 1
	e.swamp_mutant = role
	_live[role] = e
	run.foes.append(e)

func meet_seeker(token: int, feet: Vector2, bounds: Vector2) -> bool:
	var run := _active(token)
	if run == null or phase != Phase.BACKTRACK: return false
	var e := _fresh(run, 1, &"seeker_boss", feet, bounds)
	if e.is_empty(): return false
	e.name = "Мутант-Сикер"
	e.max_hp = clampf(floorf(e.max_hp * _hp_factor), 1.0, e.max_hp - 1.0)
	e.hp = e.max_hp
	e.damage_min *= _damage_factor
	e.damage_max *= _damage_factor
	_register(run, &"seeker", e)
	_advance(Phase.SEEKER, EventKind.SEEKER_STARTED)
	return true

# Both placements must be valid or NEITHER actor is added. Dropping Butcher uses
# the normal foe_air gravity/collisions. Drow winds up her aimed shot on the same tick.
func spawn_duo(token: int, butcher_landing: Vector2, drop_height: float, drow_feet: Vector2, bounds: Vector2) -> bool:
	var run := _active(token)
	if run == null or phase != Phase.DUO_PENDING or not is_finite(drop_height) or drop_height <= 0.0: return false
	var b := _fresh(run, 3, &"night_butcher", butcher_landing, bounds)
	var d := _fresh(run, 2, &"archer_boss", drow_feet, bounds)
	if b.is_empty() or d.is_empty(): return false
	b.name = "Мутант-Мясник"
	b.y = butcher_landing.y - drop_height
	if not is_finite(b.y): return false
	b.falling = true
	b.motion_vy = 0.0
	d.name = "Мутант-Дровка"
	d.aim_point = run.p - Vector2(0, 35)
	d.boss_mode = "aim"
	d.wind = d.windup
	_register(run, &"butcher", b)
	_register(run, &"drow", d)
	_advance(Phase.DUO, EventKind.DUO_STARTED)
	return true

# The owner calls this in RunModel's terminal defeat branch, AFTER phase/revival
# decisions, BEFORE foes.remove_at(i). Absence/despawn and copied mirrors aren't kills.
func confirm_defeat(token: int, foe: Dictionary) -> bool:
	var run := _active(token)
	if run == null or phase not in [Phase.SEEKER, Phase.DUO] or not foe.has("hp") or not float(foe.hp) <= 0.0 or foe.get("mirror", false):
		return false
	var role := StringName(foe.get("swamp_mutant", ""))
	if not _live.has(role) or not is_same(_live[role], foe): return false
	if run.stage == 1 and role == &"seeker" and not foe.get("reborn", false): return false
	var present := false
	for e in run.foes:
		if is_same(e, foe):
			present = true
			break
	if not present: return false
	_live.erase(role)
	if phase == Phase.SEEKER:
		_advance(Phase.DUO_PENDING, EventKind.DUO_REQUESTED)
	elif _live.is_empty():
		_advance(Phase.SINKING, EventKind.PULLED_UNDER)
	return true

func finish_sink(token: int) -> bool:
	if _active(token) == null or phase != Phase.SINKING: return false
	_advance(Phase.CLIFFHANGER, EventKind.END_OF_CHAPTER)
	return true
