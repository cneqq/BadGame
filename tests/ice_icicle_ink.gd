extends SceneTree
# Contact and phase timing belong to the simulation; here we feed a known
# snapshot to the actual Arena CanvasItem, including its camera and lights.
const Arena := preload("res://game/arena.tscn")
const Ink := preload("res://game/ice_icicle_ink.gd")
const Run := preload("res://game/run_model.gd")
const Lighting := preload("res://game/ambient_lighting.gd")
const CAM := 800.0
const WIDTH := 960.0
var checks:=0
var failures:=0
func _initialize()->void: call_deferred("_exercise")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func tap(a,box:Rect2)->void:
	for pressed in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=0
		ev.pressed=pressed
		ev.position=a.get_global_transform_with_canvas()*box.get_center()
		a._input(ev)
func snap(phase:String,age:float,tip_y:=206.0)->Dictionary:
	return {"x":1098.0,"ceiling_y":168.0,"anchor_y":206.0,"impact_y":327.0,"radius":6.0,"danger_half_width":25.0,
		"phase":phase,"age":age,"duration":.84 if phase=="warn" else .4,"tip_y":tip_y}
func _geometry()->void:
	var s:=snap("idle",3.0)
	var idle:=Ink.frame(s,CAM,WIDTH)
	ck(idle.tip==Vector2(298,206) and idle.mount==idle.tip,"hanging tip and mount match world coordinates")
	ck(is_equal_approx(idle.mount.y+(Ink.CROWN_Y-Ink.SOURCE_TIP.y)*idle.scale.y,s.ceiling_y),"painted crown meets actual ceiling")
	ck(idle.radius==s.danger_half_width and idle.radius>s.radius and idle.impact==Vector2(298,327),"mark and impact use model footprint")
	ck(not idle.warn and not idle.burst,"no warning at idle")
	for i in range(25):
		var age:=.84*i/24
		var f:=Ink.frame(snap("warn",age),CAM,WIDTH)
		ck(f.warn and f.impact==idle.impact and f.radius==idle.radius and f.mount==idle.mount and f.tip.y==idle.tip.y and absf(f.tip.x-idle.tip.x)<=1.61,"shake only tooth, never move its impact line")
	var falling:=Ink.frame(snap("fall",.2,270),CAM,WIDTH)
	ck(falling.warn and falling.tip==Vector2(298,270) and falling.mount==idle.mount,"fall follows simulated tip without redraw of the full cluster")
	var spent:=Ink.frame(snap("spent",.05,327),CAM,WIDTH)
	ck(spent.burst and not spent.warn and spent.impact==idle.impact,"spent shards begin on the surface, with no hazard line")
	ck(not Ink.frame(snap("spent",Ink.BURST+.01,327),CAM,WIDTH).burst,"debris is brief")
	ck(Ink.frame(s,0,WIDTH).is_empty() and Ink.frame(s,1800,WIDTH).is_empty(),"both offscreen sides culled")
	ck(Ink.frame({},0,WIDTH).is_empty() and Ink.frame(snap("oops",0),CAM,WIDTH).is_empty(),"absent or unknown state hidden")
	# Verify UVs stay on the supplied icicles cell; a rectangular crop of the
	# whole sprite would bring along four unrelated teeth and an entire ledge.
	var tex:Texture2D=load(Ink.ATLAS)
	var size:=Vector2(tex.get_size())
	for poly:Array in [Ink.CROWN,Ink.TOOTH]:
		var uv:=Ink._uv(poly,size)
		ck(uv.size()==poly.size(),"UV count")
		for i in range(poly.size()):
			var pixel:=uv[i]*size
			ck(pixel.is_equal_approx(Ink.CELL+poly[i]) and Rect2(Ink.CELL,Vector2(384,384)).has_point(pixel),"polygon uses only ice/icicles source")
		ck(Geometry2D.triangulate_polygon(PackedVector2Array(poly)).size()==(poly.size()-2)*3,"simple renderable polygon")
func paint(a,trace:Array[String],expected:Array[String],label:String)->void:
	trace.clear()
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(trace==expected,label+": expected %s, got %s"%[expected,trace])
func _exercise()->void:
	_geometry()
	var a=Arena.instantiate()
	var model:=FakeRun.new(true)
	a.model=model
	var trace:Array[String]=[]
	var ink:=InkSpy.new(trace)
	a.ice_icicle_ink=ink
	a.ambient_lighting=LightSpy.new(trace)
	root.add_child(a)
	a.set_process(false); a.set_physics_process(false)
	a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[0]);tap(a,a.SHOP_START)
	ck(model.state=="combat","launch from the real mobile menu")
	a.cam=CAM; a.camera_lift=16.0
	model.fixture=snap("idle",0)
	await paint(a,trace,["dark"],"does not leak into plains")
	model.stage=2; model.enter_stage(); model.foes.clear()
	model.fixture={}
	await paint(a,trace,["dark"],"absent route skipped")
	model.fixture=snap("idle",0); a.cam=0
	await paint(a,trace,["dark"],"offscreen skipped")
	ck(ink._atlas==null,"not loaded for absent stage, route, or offscreen contact")
	a.cam=CAM
	await paint(a,trace,["dark","idle"],"visible original ice")
	ck(ink._atlas!=null and ink._crown_uv.size()==Ink.CROWN.size() and ink._tooth_uv.size()==Ink.TOOTH.size(),"first visible draw uses original atlas")
	var cached=ink._atlas
	for phase in ["warn","fall","spent"]:
		model.fixture=snap(phase,.15,265 if phase=="fall" else (327 if phase=="spent" else 206))
		await paint(a,trace,["dark",phase],"visible "+phase)
	model.fixture=snap("spent",1,327)
	await paint(a,trace,["dark","spent"],"only attached frost remains")
	ck(ink.aligned and ink._atlas==cached,"preserves camera lift and reuses single texture through phases")
	a.queue_free()
	await process_frame
	print("Ice icicle renderer: %d checks, %d failed."%[checks,failures])
	quit(0 if failures==0 else 1)
class FakeRun extends Run:
	var fixture:Dictionary={}
	func optional_ice_icicle()->Dictionary:return fixture
class InkSpy extends Ink:
	var trace:Array[String]
	var aligned:=true
	func _init(into:Array[String])->void:trace=into
	func draw(c:CanvasItem,s:Dictionary,cam:float,width:float)->void:
		var f:=frame(s,cam,width)
		if not f.is_empty():
			trace.append(f.phase)
			aligned=aligned and is_equal_approx(c._world_draw_y,16.0) and is_equal_approx(cam,CAM)
		super.draw(c,s,cam,width)
class LightSpy extends Lighting:
	var trace:Array[String]
	func _init(into:Array[String])->void:trace=into
	func paint(view: CanvasItem,config: Array,stage:int,camera:float,hero_point:Vector2,clock:float,lift:float=0.0)->void:
		trace.append("dark");super.paint(view,config,stage,camera,hero_point,clock,lift)
