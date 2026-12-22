extends SceneTree
# Independent dynamic check: control actions pass through the arena's actual touch path.
const Run = preload("res://game/run_model.gd")
var problems: Array[String] = []

func _initialize() -> void:
	call_deferred("exercise")

func touch(arena, index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position=arena.get_global_transform_with_canvas()*(pos)
	event.pressed = pressed
	arena._input(event)

func tap(arena, pos: Vector2) -> void:
	touch(arena, 0, pos, true)
	touch(arena, 0, pos, false)

func stop_physics_and_render(arena) -> void:
	arena.set_physics_process(false)
	arena.set_process(false)

func exercise() -> void:
	var arena = load("res://game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	arena.hero_unlocks.archer_unlocked=true # Isolate abilities; unlock is covered separately.
	await process_frame
	stop_physics_and_render(arena)
	tap(arena, arena.home_art.action_rect(0).get_center())
	tap(arena, arena.HERO_PICK[1].get_center())
	tap(arena, arena.GUIDEBACK.get_center())
	var r = arena.model
	if r.hero != 1 or r.state != "combat":
		fail("Phone menu did not enter the archer arena")
	# Flat, unobstructed arrival pad. Remove unrelated enemies, move one
	# ground melee enemy to the edge of the pad without changing its stats.
	r.stage = 1
	r.enter_stage()
	var e: Dictionary = r.foes[0]
	r.foes.assign([e])
	e.x = 464.0
	e.home = e.x
	e.y = Run.FLOOR
	r.p.x = 21.0
	r.face = 1
	var before: float = e.hp
	for i in range(50):
		arena._physics_process(1.0/60)
	if e.alert:
		fail("An unprovoked ground enemy aggroed from 443 px")
	tap(arena, arena.layout.rect_for("attack").get_center())
	var first_hit_gap := 0.0
	for i in range(65):
		arena._physics_process(1.0/60)
		if e.hp < before:
			first_hit_gap = absf(e.x - r.p.x)
			break
	if not e.alert or first_hit_gap < 400.0:
		fail("Archer's real touch shot did not aggro at more than 400 px")
	var approach_start: float = e.x
	for i in range(90):
		arena._physics_process(1.0/60)
	if e.x >= approach_start - 60.0:
		fail("Enemy that received long range damage did not move toward the archer")
	var hp_before: float = r.hp
	for i in range(380):
		arena._physics_process(1.0/60)
		if r.hp < hp_before: break
	if r.hp >= hp_before:
		fail("Enemy never hit the stationary archer after a distant hit")

	var retreat_start: float = e.x
	# Relocate the hero to emulate already escaping beyond the spawn leash.
	# Enemy must return using its actual movement ticks, not snap backwards.
	r.p = Vector2(2200.0,Run.FLOOR)
	arena._physics_process(1.0/60)
	if e.alert or absf(e.x - retreat_start) > 18.0:
		fail("After escape, enemy did not disengage or teleported home")
	for i in range(720):
		arena._physics_process(1.0/60)
		if absf(e.x - e.home) <= 5.0: break
	if e.alert or absf(e.x - e.home) > 5.0:
		fail("Enemy did not return to spawn after a retreat past its leash")

	print("BADGAME v4 touch: first shot distance %.1f px; %s" % [first_hit_gap,"pursuit, enemy hit and return to spawn verified" if problems.is_empty() else str(problems)])
	quit(0 if problems.is_empty() else 1)

func fail(message: String) -> void:
	problems.append(message)
	push_error(message)
