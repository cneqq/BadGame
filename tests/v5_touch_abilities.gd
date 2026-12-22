extends SceneTree
# End-to-end touch input on the regular arena; foes isolated on the generated start pad.
const Run = preload("res://game/run_model.gd")
var failures := PackedStringArray()
var checks := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func tap(view, rect: Rect2, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position=view.get_global_transform_with_canvas()*(rect.get_center())
	event.pressed = true
	view._input(event)
	event.pressed = false
	view._input(event)

func ticks(view, count: int) -> void:
	for i in range(count):
		view._physics_process(1.0/60)

func select_hero(view, hero: int) -> void:
	view.menu()
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[hero])
	tap(view,view.GUIDEBACK)
	check(view.model.state=="combat" and view.model.hero==hero, "Live touch hero menu")
	view.model.start(hero,27)

func melee(r, idx: int, x: float) -> Dictionary:
	var e: Dictionary = r.foes[idx]
	e.x = x
	e.home = x
	e.y = Run.FLOOR
	e.home_y = Run.FLOOR
	e.hover = 0.0
	e.speed = 128.0
	e.style = "dig"
	e.range = 81.0
	e.cooldown = 0.4
	e.hp = 1000.0
	e.max_hp = 1000.0
	return e

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.hero_unlocks.archer_unlocked=true # Isolate abilities; unlock is covered separately.
	view.set_physics_process(false)
	var r = view.model

	select_hero(view,0)
	var a := melee(r,1,215.0)
	var b := melee(r,2,453.0)
	a.speed = 0.0
	b.speed = 0.0
	r.foes.assign([a,b])
	tap(view,view.layout.rect_for("mark"),2)
	ticks(view,26)
	check(is_equal_approx(1000.0-a.hp,Run.MARK_DAMAGE), "The originating Blood Mark damage remains unchanged")
	check(b.hp==1000.0, "Foe outside the circle remains unaffected")
	var hb: float = a.hp
	tap(view,view.layout.rect_for("attack"),2)
	var enhanced: float = hb-a.hp
	check(enhanced>r.stats().damage_max, "Follow-up touch strike exceeds the ordinary damage maximum")
	ticks(view,260)
	hb = a.hp
	tap(view,view.layout.rect_for("attack"),2)
	check(hb-a.hp>=r.stats().damage_min and hb-a.hp<=r.stats().damage_max, "Touch attack is normal after mark expiry")

	select_hero(view,1)
	var ice := melee(r,2,386.0)
	ice.speed = 150.0
	r.foes.assign([ice])
	r.face = -1
	tap(view,view.layout.rect_for("fury"),3)
	check(r.arrows.is_empty() and r.archer_plant>0, "Frost Arrow still plants before releasing")
	ticks(view,6)
	check(r.arrows.size()==1 and r.arrows[0].vel.x>0.0, "Frost Arrow targets the only visible enemy even if behind")
	var hit := false
	for i in range(54):
		ticks(view,1)
		if ice.hp<1000.0:
			hit = true
			break
	check(hit and absf(ice.hp-(1000.0-Run.FROST_DAMAGE))<0.01, "Released projectile itself deals Frost Arrow damage")
	var locked_x: float = ice.x
	ticks(view,50)
	check(is_equal_approx(ice.x,locked_x), "Frost stops enemy horizontal movement through their normal AI")
	ticks(view,72)
	check(ice.x<locked_x-20.0, "Enemy resumes pursuit after frost wears off")

	print("BADGAME v5 touch abilities: %d checks, %s" % [checks,failures])
	quit(0 if failures.is_empty() else 1)
