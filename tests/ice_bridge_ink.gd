extends SceneTree
# Confirm the production CanvasItem path reaches the real renderer and
# places the warning after darkness, before actors and the HUD.
const Arena := preload("res://game/arena.tscn")
const Ink := preload("res://game/ice_bridge_ink.gd")
const Run := preload("res://game/run_model.gd")
const Lighting := preload("res://game/ambient_lighting.gd")
const DECK := Rect2(1070,258,87,15)
const CAM := 800.0
const WIDTH := 960.0
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("_exercise")

func ck(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func tap(a,box:Rect2) -> void:
	for pressed in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=0
		ev.pressed=pressed
		ev.position=a.get_global_transform_with_canvas()*box.get_center()
		a._input(ev)

func snapshot(phase:String,age:float) -> Dictionary:
	return {"rect":DECK,"phase":phase,"age":age,"duration":.9}

func layout_checks() -> void:
	var idle:=Ink.frame(DECK,"idle",0.0)
	var crack:=Ink.frame(DECK,"crack",.7)
	ck(idle.index==4 and crack.index==5 and idle.src!=crack.src,"the supplied idle/crack frames stay distinct")
	ck(idle.dst==crack.dst and idle.dst.size.x==DECK.size.x and idle.dst.position.x==DECK.position.x,"warning retains the exact position and width of the same slab")
	ck(absf(idle.dst.position.y+idle.dst.size.y*.36-DECK.position.y)<.001,"top lip remains seated on the physical deck")
	ck(idle.src.size.y==94 and crack.src.size.y==94,"background stone does not protrude under the hanging bridge")
	var before:=Ink.frame(DECK,"broken",0.0)
	var falling:=Ink.frame(DECK,"broken",.35)
	ck(before.index==6 and falling.index==6 and before.src==falling.src,"the real broken frame is used while shards fall")
	ck(before.dst.size.x<DECK.size.x and before.dst.position.y>DECK.position.y,"the resting landing edge disappears immediately")
	ck(falling.dst.position.y>before.dst.position.y and falling.alpha<before.alpha,"falling depth and fade are monotonic")
	ck(falling.dst.end.y<DECK.position.y+83.0,"shards remain above the verified lower walkway")
	ck(Ink.frame(DECK,"broken",Ink.DEBRIS_TIME).is_empty() and Ink.frame(DECK,"broken",1.4).is_empty(),"settled broken state contains no fake bridge")
	ck(Ink.frame(Rect2(),"idle",0.0).is_empty() and Ink.frame(DECK,"unknown",0.0).is_empty(),"invalid state paints nothing")
	ck(Ink.on_screen(Rect2(DECK.position-Vector2(CAM,0),DECK.size),WIDTH),"culling follows view-space shift")
	ck(not Ink.on_screen(DECK,WIDTH),"off-screen bridge is culled")

func paint(a,trace:Array[String],expected:Array[String],label:String) -> void:
	trace.clear()
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(trace==expected,label+": expected %s, got %s"%[expected,trace])

func _exercise() -> void:
	layout_checks()
	var a = Arena.instantiate()
	var model := FakeRun.new(true)
	a.model=model
	var draw_trace:Array[String]=[]
	var bridge := BridgeSpy.new(draw_trace)
	a.ice_bridge_ink=bridge
	a.ambient_lighting=LightingSpy.new(draw_trace)
	root.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[0]);tap(a,a.SHOP_START)
	ck(a.model.state=="combat","real touch menu reaches the normal Arena")
	a.cam=CAM
	a.camera_lift=17.0
	await paint(a,draw_trace,["dark"],"non-ice stage")
	model.stage=2;model.enter_stage();model.foes.clear()
	await paint(a,draw_trace,["dark"],"ice route without bridge")
	model.test_bridge=snapshot("idle",0.0)
	await paint(a,draw_trace,["surface:idle:4","dark"],"idle slab")
	model.test_bridge=snapshot("crack",.03)
	await paint(a,draw_trace,["surface:crack:5","dark","warning:crack"],"early crack")
	model.test_bridge=snapshot("crack",.85)
	await paint(a,draw_trace,["surface:crack:5","dark","warning:crack"],"late crack")
	model.test_bridge=snapshot("broken",.17)
	await paint(a,draw_trace,["surface:broken:6","dark"],"falling shards")
	model.test_bridge=snapshot("broken",Ink.DEBRIS_TIME)
	await paint(a,draw_trace,["dark"],"settled broken state")
	model.test_bridge=snapshot("crack",.38)
	a.cam=0.0
	await paint(a,draw_trace,["dark"],"off-screen crack")
	ck(bridge.guarded_alignment,"view preserves real camera X and world transform Y")
	a.queue_free()
	await process_frame
	print("Ice bridge renderer: %d checks, %d failed."%[checks,failures])
	quit(0 if failures==0 else 1)

class FakeRun extends Run:
	var test_bridge:Dictionary={}
	func optional_ice_bridge() -> Dictionary: return test_bridge
	func scaffolds() -> Array:
		var existing:=super.scaffolds().duplicate()
		if test_bridge.get("phase","") in ["idle","crack"]: existing.append(test_bridge.rect)
		return existing

class BridgeSpy extends Ink:
	var trace:Array[String]
	var guarded_alignment:=true
	func _init(into:Array[String]) -> void: trace=into
	func surface(c:CanvasItem,state:Dictionary,camera_x:float,viewport_width:float) -> void:
		if not state.is_empty():
			var deck:Rect2=state.rect
			deck.position.x-=camera_x
			if on_screen(deck,viewport_width):
				var data:=frame(deck,state.phase,float(state.age))
				if not data.is_empty():
					trace.append("surface:%s:%d"%[state.phase,data.index])
					guarded_alignment=guarded_alignment and is_equal_approx(c._world_draw_y,17.0) and is_equal_approx(camera_x,CAM)
		super.surface(c,state,camera_x,viewport_width)
	func warning(c:CanvasItem,state:Dictionary,camera_x:float,viewport_width:float) -> void:
		if not state.is_empty() and state.phase=="crack":
			var deck:Rect2=state.rect
			deck.position.x-=camera_x
			if on_screen(deck,viewport_width): trace.append("warning:crack")
		super.warning(c,state,camera_x,viewport_width)

class LightingSpy extends Lighting:
	var trace:Array[String]
	func _init(into:Array[String]) -> void: trace=into
	func paint(view: CanvasItem,config: Array,stage: int,camera: float,hero_point: Vector2,clock: float,lift: float=0.0) -> void:
		trace.append("dark")
		super.paint(view,config,stage,camera,hero_point,clock,lift)
