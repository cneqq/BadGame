extends SceneTree
# Drive the actual Arena touch/draw code. Fixtures isolate rendering from
# combat and match the production loot snapshot; key placement has its own suite.
const Arena := preload("res://game/arena.gd")
const Run := preload("res://game/run_model.gd")
const Loot := preload("res://game/loot_props.gd")
const Ink := preload("res://game/night_key_ink.gd")
const HUD := preload("res://game/hud_ink.gd")
const Motion := preload("res://game/expansion_motion.gd")
const Bounds := preload("res://game/expansion_bounds.gd")
const Lighting := preload("res://game/ambient_lighting.gd")
const CAM := 800.0
const WIDTH := 960.0
const FOOT := Vector2(1510,364)
const CHEST := Vector2(1620,286)
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("_exercise")

func ck(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func phase(name:String,near_key:=false,near_chest:=false) -> Dictionary:
	return {"phase":name,"foot":FOOT,"chest_foot":CHEST,"near_key":near_key,"near_chest":near_chest,
		"picked_at":-1.0 if name=="waiting" else 10.0,"used_at":10.2 if name=="spent" else -1.0}

func geometry() -> void:
	var waiting:=phase("waiting")
	var carrying:=phase("carrying")
	var visible:=Ink.frame(waiting,CAM,WIDTH,9.0)
	ck(visible.key==FOOT-Vector2(CAM,0) and visible.lock==CHEST-Vector2(CAM,49),"real grounded key and crest clear of chest")
	var cell:Rect2=Bounds.RECTS.loot[Ink.KEY_CELL]
	ck(Ink.KEY_CELL==11 and cell.size==Vector2(151,268),"cropped original key art, not full padded atlas cell")
	ck(is_equal_approx(Ink.KEY_WIDTH*cell.size.y/cell.size.x,35.497),"correct small, proportional world key")
	ck(Ink.frame({},0,WIDTH,9.0).is_empty() and Ink.frame(waiting,0,WIDTH,9.0).is_empty(),"absent or out of view")
	ck(Ink.frame(waiting,600,WIDTH,9.0).has("key") and not Ink.frame(waiting,600,WIDTH,9.0).has("lock"),"independent key and chest culling")
	var initial:=Ink.frame(carrying,CAM,WIDTH,10.0)
	var ascending:=Ink.frame(carrying,CAM,WIDTH,10.3)
	ck(initial.burst.foot==visible.key and not initial.has("key") and not initial.has("lock"),"the pickup replaces rather than duplicates the collectible")
	ck(ascending.burst.foot.y<initial.burst.foot.y and ascending.burst.alpha<initial.burst.alpha,"bounded silver lift and fade")
	ck(Ink.frame(carrying,CAM,WIDTH,11).is_empty() and Ink.carrying(carrying),"after pickup only the inventory badge persists")
	ck(Ink.frame(phase("spent"),CAM,WIDTH,10.2).is_empty() and not Ink.carrying(phase("spent")),"key vanishes completely once used")
	ck(Ink.prompt(phase("waiting",true),"key_pickup")=="Взять ключ","actual key action")
	ck(Ink.prompt(phase("waiting",false,true),"")=="Нужен ключ","locked, disabled prompt")
	ck(Ink.prompt(phase("carrying",false,true),"chest")=="Открыть ключом","matching chest action")
	ck(Ink.prompt(phase("waiting",true),"").is_empty() and Ink.prompt(phase("carrying",false,false),"chest").is_empty(),"no stale or remote action")
	ck(Ink.prompt(phase("waiting",false,true),"lever").is_empty() and Ink.prompt(phase("spent",false,true),"chest").is_empty(),"unrelated actions and old mine lever retain priority")

func tap(a,r:Rect2) -> void:
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0; e.pressed=down; e.position=a.get_global_transform_with_canvas()*r.get_center()
		a._input(e)

func paint(a,history:Array[String],expected:Array[String],label:String) -> void:
	history.clear()
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(history==expected,label+": expected %s, got %s"%[expected,history])

func _exercise() -> void:
	geometry()
	var a:=ViewSpy.new()
	var m:=RunStub.new(true)
	var l:=LootStub.new()
	m.loot=l
	a.model=m
	var history:Array[String]=[]
	a.history=history
	a.expansion_motion=MotionSpy.new(history)
	a.ambient_lighting=LightingSpy.new(history)
	root.add_child(a)
	a.set_process(false); a.set_physics_process(false); a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[0])
	ck(m.state=="combat","real menu to combat")
	a.cam=CAM; a.camera_lift=17.0
	l.fixture=phase("waiting")
	await paint(a,history,["dark"],"another biome may not draw optional key")
	m.stage=3; m.enter_stage(); m.foes.clear(); l.objects.clear()
	l.objects.append({"kind":"chest","tier":2,"state":"closed","foot":CHEST,"motion_at":-1.0})
	l.fixture={}
	await paint(a,history,["closed","dark"],"old epic chest in other variants remains unchanged")
	l.fixture=phase("waiting")
	a.cam=0.0
	await paint(a,history,["dark"],"entire optional route offscreen")
	a.cam=CAM
	await paint(a,history,["closed","dark","key"],"key in world after darkness and before HUD")
	var r:Rect2=a.hud_action_rect("loot")
	for label in ["Взять ключ","Нужен ключ","Открыть ключом"]:
		ck(a.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<r.size.x-12.0,"contextual plate fits actual font: "+label)
	l.fixture=phase("waiting",false,true)
	await paint(a,history,["closed","dark","key","need"],"visible locked status, no mine lever tip")
	ck(a.at(r.get_center())=="" and m.uses==0,"locked prompt is not a button")
	tap(a,r)
	ck(m.uses==0,"tap on disabled prompt cannot open chest")
	l.fixture=phase("waiting",true,false); m.intent="key_pickup"
	await paint(a,history,["closed","dark","key","take"],"active pickup prompt")
	ck(a.at(r.get_center())=="loot","same gameplay interaction rectangle")
	tap(a,r);tap(a,r)
	ck(m.uses==1,"one tap awards key, immediate repeat does not")
	await paint(a,history,["closed","dark","burst","badge"],"one silver lift and carried badge, no chest rewards")
	m.elapsed=11.0
	await paint(a,history,["closed","dark","badge"],"after animation only carried HUD key remains")
	m.intent="chest";l.fixture=phase("carrying",false,true)
	await paint(a,history,["closed","dark","badge","open"],"open specifically with key")
	tap(a,r);tap(a,r)
	m.elapsed=11.45
	ck(m.uses==2 and a.at(r.get_center())=="","spent key and chest do not reopen")
	await paint(a,history,["opened","dark"],"original lid animation, no badge or locked prompt after use")
	ck(a.expansion_motion.consistent,"same atlas index and correct camera/coordinate spaces")
	a.queue_free(); await process_frame
	print("Night cache presentation: %d checks, %d failed."%[checks,failures])
	quit(0 if failures==0 else 1)

