extends RefCounted
## Per-run water/stepping-stone state. Same coordinates as RunModel.p:
## x is the center, y is the feet, increasing downwards. No textures or I/O.

const Rules := preload("res://game/swamp/swamp_rules.gd")
const EPS := 0.01
enum Phase { READY, WARNING, SINKING, SUBMERGED, RETURNING }

var rules:Rules
var pools:Array[Rect2] = []
var islands:Array[Rect2] = []
var _phases:Array[int] = []
var _ages:Array[float] = []
var _previous:Array[Rect2] = []
var _was_solid:Array[bool] = []
var _return_started := false
var _rise_time := 0.0
var _exposure := 0.0

func configure(waters:Array[Rect2], tops:Array[Rect2], tuning:Rules = null) -> void:
	rules = tuning if tuning != null else Rules.new()
	pools.assign(waters)
	islands.assign(tops)
	_phases.clear()
	_ages.clear()
	_previous.clear()
	_was_solid.clear()
	for i in islands.size():
		_phases.append(Phase.READY)
		_ages.append(0.0)
		_previous.append(islands[i])
		_was_solid.append(true)
	_return_started = false
	_rise_time = 0.0
	_exposure = 0.0

func begin_backtrack() -> void:
	# The encounter calls this once the hero starts the return trip, not
	# whenever they happen to move left. Replaying a signal is harmless.
	_return_started = true

func water_rect(i:int) -> Rect2:
	var r := pools[i]
	var rise := rules.rise_height * clampf(_rise_time / maxf(.001, rules.rise_seconds), 0.0, 1.0)
	return Rect2(r.position - Vector2(0, rise), r.size + Vector2(0, rise))

func submerged(feet:Vector2) -> bool:
	for i in pools.size():
		if water_rect(i).has_point(feet):
			return true
	return false

## Return raw environmental damage owed for this hero. The caller applies
## existing difficulty/health policy; exits neither deal damage nor reset
## an almost-complete tick. Never count the same instant twice for two pools.
func exposure_damage(feet:Vector2, dt:float) -> float:
	if dt <= 0.0 or not submerged(feet):
		return 0.0
	_exposure += dt
	var interval := maxf(.001, rules.tick_seconds)
	var count := floori((_exposure + 0.00000001) / interval)
	_exposure = maxf(0.0, _exposure - count * interval)
	return maxf(0.0, rules.damage_per_tick) * count

## Adapter for the live game's environmental-damage path. Call after movement
## in active, unpaused physics, once per tick (instead of exposure_damage).
func apply_to_run(run, dt:float) -> void:
	if run.state != "combat" or run.hp <= 0.0:
		return
	var damage := exposure_damage(run.p, dt)
	if damage > 0.0:
		run.take_environment_hit(run.hazard_damage(damage))

func phase(i:int) -> int:
	return _phases[i]

func deck(i:int) -> Rect2:
	var r := islands[i]
	var drop := 0.0
	match phase(i):
		Phase.SINKING: drop = _ages[i] / maxf(.001, rules.island_sink_seconds)
		Phase.SUBMERGED: drop = 1.0
		Phase.RETURNING: drop = 1.0 - _ages[i] / maxf(.001, rules.island_return_seconds)
	r.position.y += rules.sink_depth * smoothstep(0.0, 1.0, clampf(drop, 0.0, 1.0))
	return r

func solid(i:int) -> bool:
	# Sunken and re-forming platforms are harmless one-way scenery.
	return phase(i) <= Phase.SINKING

func _overlaps_x(r:Rect2, x:float, half_width:float) -> bool:
	return x + half_width > r.position.x + EPS and x - half_width < r.end.x - EPS

func support_at(feet:Vector2, half_width:float) -> int:
	for i in islands.size():
		var r := deck(i)
		if solid(i) and absf(feet.y - r.position.y) <= EPS and _overlaps_x(r, feet.x, half_width):
			return i
	return -1

func _duration(i:int) -> float:
	match phase(i):
		Phase.WARNING: return rules.island_warning
		Phase.SINKING: return rules.island_sink_seconds
		Phase.SUBMERGED: return rules.island_hold_seconds
		_: return rules.island_return_seconds

func _clear_to_surface(i:int, bodies:Array[Rect2]) -> bool:
	# Don't re-enable inside any actor. Bodies exactly ON the top are fine.
	var r := islands[i]
	for body in bodies:
		if r.intersects(body):
			return false
	return true

## Tick once per physics step (never while paused). Return a rider's top
## delta; on loss of support let normal gravity take over. Call landing()
## on the ensuing movement sweep. 'rider' must come from actual grounding.
func advance(dt:float, rider:int, bodies:Array[Rect2]) -> float:
	var delta := maxf(dt, 0.0)
	if _return_started:
		_rise_time = minf(_rise_time + delta, maxf(.001, rules.rise_seconds))
	for i in islands.size():
		_previous[i] = deck(i)
		_was_solid[i] = solid(i)
		if phase(i) == Phase.READY and rider == i and delta > 0.0:
			_phases[i] = Phase.WARNING
		var left := delta
		while left > 0.0 and phase(i) != Phase.READY:
			var duration := maxf(.001, _duration(i))
			var step := minf(left, maxf(0.0, duration - _ages[i]))
			_ages[i] += step
			left -= step
			if _ages[i] < duration - 0.000001:
				break
			if phase(i) == Phase.RETURNING and not _clear_to_surface(i, bodies):
				_ages[i] = duration
				break
			_ages[i] = 0.0
			_phases[i] = (phase(i) + 1) % (Phase.RETURNING + 1)
	if rider >= 0 and rider < islands.size() and _was_solid[rider] and solid(rider):
		return deck(rider).position.y - _previous[rider].position.y
	return 0.0

## Query a one-way landing in the same form as RunModel's swing/lift path.
## 'from' and 'to' are feet before/after horizontal + vertical motion. For a
## carried rider, 'from' already includes advance()'s delta. Don't call on
## jumps, drop-through, or game states that do not permit landing.
func landing(from:Vector2, to:Vector2, half_width:float, static_y:float, rider:int = -1) -> float:
	if to.y < from.y:
		return static_y
	var hit := static_y
	for i in islands.size():
		var now := deck(i)
		if not solid(i) or now.position.y >= hit or not _overlaps_x(now, to.x, half_width):
			continue
		var prev := _previous[i]
		var pre_top := now.position.y if i == rider or not _was_solid[i] else prev.position.y
		var a := from.y - pre_top
		var b := to.y - now.position.y
		if a > EPS or b < 0.0:
			continue
		var t := clampf(-a / (b - a), 0.0, 1.0) if b - a > EPS else 0.0
		if _overlaps_x(now, lerpf(from.x, to.x, t), half_width):
			hit = now.position.y
	return hit
