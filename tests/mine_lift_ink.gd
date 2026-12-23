extends SceneTree
# Drive the normal touch menu and Arena CanvasItem, using three deterministic
# simulation snapshots so this view test isn't coupled to the physics clock.
const Arena := preload("res://game/arena.tscn")
const Ink := preload("res://game/mine_lift_ink.gd")
const Run := preload("res://game/run_model.gd")
const Lighting := preload("res://game/ambient_lighting.gd")
const Bounds := preload("res://game/expansion_bounds.gd")
const CAM := 800.0
const WIDTH := 960.0
const X := 1384.0
const BOTTOM := 432.0
const TOP := BOTTOM-76.0
var checks:=0
var problems:=0

func _initialize() -> void: call_deferred("_exercise")

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		problems+=1
		push_error(what)

func state(y:float,phase:StringName) -> Dictionary:
	return {"deck":Rect2(X-24.0,y,48.0,12.0),"top_y":TOP,"bottom_y":BOTTOM,"phase":phase,"occupied":false}

func geometry() -> void:
	var a:=Ink.frame(state(BOTTOM,&"idle"),CAM,WIDTH)
	var b:=Ink.frame(state(BOTTOM-33,&"up"),CAM,WIDTH)
	var c:=Ink.frame(state(BOTTOM-33,&"down"),CAM,WIDTH)
	var d:=Ink.frame(state(TOP,&"idle"),CAM,WIDTH)
	ck(a.deck==Rect2(X-CAM-24,BOTTOM,48,12) and d.deck.position.y==TOP,"camera applied exactly once and boot baseline follows physics at both stops")
	ck(b.left==a.left and b.right==a.right and b.beam==a.beam and d.drum_base==a.drum_base,"fixed shaft and drum stay in place")
	ck(a.angle<b.angle and b.angle<d.angle and b.angle==c.angle,"winch rotation winds and rewinds without drift at equal positions")
	ck([a.direction,b.direction,c.direction,d.direction]==[0,-1,1,0],"three visible drive plate states")
	ck(a.left.x<a.right.x and a.left.x>a.deck.position.x and a.right.x<a.deck.end.x and a.left.y<TOP,"chains connect between fixed beam and cabin edges")
	ck(Bounds.RECTS.mine[0].encloses(Ink.BEAM) and Bounds.RECTS.mine[0].encloses(Ink.PLANK) and Bounds.RECTS.mine[0].encloses(Ink.LINK),"native beam, wood and links are inside lift art cell 0")
	ck(Bounds.RECTS.mine[1].encloses(Ink.DRUM) and Bounds.RECTS.mine[1].encloses(Ink.DRUM_BASE),"drum artwork remains inside winch cell 1")
	for v:Vector2 in Ink.CRANK: ck(Bounds.RECTS.mine[1].has_point(v),"original crank inside its atlas cell")
	ck(Ink.frame({},0,WIDTH).is_empty() and Ink.frame(state(TOP,&"idle"),0,WIDTH).is_empty(),"absent and off-screen lifts draw nothing")
	ck(Ink.replacement("prop_route_lift",state(TOP,&"idle")) and not Ink.replacement("prop_route_ore",state(TOP,&"idle")) and not Ink.replacement("prop_route_lift",{}),"replaces only the matching fake lift in an active gallery")

func tap(a,box:Rect2) -> void:
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=0;ev.pressed=down;ev.position=a.get_global_transform_with_canvas()*box.get_center()
		a._input(ev)

func paint(a,history:Array[String],expected:Array[String],label:String) -> void:
	history.clear()
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(history==expected,label+": expected %s, got %s"%[expected,history])

func _exercise() -> void:
	geometry()
	var a = Arena.instantiate()
	var model:=FakeRun.new(true)
	a.model=model
	var draw_trace:Array[String]=[]
	a.mine_lift_ink=LiftSpy.new(draw_trace)
	a.ambient_lighting=LightSpy.new(draw_trace)
	root.add_child(a)
	a.set_process(false);a.set_physics_process(false);a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[0]);tap(a,a.SHOP_START)
	ck(model.state=="combat","normal touch menu enters the game")
	a.cam=CAM;a.camera_lift=17.0
	model.fake_lift=state(BOTTOM,&"idle")
	await paint(a,draw_trace,["dark"],"other biome")
	model.stage=1;model.enter_stage();model.foes.clear();model.fake_lift={}
	await paint(a,draw_trace,["dark"],"ordinary mine")
	ck(a.mine_lift_ink._atlas==null,"game launch and ordinary mine do not load mine atlas for this feature")
	model.fake_lift=state(BOTTOM,&"idle");a.cam=0.0
	await paint(a,draw_trace,["dark"],"off-screen before first sighting")
	ck(a.mine_lift_ink._atlas==null,"elevator exists but off-screen: no atlas loaded")
	a.cam=CAM
	for pair in [[BOTTOM,&"idle"],[BOTTOM-27,&"up"],[TOP,&"idle"],[TOP+16,&"down"]]:
		model.fake_lift=state(pair[0],pair[1])
		await paint(a,draw_trace,["lift:"+String(pair[1]),"dark"],"optional lift drawn before lighting and actors")
	ck(a.mine_lift_ink._atlas!=null,"first actual drawing resolves the mine atlas")
	a.cam=0.0
	await paint(a,draw_trace,["dark"],"off-screen")
	ck(a.mine_lift_ink.aligned,"world transform preserved by production drawing code")
	a.queue_free();await process_frame
	print("Mine lift renderer: %d checks, %d failed."%[checks,problems])
	quit(0 if problems==0 else 1)

class FakeRun extends Run:
	var fake_lift:Dictionary={}
	func optional_mine_lift() -> Dictionary: return fake_lift

class LiftSpy extends Ink:
	var history:Array[String]
	var aligned:=true
	func _init(into:Array[String]) -> void: history=into
	func surface(c:CanvasItem,s:Dictionary,cam:float,w:float) -> void:
		if not frame(s,cam,w).is_empty():
			history.append("lift:"+String(s.phase))
			aligned=aligned and is_equal_approx(c._world_draw_y,17.0) and is_equal_approx(cam,CAM)
		super.surface(c,s,cam,w)

class LightSpy extends Lighting:
	var history:Array[String]
	func _init(into:Array[String]) -> void: history=into
	func paint(view: CanvasItem,config: Array,stage: int,camera: float,hero_point: Vector2,clock: float,lift: float=0.0) -> void:
		history.append("dark")
		super.paint(view,config,stage,camera,hero_point,clock,lift)