class LootStub extends Loot:
	var fixture:Dictionary={}
	func key_cache_snapshot(_r) -> Dictionary: return fixture
	func near_locked_chest(_r) -> bool: return fixture.get("phase","")=="waiting" and fixture.get("near_chest",false)

class RunStub extends Run:
	var intent:=""
	var uses:=0
	func world_action() -> String: return intent
	func interact_world() -> bool:
		if intent=="key_pickup":
			elapsed=10.05
			loot.fixture.phase="carrying";loot.fixture.picked_at=10.0;loot.fixture.near_key=false
		elif intent=="chest":
			loot.fixture.phase="spent";loot.fixture.used_at=elapsed;loot.fixture.near_chest=false
			loot.objects[0].motion_at=elapsed
		else: return false
		intent="";uses+=1
		return true

class ViewSpy extends Arena:
	var history:Array[String]
	func middle(rect:Rect2,label:String,size:int,color:Color=LIGHT) -> void:
		var marker:String={"Взять ключ":"take","Нужен ключ":"need","Открыть ключом":"open","Рычаг на ярусе ниже":"lever"}.get(label,"")
		if not marker.is_empty(): history.append(marker)
		super.middle(rect,label,size,color)

class MotionSpy extends Motion:
	var history:Array[String]
	var consistent:=true
	func _init(into:Array[String]) -> void: history=into
	func sprite(c:CanvasItem,sheet:String,index:int,feet:Vector2,width:float,alpha:=1.0,crop:=1.0,tint:=Color.WHITE) -> void:
		if sheet=="loot" and index==Ink.KEY_CELL:
			var kind:="badge" if width<10 else ("key" if feet.y==FOOT.y else "burst")
			if kind=="badge":
				consistent=consistent and feet.x<325.0 and feet.y<170.0
			else:
				consistent=consistent and is_equal_approx(feet.x,FOOT.x-CAM) and is_equal_approx(c._world_draw_y,17.0)
			history.append(kind)
		super.sprite(c,sheet,index,feet,width,alpha,crop,tint)
	func play(c:CanvasItem,kind:String,p:Vector2,t:float,sample_reward:=true) -> void:
		if kind=="epic": history.append("closed" if t<0.0 else "opened")
		super.play(c,kind,p,t,sample_reward)
	func reward(c:CanvasItem,p:Vector2,age:float) -> void:
		history.append("coins")
		super.reward(c,p,age)

class LightingSpy extends Lighting:
	var history:Array[String]
	func _init(into:Array[String]) -> void: history=into
	func paint(view: CanvasItem,config: Array,stage:int,camera:float,hero_point:Vector2,clock:float,lift:float=0.0) -> void:
		history.append("dark")
		super.paint(view,config,stage,camera,hero_point,clock,lift)
