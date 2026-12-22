extends SceneTree
# Follows the actual mobile touch entry points rather than starting the model directly.
var failures: Array[String] = []
var count := 0

func _initialize() -> void: call_deferred("probe")

func check(ok: bool, what: String) -> void:
	count += 1
	if not ok:
		failures.append(what)
		push_error(what)

func touch(a, pos: Vector2, down: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = a.get_global_transform_with_canvas()*pos
	event.pressed = down
	a._input(event)

func tap(a, pos: Vector2) -> void:
	touch(a,pos,true)
	touch(a,pos,false)

func capture(label: String) -> void:
	var folder := OS.get_environment("BADGAME_VISUAL_FIXTURES")
	if folder.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(folder.path_join(label+".png"))==OK,"Rendered "+label)

func probe() -> void:
	var a = load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	await process_frame
	var file := "user://v18-integration-heroes-%d.cfg" % OS.get_process_id()
	a.hero_unlocks.save_path = file
	a.hero_unlocks.load_saved()
	# The first visit is locked: tapping the card cannot bypass campaign progress.
	tap(a,a.home_art.action_rect(0).get_center())
	check(a.overlay=="heroes","Play opens hero picker")
	check(a.HERO_PICK.size()==3,"Three hero cards")
	var card: Vector2 = a.HERO_PICK[2].get_center()
	tap(a,card)
	check(a.overlay=="heroes" and a.model.state=="menu","Locked card cannot begin a run")
	# Fixture: enter the last location and actually route boss death through combat,
	# then let the same Arena tick used by gameplay persist the unlock.
	a.model.start(0,77)
	a.model.stage=3
	a.model.enter_stage()
	a.clear_overlay()
	var boss: Dictionary = a.model.foes[-1]
	check(boss.sprite=="boss_night_butcher","Campaign fixture contains the real boss")
	a.model.foes.assign([boss])
	a.model.harm(boss,100000.0)
	a._physics_process(1.0/60.0)
	check(a.model.final_boss_defeated and a.model.state=="won","Last boss defeat completes the campaign")
	var cfg := ConfigFile.new()
	check(cfg.load(file)==OK,"Final victory persists hero access")
	a.menu()
	a.hero_unlocks.load_saved()
	tap(a,a.home_art.action_rect(0).get_center())
	await capture("hero-picker")
	tap(a,card)
	check(a.model.hero==2 and a.model.state=="preparing","Unlocked card enters actual pre-level shop")
	tap(a,a.GUIDEBACK.get_center())
	check(a.model.hero==2 and a.model.state=="combat" and a.model.stage==0,"Shop starts a fresh Butcher run")
	await capture("hero-game")
	check(a.model.max_hp>=700.0 and a.model.max_hp<a.model.FOE_HP_SCALE[3]*1600.0,"Hero HP independent of the boss")
	await process_frame
	var x: float = a.model.p.x
	var move: Vector2 = a.layout.rect_for("right").get_center()
	touch(a,move,true,1)
	for i in range(10): a._physics_process(1.0/60.0)
	touch(a,move,false,1)
	check(a.model.p.x>x+3.0,"Actual movement control")
	tap(a,a.layout.rect_for("jump").get_center())
	a._physics_process(1.0/60.0)
	check(not a.model.grounded and a.model.v.y<0.0,"Actual jump control")
	for i in range(100): a._physics_process(1.0/60.0)
	check(a.model.grounded,"Lands with standard terrain physics")
	tap(a,a.layout.rect_for("attack").get_center())
	a._physics_process(1.0/60.0)
	check(a.model.visual_attack_kind=="attack" and a.model.visual_attack_at>=0.0,"Actual attack control")
	for i in range(60): a._physics_process(1.0/60.0)
	var was: float = a.model.mana
	tap(a,a.layout.rect_for("fury").get_center())
	check(a.model.cooldowns[0]>0.0 and a.model.mana<was,"First touch skill triggers hook and spends mana")
	for i in range(23): a._physics_process(1.0/60.0)
	await capture("hero-hook")
	for i in range(62): a._physics_process(1.0/60.0)
	was=a.model.mana
	tap(a,a.layout.rect_for("mark").get_center())
	check(a.model.cooldowns[1]>0.0 and a.model.mana<was,"Second touch skill triggers cleaver and spends mana")
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	a.queue_free()
	await process_frame
	await process_frame
	print("v18 Butcher touch integration: %d checks, %d failures." % [count,failures.size()])
	quit(0 if failures.is_empty() else 1)
