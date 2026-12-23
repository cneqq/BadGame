extends SceneTree
# Exercise the real Arena, not a second hand-built HUD. A fake state source
# isolates view/input contract from random room selection and game combat.
const View := preload("res://game/arena.gd")
const Ink := preload("res://game/blood_altar_ink.gd")
const HUD := preload("res://game/hud_ink.gd")
const Run := preload("res://game/run_model.gd")
const Lighting := preload("res://game/ambient_lighting.gd")
const CAM := 800.0
const WIDTH := 960.0
const FOOT := Vector2(1180.0,441.0)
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
func state(phase:String,age:float,left:float,near:=true,ready:=true)->Dictionary:
	return {"foot":FOOT,"phase":phase,"age":age,"left":left,"near":near,"can_use":ready,"duration":25.0,"bonus":.15,"cost":69}
func geometry()->void:
	var s:=state("idle",-1,0)
	var idle:=Ink.frame(s,CAM,WIDTH)
	var feet:=FOOT-Vector2(CAM,0)
	var still:Rect2=idle.idle_dst
	var lit:Rect2=idle.lit_dst
	ck(idle.foot==feet and still.get_center().x==feet.x,"surface references actual world foot")
	ck(is_equal_approx(still.end.y,feet.y) and is_equal_approx(lit.end.y,feet.y) and is_equal_approx(still.size.x,lit.size.x),"both atlas frames maintain planted feet and equal scale")
	ck(lit.position.y<still.position.y and idle.lit_src.end.y==idle.idle_src.end.y and idle.lit_src.position.x-idle.idle_src.position.x==384.0,"just the flames grow above the column")
	ck(idle.fire==0.0 and not idle.reveal,"no flash before activation")
	var prev:float=-1
	for age in [.0,.025,.05,.11,.15,.22,.35,.47]:
		var f:=Ink.frame(state("active",age,25-age),CAM,WIDTH)
		ck(f.reveal and f.fire>=prev and f.foot==feet,"stable origin and finite reveal")
		prev=f.fire
	var active:=Ink.frame(state("active",2.0,23),CAM,WIDTH)
	ck(active.fire==1.0 and not active.reveal,"steady lit pose after activation")
	var spent:=Ink.frame(state("spent",27.0,0),CAM,WIDTH)
	ck(spent.fire==0.0 and not spent.reveal and spent.idle_tint!=idle.idle_tint,"expired altar stays grounded and dim")
	ck(Ink.frame(s,0,WIDTH).is_empty() and Ink.frame(s,2100,WIDTH).is_empty(),"both offscreen sides culled")
	ck(Ink.frame({},0,WIDTH).is_empty(),"absent altar paints nothing")
	var ready:=HUD.altar_prompt(s,"blood_altar")
	ck(ready.actionable and ready.title.contains("−69 HP") and ready.effect.contains("+15%") and ready.effect.contains("25 с"),"preview has exact price, benefit and duration")
	var blocked:=HUD.altar_prompt(state("idle",-1,0,true,false),"")
	ck(not blocked.actionable and blocked.hint.contains("69 HP") and blocked.effect==ready.effect,"blocking hint keeps exact offer and has no button")
	ck(HUD.altar_prompt(state("active",.2,24.8),"blood_altar").is_empty(),"active altar has no repeat prompt")
	ck(HUD.altar_prompt(state("idle",-1,0,false,true),"blood_altar").is_empty(),"cannot use altar remotely")
	ck(HUD.altar_prompt(s,"chest").is_empty(),"keeps chest priority")
	ck(HUD.altar_timer(state("active",.1,24.9)).text=="25 с" and HUD.altar_timer(state("active",24.97,.03)).text=="1 с","timer rounds up")
	ck(HUD.altar_timer(state("spent",25,0)).is_empty() and HUD.altar_timer(state("active",25,0)).is_empty(),"no stale zero timer")
