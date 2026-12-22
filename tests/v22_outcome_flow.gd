extends SceneTree
# Real arena input + end-of-run lifecycle; terminal battle states arise from
# the normal simulation with fixtures for late campaign state and last health.
const Result = preload("res://game/outcome_ink.gd")
const Run = preload("res://game/run_model.gd")
var failures := PackedStringArray()
var checks := 0
var draws := 0
var a

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures.append(what)
		push_error(what)

func input_point(where:Vector2) -> Vector2:
	return a.get_global_transform_with_canvas()*where

func touch(point:Vector2,down:bool,id:=1,canceled:=false) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=id
	ev.position=input_point(point)
	ev.pressed=down
	ev.canceled=canceled
	a._input(ev)

func tap(point:Vector2,id:=1) -> void:
	touch(point,true,id)
	touch(point,false,id)

func drag(point:Vector2,id:=1) -> void:
	var ev:=InputEventScreenDrag.new()
	ev.index=id
	ev.position=input_point(point)
	a._input(ev)

func key(code:Key,echo:=false) -> void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	ev.echo=echo
	a._input(ev)

func loss(view, r) -> void:
	r.hp=1.0
	r.immunity=0.0
	var foe:Dictionary=r.foes[0]
	r.bolts.append({"pos":r.p+Vector2(-12,-30),"vel":Vector2(1440,0),"life":1.0,"source":foe})
	view._physics_process(1.0/60)
	ck(r.state=="lost" and view.outcome.state=="lost","Actual model defeat enters result at frame zero")

func exercise() -> void:
	a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false) # Explicit frame timestep below; _draw is still real.
	a.draw.connect(func(): draws+=1)
	a.hero_unlocks.save_path="user://v22_outcome_%d.cfg"%OS.get_process_id()
	a.hero_unlocks.load_saved()
	var r=a.model
	a.begin()
	a.start_prepared()
	touch(a.layout.rect_for("attack").get_center(),true,4)
	ck(a.held.get(4)=="attack","Finger held on combat attack")
	loss(a,r)
	var elapsed:float=r.elapsed
	var visual_clock:float=a.clock
	ck(a.held.is_empty() and not a.outcome.ready() and is_zero_approx(a.outcome.fade()),"No stale held state; initial panel alpha is zero")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	touch(a.outcome_button_rect(1).get_center(),true,5)
	ck(r.state=="lost","Keys and touch cannot skip the result entrance")
	a._process(.125)
	ck(a.outcome.fade()>0 and a.outcome.fade()<1 and a.outcome.drop()>0 and a.outcome.drop()<Result.RISE,"Dim and translate interpolate mid-entrance")
	await process_frame
	await process_frame
	a._physics_process(.3)
	ck(is_equal_approx(r.elapsed,elapsed) and is_equal_approx(a.clock,visual_clock),"Final game frame and elapsed time remain frozen")
	a._process(.20)
	ck(a.outcome.ready() and is_equal_approx(a.outcome.shade_amount(),.78) and is_equal_approx(a.gutter.result_shade,.78),"Result animation completes and dims wide gutters")
	touch(a.outcome_button_rect(1).get_center(),false,4)
	touch(a.outcome_button_rect(1).get_center(),false,5)
	key(KEY_J)
	key(KEY_ENTER,true)
	ck(r.state=="lost","Releasing combat/early touches or held keyboard keys cannot replay")
	tap(a.PLAY.get_center())
	ck(r.state=="lost","Old pause rectangle is not a hidden replay action")
	var next:Vector2=a.outcome_button_rect(1).get_center()
	touch(next,true)
	drag(Vector2(30,40))
	touch(next,false)
	ck(r.state=="lost","Dragging off cancels the result press")
	touch(next,true,3)
	touch(next,false,3,true)
	ck(r.state=="lost","OS-cancelled touch cannot navigate")
	touch(next,true)
	var full:=Rect2(0,0,1200,616)
	var inset:=Rect2(138,68,841,468)
	a.layout_view(full,inset)
	touch(a.outcome_button_rect(1).get_center(),false)
	ck(r.state=="lost","Resize cancels a held result touch")
	var safe:Rect2=a.hud_safe()
	ck(safe.encloses(a.outcome.panel(safe)) and safe.encloses(a.outcome_button_rect(1)) and safe.encloses(a.outcome_button_rect(2)),"Result stays inside mobile-safe bounds")
	ck(is_equal_approx(a.outcome.panel(safe).get_center().x,safe.get_center().x),"Asymmetric safe inset controls centering")
	touch(a.outcome_button_rect(1).get_center(),true)
	ck(r.state=="lost","Result navigates on fresh release, not tap-down")
	touch(a.outcome_button_rect(1).get_center(),false)
	ck(r.state=="preparing" and r.pending_stage==0 and a.overlay=="shop","Defeat Replay genuinely opens prep")
	a.start_prepared()
	a.open_overlay("pause")
	tap(a.PLAY.get_center())
	ck(r.state=="combat" and a.overlay=="","Pause still resumes via former controls")
	loss(a,r)
	a._process(.34)
	key(KEY_ESCAPE)
	ck(r.state=="menu" and a.overlay=="" and is_zero_approx(a.gutter.result_shade),"Escape goes to main menu after result animation")
	a.begin()
	a.start_prepared()
	r.stage=3
	r.enter_stage()
	for foe in r.foes.duplicate(): r.harm(foe,foe.max_hp+100.0)
	a._physics_process(1.0/60)
	ck(r.state=="won" and a.outcome.state=="won" and a.hero_unlocked_notice and a.newest_unlock==2,"Real victory opens result and newly unlocked hero route")
	a._process(.34)
	await process_frame
	await process_frame
	key(KEY_KP_ENTER)
	ck(r.state=="menu" and a.overlay=="heroes" and a.hero_focus==2,"Keyboard victory CTA focuses newly unlocked hero")
	tap(a.HERO_PICK[2].get_center())
	a.start_prepared()
	ck(r.state=="combat" and r.hero==2,"Choosing unlocked hero starts from existing shop flow")
	r.stage=3
	r.enter_stage()
	for foe in r.foes.duplicate(): r.harm(foe,foe.max_hp+100.0)
	a._physics_process(1.0/60)
	a._process(.34)
	ck(r.state=="won" and not a.hero_unlocked_notice,"Replay win doesn't claim an existing hero is new")
	tap(a.outcome_button_rect(2).get_center())
	ck(r.state=="menu" and a.overlay=="","Victory secondary button returns to main menu")
	ck(Result.timer(62.65)=="01:02" and Result.timer(0)=="00:00","Time shown in elapsed play minutes and seconds")
	ck(draws>=2,"Actual Godot arena issued terminal draws")
	var save:String=a.hero_unlocks.save_path
	if FileAccess.file_exists(save): DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	a.queue_free()
	await process_frame
	await process_frame
	print("BADGAME v22 result: %d checks, %d draw calls, %s" % [checks,draws,failures])
	quit(0 if failures.is_empty() else 1)
