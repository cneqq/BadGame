extends SceneTree
# Ranking preview and spending use the same arena path as the touch UI.
var errs := PackedStringArray()

func _initialize() -> void: call_deferred("exercise")

func check(v: bool, label: String) -> void:
	if not v:
		errs.append(label)
		push_error(label)

func tap(view, spot: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=1
	event.position=view.get_global_transform_with_canvas()*(spot)
	event.pressed=true
	view._input(event)
	event.pressed=false
	view._input(event)

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.set_physics_process(false)
	var r = view.model
	r.start(0,27)
	r.points=6
	tap(view,view.HUD_ACTIONS["upgrade"].get_center())
	check(view.overlay=="upgrade","Normal HUD opens a two-card rank preview")
	check(view.upgrade_lines(1,1).has("+25%") and view.upgrade_lines(1,2).has("+30%"),"Preview compares actual Mark vulnerability values")
	check(view.upgrade_lines(0,4).has("+42%") and view.upgrade_lines(1,4).has("286"),"Original rank IV values carry through to cards")
	for i in range(3): tap(view,view.UPGRADE_CARDS[1].get_center())
	check(r.skill_ranks==[1,4] and r.points==3 and view.overlay=="upgrade","Three valid purchases spend three points")
	tap(view,view.UPGRADE_CARDS[1].get_center())
	check(r.skill_ranks==[1,5] and r.points==2,"Rank V reachable from same UI")
	tap(view,view.UPGRADE_CARDS[1].get_center())
	tap(view,view.UPGRADE_CARDS[1].get_center())
	check(r.points==1 and r.skill_ranks==[1,6],"The new cap rejects extra spending")
	tap(view,view.UPGRADE_BACK.get_center())
	check(view.overlay=="" and r.points==1,"Unspent upgrade point survives leaving the menu")
	r.start(1,27)
	check(view.upgrade_lines(0,4).has("1,95 с") and view.upgrade_lines(1,4).has("132"),"Both Archer upgrades have meaningful rank-4 stats")
	print("BADGAME v5 skill card checks: ",errs)
	quit(0 if errs.is_empty() else 1)
