extends SceneTree

const Motion:=preload("res://game/expansion_motion.gd")
var failures:=0
var checks:=0

func expect(ok:bool, message:String) -> void:
	checks+=1
	if not ok:
		push_error(message)
		failures+=1

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.model.start(0,2)
	var model=a.model
	var captures:=Capture.new()
	a.expansion_motion=captures
	var width:float=model.width()
	var observed_slopes:=0
	var old_roots:=PackedVector2Array()
	for cam in range(0,roundi(width)-900,311):
		var roots:=Motion.grass_roots(cam,width,model.floor_y_at)
		expect(roots==Motion.grass_roots(cam,width,model.floor_y_at),"same camera / seed produces exactly the same decoration")
		expect(roots.size()>0 and roots.size()<=42,"grass remains visible over the map with bounded draw cost")
		for r in roots:
			expect(is_equal_approx(r.y,model.floor_y_at(r.x)+.75),"each stem touches the true ground profile")
			expect(r.x>=12 and r.x<=width-12,"stem cannot spawn off-map")
			if not is_equal_approx(model.floor_y_at(r.x-1),model.floor_y_at(r.x+1)): observed_slopes+=1
			if not old_roots.is_empty() and r.x<cam+670 and r.x>=cam-24:
				expect(r in old_roots,"grass stays in world coordinates through camera motion")
		old_roots=roots
	expect(observed_slopes>0,"at least one clump is exercising a real slope")
	a.cam=185
	a.camera_lift=21
	a.queue_redraw()
	await process_frame
	await process_frame
	expect(0 in captures.stages,"actual Arena draw includes scenery with camera lift")
	model.start(0,2)
	model.stage=2
	model.enter_stage()
	a.cam=270
	a.queue_redraw()
	await process_frame
	await process_frame
	expect(2 in captures.stages and not captures.crystal.is_empty(),"actual Ice Cave Arena draws a grounded crystal")
	if not captures.crystal.is_empty():
		expect(is_equal_approx(captures.crystal.back().y,model.floor_y_at(594)+.5),"crystal texture anchors to live terrain")
	a.queue_free()
	await process_frame
	print("Scenery-ground checks: ",checks,"; failures: ",failures)
	quit(0 if failures==0 else 1)

class Capture extends Motion:
	var stages:Array[int]=[]
	var crystal:Array[Vector2]=[]
	func scenery(c:CanvasItem,stage:int,cam:float,time:float,world_width:float,floor_at:Callable) -> void:
		stages.append(stage)
		super.scenery(c,stage,cam,time,world_width,floor_at)
	func sprite(c:CanvasItem,sheet:String,index:int,feet:Vector2,width:float,alpha:=1.0,crop:=1.0,tint:=Color.WHITE) -> void:
		if sheet=="ice" and index==10: crystal.append(feet)
		super.sprite(c,sheet,index,feet,width,alpha,crop,tint)
