extends SceneTree
# The real touch control starts a continuous climb, without passing a climb
# axis to Run.advance. Only the resulting displacement should cost HP.
const Arena := preload("res://game/arena.tscn")
const Run := preload("res://game/run_model.gd")
const STEP := 1.0/60.0
const SEED := 456
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("_exercise")

func ck(value:bool,label:String)->void:
	checks+=1
	if not value:
		failures+=1
		push_error(label)

func tap(a,box:Rect2)->void:
	for down:bool in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.pressed=down
		event.position=a.get_global_transform_with_canvas()*box.get_center()
		a._input(event)

func _exercise()->void:
	var a:=Arena.instantiate()
	root.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	var r=a.model
	r.start(0,SEED)
	r.stage=1
	r.enter_stage()
	var keeper:Dictionary=r.foes.filter(func(e):return e.style=="seeker_boss")[0]
	r.foes.assign([keeper])
	r.p=Vector2(keeper.x-80,keeper.y)
	r.grounded=true
	r.immunity=0.0
	keeper.cooldown=0.0
	keeper.boss_cast_count=1
	a._physics_process(STEP)
	ck(keeper.boss_mode=="rupture","Real mine boss selects Rupture")
	for i in 70:
		a._physics_process(STEP)
		if r.rupture_left>0.0: break
	ck(r.rupture_left>3.9,"Real windup connects before the traversal check")
	r.foes.clear()
	r.bolts.clear()
	# Place the player at the generated entrance, then press the normal HUD
	# button. This deliberately does not write the ascent state directly.
	var rail:=Rect2()
	for candidate:Rect2 in r.ladders():
		if candidate.size.y<25.0: continue
		r.p=Vector2(candidate.get_center().x,candidate.end.y)
		r.grounded=true
		if r.ascent_candidate()==candidate:
			rail=candidate
			break
	ck(rail.has_area(),"Seed has a normal climbable ladder")
	r.hp=r.max_hp*.65
	var hp:float=r.hp
	var y:float=r.p.y
	tap(a,a.hud_control_rect("jump"))
	ck(r.ascent_rail==rail and r.climbing,"Ordinary touch selects this rail")
	for i in 9: a._physics_process(STEP)
	var rise:float=y-r.p.y
	var cost:float=hp+r.hp_regen()*STEP*9.0-r.hp
	ck(rise>20.0 and is_equal_approx(cost,.18*rise),"Rupture charges actual ascent distance, not just horizontal input")
	# Let the same game path reach the finite top. It must not continue
	# charging from the stale ladder once feet are planted.
	for i in 60:
		if not r.ascent_rail.has_area(): break
		a._physics_process(STEP)
	ck(r.grounded and not r.ascent_rail.has_area() and r.rupture_left>0.0,"Ascent ends while Rupture is still active")
	hp=r.hp
	a._physics_process(STEP)
	ck(is_equal_approx(r.hp-hp,r.hp_regen()*STEP),"Waiting at top costs no HP")
	# An identical external status clock must not convert gravity into HP loss.
	r.p=Vector2(120,r.floor_y_at(120)-80.0)
	r.grounded=false
	r.v=Vector2(0,150)
	hp=r.hp
	y=r.p.y
	for i in 9: a._physics_process(STEP)
	ck(r.p.y>y+18.0 and is_equal_approx(r.hp-hp,r.hp_regen()*STEP*9.0),"Free fall still causes no Rupture damage")
	a.queue_free()
	await process_frame
	print("Guardian Rupture ascent: %d checks, %d failed."%[checks,failures])
	quit(0 if failures==0 else 1)
