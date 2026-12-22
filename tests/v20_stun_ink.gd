extends SceneTree
# Confirm exact hook timing and visual position through the real Arena entry.
const Ink=preload("res://game/status_stun_ink.gd")
const STEP:=1.0/60.0
var checks:=0
var errors:=PackedStringArray()
var frames:=0

class MarkProbe:
	var center_points:=PackedVector2Array()
	var fills:=0
	func draw_set_transform(_pos:Vector2)->void: pass
	func draw_polyline(_points:PackedVector2Array,_c:Color,_width:float,_aa:bool)->void: pass
	func draw_colored_polygon(_points:PackedVector2Array,_c:Color)->void: fills+=1
	func draw_circle(at:Vector2,_r:float,_c:Color,_filled:bool,_width:float,_aa:bool)->void: center_points.append(at)

func _initialize()->void: call_deferred("_exercise")

func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors.append(msg)
		push_error(msg)

func _exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func(): frames+=1)
	var m=a.model
	await process_frame
	var plain:=MarkProbe.new()
	Ink.paint(plain,Vector2(350,320),12.8,0.0)
	Ink.paint(plain,Vector2(350,320),12.8,-1.0)
	ck(plain.fills==0,"Inactive stun never submits a star or glow")
	for h in range(3):
		m.start(h,113)
		m.stage=3
		m.enter_stage()
		var boss:Dictionary=m.foes[-1]
		m.foes.assign([boss])
		m.p=Vector2(float(boss.x)-264.0,boss.y)
		m.grounded=true
		m.hp=m.max_hp
		boss.cooldown=0.0
		ck(not Ink.visible(m.night_stun_left),"No visual before the hook")
		for i in range(160):
			a._physics_process(STEP)
			if m.night_hook_latched: break
		ck(m.night_hook_latched and Ink.visible(m.night_stun_left),"Stun visual switches on at hook contact before the pull")
		for i in range(35):
			a._physics_process(STEP)
			if not m.night_hook_latched: break
		ck(Ink.visible(m.night_stun_left) and is_equal_approx(m.night_stun_left,1.0),"Stun visual stays active through arrival")
		a.queue_redraw()
		await process_frame
		await process_frame
		var point:=Vector2(1840,288)
		for f in [-1,1]:
			var ma:Vector2=Ink.anchor(point,1420.0,28.0,h,f)
			var moved:Vector2=Ink.anchor(point+Vector2(32,-46),1440,40.0,h,f)
			ck(moved-ma==Vector2(12,-34),"Orbit follows both view axes once, including camera lift")
			ck(ma.y<point.y+28.0-80 and absf(ma.x-420.0)<21,"Orbit is above the true character silhouette")
			var squeezed:Vector2=Ink.anchor(point,1420,28.0,h,f,Vector2(.92,.9))
			ck(squeezed.y>ma.y and absf(squeezed.x-420.0)<absf(ma.x-420.0),"Visual size influences the status placement on each facing")
		var at:=Vector2(350,320)
		var stage_one:=MarkProbe.new()
		Ink.paint(stage_one,at,m.elapsed,m.night_stun_left)
		ck(stage_one.fills==2 and stage_one.center_points[0]!=stage_one.center_points[1],"Active renderer yields a distinguishable orbit of two stars")
		for i in range(6): a._physics_process(STEP)
		var in_motion:=MarkProbe.new()
		Ink.paint(in_motion,at,m.elapsed,m.night_stun_left)
		ck(in_motion.center_points[1].distance_to(stage_one.center_points[1])>5.0,"Stars visibly progress in six physics ticks")
		a.open_overlay("pause")
		var remain:float=m.night_stun_left
		a._physics_process(.3)
		var paused:=MarkProbe.new()
		Ink.paint(paused,at,m.elapsed,m.night_stun_left)
		ck(paused.center_points==in_motion.center_points and m.night_stun_left==remain,"Pause freezes status orbit and expiration")
		a.clear_overlay()
		for i in range(60): a._physics_process(STEP)
		ck(not Ink.visible(m.night_stun_left),"No lingering visual after the stun expires")
		a.queue_redraw()
		await process_frame
		await process_frame
	ck(frames>=6,"The actual scene drew active and inactive states across all three heroes")
	a.queue_free()
	await process_frame
	print("v20 stun orbit: %d checks, %d failures." %[checks,errors.size()])
	quit(0 if errors.is_empty() else 1)