func paint(a,trace:Array[String],expected:Array[String],label:String)->void:
	trace.clear()
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(trace==expected,label+": expected %s, got %s"%[expected,trace])
func _exercise()->void:
	geometry()
	var a:=ViewSpy.new()
	var model:=FakeRun.new(true)
	a.model=model
	var trace:Array[String]=[]
	var ink:=InkSpy.new(trace)
	a.trace=trace
	a.blood_altar_ink=ink
	a.ambient_lighting=LightSpy.new(trace)
	root.add_child(a)
	a.set_process(false); a.set_physics_process(false)
	a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[0]);tap(a,a.SHOP_START)
	ck(model.state=="combat","real menu to combat")
	a.cam=CAM; a.camera_lift=16.0
	var box:Rect2=a.hud_action_rect("loot")
	ck(a.font.get_string_size("Урон атак и навыков +15% · 25 с",HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<box.size.x-12.0,"preview fits actual font without clipping")
	model.fixture=state("idle",-1,0,false,true)
	await paint(a,trace,["dark"],"other stage does not leak")
	model.stage=3; model.enter_stage(); model.foes.clear()
	model.fixture={}; model.intent=""
	await paint(a,trace,["dark"],"unselected variant")
	model.fixture=state("idle",-1,0,false,true); a.cam=0
	await paint(a,trace,["dark"],"offscreen culled")
	ck(ink._atlas==null,"no atlas requested for absent/offscreen routes")
	a.cam=CAM
	await paint(a,trace,["stone:idle","dark"],"visible but remotely inactive")
	ck(ink._atlas!=null,"lazy load on visible draw")
	model.fixture=state("idle",-1,0,true,false)
	await paint(a,trace,["stone:idle","dark","offer","terms","blocked"],"low health keeps terms visible")
	ck(a.at(box.get_center())=="","blocked plate does not receive input")
	tap(a,box)
	ck(model.uses==0,"tapping disabled plate cannot pay HP")
	model.intent="blood_altar"
	ck(a.at(box.get_center())=="","a stale action label cannot enable a disabled altar")
	await paint(a,trace,["stone:idle","dark","offer","terms","blocked"],"stale action remains visually disabled")
	model.fixture=state("idle",-1,0)
	model.intent="chest"
	await paint(a,trace,["stone:idle","dark","chest"],"previous actions still take priority")
	ck(a.at(box.get_center())=="loot","existing chest interaction remains reachable")
	model.intent="blood_altar"
	await paint(a,trace,["stone:idle","dark","offer","terms"],"ready altar shows firm offer")
	ck(a.at(box.get_center())=="loot","valid action uses the existing contextual rectangle")
	tap(a,box);tap(a,box)
	ck(model.uses==1,"one tap activates through real touch, an immediate repeat does not")
	await paint(a,trace,["stone:active","dark","embers","timer:25 с"],"activation signal and independent countdown")
	for i in range(4):
		var r:=HUD.status_marker(a,i)
		ck(not r.intersects(a.slot_rect(0)) and not r.intersects(a.slot_rect(1)) and not r.intersects(a.equipment_rect(0)) and not r.intersects(a.equipment_rect(1)),"status row stays under consumables and equipment")
	model.fixture=state("active",.49,24.51)
	await paint(a,trace,["stone:active","dark","timer:25 с"],"only lasting fire after small flash")
	model.fixture=state("active",23.85,1.15)
	await paint(a,trace,["stone:active","dark","timer:2 с"],"countdown responds to model seconds")
	model.fixture=state("spent",25,0,true,false)
	await paint(a,trace,["stone:spent","dark"],"expired altar does not cover HUD or mark input")
	ck(a.at(box.get_center())=="" and ink.aligned,"no spent input and observes unchanged world transform")
	a.queue_free()
	await process_frame
	print("Blood altar presentation: %d checks, %d failed."%[checks,failures])
	quit(0 if failures==0 else 1)
class FakeRun extends Run:
	var intent:=""
	var fixture:Dictionary={}
	var uses:=0
	func optional_blood_altar()->Dictionary: return fixture
	func world_action()->String: return intent
	func interact_world()->bool:
		if intent!="blood_altar" or not fixture.get("can_use",false): return false
		uses+=1
		fixture.phase="active"; fixture.age=.06; fixture.left=24.94; fixture.can_use=false
		intent=""
		return true
class ViewSpy extends View:
	var trace:Array[String]
	func middle(rect:Rect2,label:String,size:int,color:Color=LIGHT)->void:
		if label.begins_with("Алтарь крови"): trace.append("offer")
		if label.begins_with("Урон атак и навыков"): trace.append("terms")
		if label.begins_with("Нужно больше"): trace.append("blocked")
		if label.begins_with("Открыть сундук"): trace.append("chest")
		super.middle(rect,label,size,color)
	func ui_heading(r:Rect2,label:String,size:int,color:Color=LIGHT)->void:
		if label.ends_with(" с") and r.size.x==34.0: trace.append("timer:"+label)
		super.ui_heading(r,label,size,color)
class InkSpy extends Ink:
	var trace:Array[String]
	var aligned:=true
	func _init(into:Array[String])->void:trace=into
	func surface(c:CanvasItem,s:Dictionary,cam:float,width:float)->void:
		var f:=frame(s,cam,width)
		if not f.is_empty():
			trace.append("stone:"+s.phase)
			aligned=aligned and is_equal_approx(c._world_draw_y,16.0) and is_equal_approx(cam,CAM)
		super.surface(c,s,cam,width)
	func spark(c:CanvasItem,s:Dictionary,cam:float,width:float)->void:
		var f:=frame(s,cam,width)
		if not f.is_empty() and f.reveal: trace.append("embers")
		super.spark(c,s,cam,width)
class LightSpy extends Lighting:
	var trace:Array[String]
	func _init(into:Array[String])->void:trace=into
	func paint(view: CanvasItem,config: Array,stage:int,camera:float,hero_point:Vector2,clock:float,lift:float=0.0)->void:
		trace.append("dark");super.paint(view,config,stage,camera,hero_point,clock,lift)
