extends SceneTree
# Real model events, unchanged touch geometry, altitude dead zone and actual audio mix.
const Run=preload("res://game/run_model.gd")
const S=preload("res://game/soundscape.gd")
const Ambient=preload("res://game/ambient_lighting.gd")
var problems:=PackedStringArray()
var emitted:=PackedStringArray()
func _initialize(): call_deferred("exercise")
func check(ok:bool,what:String):
	if not ok:
		problems.append(what)
		push_error(what)
func capture_max(c:AudioEffectCapture)->float:
	var peak:=0.0
	for frame in c.get_buffer(c.get_frames_available()): peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	return peak
func screen(a,path:String)->void:
	a.queue_redraw()
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img!=null and not img.is_empty() and img.save_png(path)==OK,"render screenshot "+path)
func exercise():
	var a=load("res://game/arena.tscn").instantiate()
	# Keep this historical fixture on the original shop economy.
	a.model=Run.new()
	root.add_child(a)
	a.set_physics_process(false)
	a.set_process(false)
	a.soundscape.set_muted(true)
	a.model.audio_cue.connect(func(key:String):emitted.append(key))
	var m=a.model
	a.begin(0)
	check(m.buy("health_potion"),"purchase fixture")
	a.start_prepared()
	m.world.generate(41)
	var jump_pt:Vector2=a.layout.rect_for("jump").get_center()
	m.jump()
	for t in range(90): a._physics_process(1./60)
	check(a.camera_lift==0 and emitted.count("land")==1,"ordinary jump no camera, one landing cue")
	var first:=0.
	for t in range(180):
		var old:float=a.camera_lift
		a.update_camera_lift(120.,1./60.)
		if t==0: first=a.camera_lift
		check(a.camera_lift>=old and a.camera_lift-old<4.,"smooth rise")
	var peak:float=a.camera_lift
	check(peak==48. and first>0. and first<4. and a.at(jump_pt)=="jump","48 px capped camera and unchanged touch target")
	var half:float=a.camera_lift
	a.update_camera_lift(Run.FLOOR,.16)
	half=a.camera_lift
	check(half>0. and half<peak,"smooth descent")
	for t in range(250): a.update_camera_lift(Run.FLOOR,1./60.)
	check(a.camera_lift==0.,"back to floor")
	a.update_camera_lift(150.,8.)
	a.reset_motion()
	check(a.camera_lift==0.,"reset for next map")
	var lights:=Ambient.new()
	var lamps:=[{"x":310.,"y":184.,"radius":104.,"color":Color.WHITE}]
	lights.rebuild(0,lamps,1,42.)
	check(lights.alpha_at(Vector2(310,226)) < .07 and lights.alpha_at(Vector2(310,152))>.40,"lifted torches align with lifted world")
	var rail:Rect2=m.ladders()[0]
	m.p=Vector2(rail.get_center().x,rail.end.y); m.v=Vector2.ZERO; m.grounded=true
	m.jump_or_climb()
	for t in range(10): a._physics_process(1./60.)
	check(emitted.has("rung"),"actual ladder ascent")
	check(m.drop_one_level() and emitted.has("drop"),"one-way drop cue")
	m.hp=m.max_hp-35.
	a.use_slot(0)
	check(emitted.count("drink")==1,"successful use audible")
	a.use_slot(0)
	check(emitted.count("drink")==1,"empty slot silent")
	m.ability(0); m.ability(0)
	check(emitted.count("fury")==1,"no duplicate spell on cooldown")
	m.gain_xp(m.xp_target())
	check(emitted.has("level_up"),"level gained feedback")
	m.foes[0].hp=0.;m.advance(1./60.,0,false)
	check(emitted.has("coin"),"defeat drops feedback")
	var audio=a.soundscape
	audio.set_volume(.7);audio.set_scene(3,true);audio.set_muted(false)
	check(audio.bed.playing and audio.bed.stream==S.STAGES[3] and audio.bed.stream.loop,"night ambience starts and loops")
	audio.set_scene(3,false)
	var capture:=AudioEffectCapture.new();capture.buffer_length=.6
	var slot:=AudioServer.get_bus_effect_count(0);AudioServer.add_bus_effect(0,capture)
	await create_timer(.14).timeout
	capture.clear_buffer()
	check(audio.cue("night_chain"),"new attack cue playable")
	await create_timer(.23).timeout
	var signal_peak:=capture_max(capture)
	check(signal_peak>.01 and signal_peak<.65,"actual samples reach mixer at bounded level")
	audio.set_muted(true)
	await create_timer(.14).timeout
	capture.clear_buffer()
	check(not audio.cue("fury") and not audio.cue("night_slam"),"mute blocks new sounds")
	await create_timer(.15).timeout
	check(capture_max(capture)<.0001 and not audio.bed.playing,"silent mixer and bed while muted")
	AudioServer.remove_bus_effect(0,slot)
	var preview:=OS.get_environment("V16_CAMERA_RENDER_DIR")
	if not preview.is_empty() and DisplayServer.get_name()!="headless":
		m.p=Vector2(465.,130.);m.v=Vector2.ZERO;m.ability(1);a.cam=0.;a.camera_lift=0.;a.clock=2.
		a.update_home_visibility()
		await screen(a,preview+"/camera-level.png")
		a.camera_lift=42.
		await screen(a,preview+"/camera-lift.png")
	print("BADGAME v16 camera/audio: lift %.1f first %.2f descent %.2f; mix %.4f; %s"%[peak,first,half,signal_peak,problems])
	a.queue_free()
	await create_timer(.35).timeout
	quit(0 if problems.is_empty() else 1)
