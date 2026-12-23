extends SceneTree
# Check actual arena wiring and model cues, not just decoded streams.
const Draft = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Sound = preload("res://game/soundscape.gd")
const Run = preload("res://game/run_model.gd")
var problems := PackedStringArray()
var emitted := PackedStringArray()

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, label: String) -> void:
	if not ok:
		problems.append(label)
		push_error(label)

func tap(view, x: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=1
	event.position=view.get_global_transform_with_canvas()*(x)
	event.pressed=true
	view._input(event)
	event.pressed=false
	view._input(event)

func active_cue(audio, id: String) -> bool:
	for voice in audio.voices:
		if voice.playing and voice.stream==Sound.BANK[id]:
			return true
	return false

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_physics_process(false)
	var r = view.model
	var audio = view.soundscape
	check(audio!=null,"Arena attaches actual registered audio node")
	if audio==null: quit(1);return
	view.appearance.muted=false
	view.appearance.volume=.70
	view.apply_audio_preferences()
	r.audio_cue.connect(func(id: String): emitted.append(id))
	view._process(.01)
	check(not audio.bed.playing,"Menu remains quiet")
	tap(view,view.home_art.action_rect(0).get_center())
	tap(view,view.HERO_PICK[0].get_center())
	check(r.state=="combat" and view.overlay=="","Fresh selection enters plains with no opening shop")
	view._process(.01)
	check(audio.bed.playing and audio.bed.stream==Sound.STAGES[0],"Starting a level plays correct field bed")
	audio.set_muted(true)
	audio.set_muted(false)
	tap(view,view.layout.rect_for("attack").get_center())
	check(emitted.has("swing") and active_cue(audio,"swing"),"Attack audio reaches a live one-shot voice")
	tap(view,view.layout.rect_for("jump").get_center())
	for i in range(75): view._physics_process(1.0/60)
	check(emitted.has("jump") and emitted.has("land"),"Jump and landing emit real cues")
	view.open_overlay("pause")
	view._process(.01)
	check(not audio.bed.playing,"Pause silences ambience")
	view.clear_overlay()
	view._process(.01)
	check(audio.bed.playing,"Continuing resumes stage ambience")
	r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
	tap(view,view.GATE.get_center())
	check(Draft.on_arena(view),"Real portal and passive open first shop")
	tap(view,view.SHOP_TABS[1].get_center())
	tap(view,view.item_rect(1).get_center())
	check(active_cue(audio,"purchase"),"Touch-buy fires the purchase cue")
	tap(view,view.SHOP_START.get_center())
	view._process(.01)
	check(r.stage==1 and audio.bed.playing and audio.bed.stream==Sound.STAGES[1],"Next level has correct cave bed")
	r.hp=-5.0 # Fixture: an already exhausted hero reaches the result screen.
	view._physics_process(1.0/60)
	view._process(.01)
	check(r.state=="lost" and active_cue(audio,"defeat") and not audio.bed.playing,"Game over stops ambience and plays defeat cue")
	view.appearance.muted=true
	view.apply_audio_preferences()
	check(not active_cue(audio,"defeat") and not audio.bed.playing,"Mute stops current playback")
	# Let the Dummy mixer process pending voice stops before freeing players.
	view.soundscape.set_muted(true)
	Engine.max_fps=60
	await create_timer(.35).timeout
	view.queue_free()
	await create_timer(.11).timeout
	print("BADGAME v6 audio arena: ",problems)
	quit(0 if problems.is_empty() else 1)
