extends SceneTree
# Drive the normal touch arena; the dummy headless renderer can check the draw callback
# and render-state, but does not measure phone pixels or GPU performance.
const Run = preload("res://game/run_model.gd")
const FX = preload("res://game/combat_fx.gd")
const Motion = preload("res://game/actor_motion.gd")
var failures := PackedStringArray()
var checks := 0
var draws := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func event(view, rect: Rect2, down: bool, finger: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position=view.get_global_transform_with_canvas()*(rect.get_center())
	e.pressed = down
	view._input(e)

func tap(view, rect: Rect2, finger: int = 0) -> void:
	event(view,rect,true,finger)
	event(view,rect,false,finger)

func ticks(view, count: int) -> void:
	for i in range(count):
		view._physics_process(1.0/60.0)

func select_hero(view, hero: int) -> void:
	view.menu()
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[hero])
	tap(view,view.GUIDEBACK)
	view.model.start(hero,27)

func place_foe(view, x: float, speed: float) -> Dictionary:
	var r = view.model
	var e: Dictionary = r.foes[2]
	e.x = x
	e.home = x
	e.y = Run.FLOOR
	e.home_y = Run.FLOOR
	e.hover = 0.0
	e.speed = speed
	e.style = "dig"
	e.range = 81.0
	e.cooldown = .4
	e.hp = 1000.0
	e.max_hp = 1000.0
	r.foes.assign([e])
	return e

func has_fx(r, kind: String, boosted: bool=false) -> bool:
	for fx in r.effects:
		if fx.kind==kind and (not boosted or fx.get("boosted",false)): return true
	return false

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.hero_unlocks.archer_unlocked=true # Isolate abilities; unlock is covered separately.
	view.set_physics_process(false)
	view.draw.connect(func(): draws+=1)
	var r = view.model
	await process_frame
	select_hero(view,0)
	var marke := place_foe(view,215.0,0.0)
	tap(view,view.layout.rect_for("mark"),2)
	ticks(view,15)
	check(r.marks.size()==1 and not r.marks[0].hit,"Mark preparation still uses the living stamp")
	view.queue_redraw()
	await process_frame
	ticks(view,11)
	var full_mark := FX.timer_part(marke.marked,marke.mark_total)
	check(full_mark>.97 and has_fx(r,"blood_apply"),"Hit creates mark badge and one flash")
	tap(view,view.layout.rect_for("attack"),2)
	check(has_fx(r,"damage",true),"Boosted hit explicitly selects pink sparks")
	view.queue_redraw()
	await process_frame
	ticks(view,120)
	check(FX.timer_part(marke.marked,marke.mark_total)<.55 and marke.marked>0.0,"Mark rim shrinks with the timer")
	ticks(view,129)
	check(FX.timer_part(marke.marked,marke.mark_total)==0.0,"No stale mark display")

	select_hero(view,1)
	var frozen := place_foe(view,386.0,115.0)
	r.face = -1
	tap(view,view.layout.rect_for("fury"),3)
	ticks(view,6)
	check(view.frost_trails.size()==1 and view.frost_trails[0].points.size()==2,"Only Frost gets its own capped ribbon")
	var first_point: Vector2 = view.frost_trails[0].points[0]
	ticks(view,4)
	check(view.frost_trails.size()==1 and view.frost_trails[0].points.size()>2 and view.frost_trails[0].points[0]==first_point,"Trail remembers positions, not just tangent")
	view.queue_redraw()
	await process_frame
	ticks(view,10)
	for i in range(45):
		if has_fx(r,"frost_hit"): break
		ticks(view,1)
	check(has_fx(r,"frost_hit") and view.frost_trails.is_empty(),"Impact replaces the projectile ribbon without leaving a stale trail")
	check(FX.root_part(frozen,Run.FROST_ROOT)>.97 and Motion.foe_frames(frozen,r.elapsed)==Vector2i.ZERO,"Blue rim and immobile pose follow the root")
	view.queue_redraw()
	await process_frame
	ticks(view,39)
	check(FX.root_part(frozen,Run.FROST_ROOT)<.52 and frozen.rooted>0.0,"Frost rim shrinks at the gameplay rate")
	ticks(view,48)
	check(FX.root_part(frozen,Run.FROST_ROOT)==0.0,"No stale root display")

	select_hero(view,0)
	var steer: Rect2 = view.layout.rect_for("right")
	event(view,steer,true,1)
	ticks(view,17)
	check(not view.boot_dust.is_empty(),"Distance-based running puffs attach to the stride")
	event(view,steer,false,1)
	var jump: Rect2 = view.layout.rect_for("jump")
	tap(view,jump,2)
	check(not r.grounded and Motion.hero_frames(r,view.stride_turns).x==0,"Lower jump starts on the takeoff atlas key")
	for i in range(66):
		ticks(view,1)
		if r.grounded: break
	check(view.landing_compress>0.0 and view.boot_dust.is_empty(),"Landing rebounds after running particles expire")
	ticks(view,3)
	var shape := Motion.landing_scale(view.landing_compress)
	check(shape.x>1.0 and shape.y<1.0,"Sole-anchored recovery shape")
	ticks(view,12)
	check(view.landing_compress==0.0 and Motion.landing_scale(0.0).is_equal_approx(Vector2.ONE),"Landing returns to original dimensions")
	check(draws>0,"Normal CanvasItem draw was dispatched")
	print("BADGAME v5 combat visuals: %d checks, %s" % [checks,failures])
	quit(0 if failures.is_empty() else 1)
