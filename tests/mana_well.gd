extends SceneTree

const R:=preload("res://game/run_model.gd")
const W:=preload("res://game/mana_well.gd")
const M:=preload("res://game/expansion_motion.gd")
const DT:=1.0/60.0
var checks:=0
var errors:=0

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<15: push_error(what)

func _initialize() -> void: call_deferred("verify")

func seat(r,x:float,y:float) -> void:
	r.p=Vector2(x,y);r.grounded=true;r.climbing=false;r.v=Vector2.ZERO

func walk(r,x:float) -> bool:
	for t in range(430):
		if absf(r.p.x-x)<.035:
			for k in range(90):
				if r.grounded: return true
				r.move(DT,0.0,0.0)
			return false
		var axis:=clampf((x-float(r.p.x))/(R.PLAYER_SPEEDS[r.hero]*DT),-1,1)
		r.move(DT,axis,0)
	return false

func climb(r,rung:Rect2) -> bool:
	if not walk(r,rung.get_center().x) or absf(r.p.y-rung.end.y)>.05: return false
	r.jump_or_climb()
	for t in range(150):
		r.move(DT,0.0,0.0)
		if r.grounded: return absf(r.p.y-rung.position.y)<.06
	return false

func route_checks(seed_value:int,room:Dictionary) -> void:
	for hero in range(3):
		var r:=R.new();r.start(hero,seed_value);r.foes.clear()
		var well:=r.mana_well
		var p:=well.foot
		var original_gold:int=r.shop.gold
		var original_hp:float=r.hp
		var stock:Array=r.shop.consumables.duplicate()
		var module_start:float=room.origin+(642.0 if room.mirrored else 18.0)
		var module_end:float=room.origin+(18.0 if room.mirrored else 642.0)
		seat(r,module_start,R.FLOOR)
		ck(well.present and walk(r,module_end) and walk(r,module_start),"lower bypass stays traversable unused for all heroes")
		r.mana=r.max_mana-16.25
		ck(walk(r,p.x) and not r.interact_world() and r.mana==r.max_mana-16.25,"not usable from the ground directly below")
		var rung:Rect2
		for q:Rect2 in r.ladders():
			if absf(q.get_center().x-p.x)<125.0 and is_equal_approx(q.position.y,p.y): rung=q;break
		ck(rung.has_area() and climb(r,rung) and walk(r,p.x),"well reachable by existing jump/climb movement without purchases")
		ck(well.status(r)==W.READY and r.world_action()==W.READY,"available well takes same contextual F/touch slot")
		r.grounded=false
		ck(not r.interact_world() and well.used_at<0.0,"airborne hero cannot spend the well")
		r.grounded=true
		r.mana=r.max_mana
		ck(well.status(r)==W.FULL and r.world_action().is_empty() and not r.interact_world() and well.used_at<0.0,"full mana is a hint, not an accepted command")
		r.mana=r.max_mana-.125
		ck(r.interact_world() and r.mana==r.max_mana and well.used_at==r.elapsed,"a missing fraction is restored exactly with no overflow")
		ck(r.effects.size()==1 and r.effects[0].kind=="mana_well" and is_equal_approx(r.effects[0].amount,.125),"single true restorative effect; no display/rounding gameplay bug")
		r.mana-=25.25
		ck(well.status(r)==W.SPENT and not r.interact_world() and r.mana==r.max_mana-25.25,"repeat action cannot restore more mana")
		ck(r.shop.gold==original_gold and r.shop.consumables==stock and r.hp==original_hp and r.xp==0,"event cannot alter gold, HP, XP or consumable slots")
		var used:=well.used_at
		r.stage=1;r.enter_stage()
		ck(not well.present and not well.use(r),"well absent from later regions")
		r.stage=0;r.enter_stage();seat(r,p.x,p.y)
		ck(well.used_at==used and well.status(r)==W.SPENT and not r.interact_world(),"stage re-entry cannot repopulate one-use state")
		r.start(hero,seed_value)
		ck(well.present and well.used_at<0.0,"new run restores availability")

func tap(v,rect:Rect2) -> void:
	for active in [true,false]:
		var ev:=InputEventScreenTouch.new();ev.index=0;ev.pressed=active
		ev.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(ev)

func key(v) -> void:
	var e:=InputEventKey.new();e.pressed=true;e.keycode=KEY_F
	v._input(e)

func real_scene(seed_value:int) -> void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v);v.set_process(false);v.set_physics_process(false);v.soundscape.set_muted(true)
	tap(v,v.home_art.action_rect(0));tap(v,v.HERO_PICK[0])
	v.model.prepare_run(0,seed_value) # only choose seed; touch still starts the actual game
	tap(v,v.SHOP_START)
	var r=v.model
	ck(r.stage==0 and r.state=="combat" and r.mana_well.present,"real menu, shop and touch start show the procedural well")
	var p:Vector2=r.mana_well.foot
	v.cam=p.x-480
	seat(r,p.x,p.y)
	var fx:=Capture.new()
	v.expansion_motion=fx
	var button:Rect2=v.hud_action_rect("loot")
	v.queue_redraw();await process_frame;await process_frame
	ck(fx.ages.has(-1.0),"actual Arena paints the supplied ready well atlas")
	tap(v,button)
	ck(v.at(button.get_center())!="loot" and r.mana_well.used_at<0,"full-mana hint isn't a tappable action")
	r.mana=r.max_mana-114.5
	ck(v.at(button.get_center())=="loot","actual mobile action appears when mana is missing")
	tap(v,button);tap(v,button)
	ck(r.mana==r.max_mana and r.effects.size()==1,"tap refills once")
	v.queue_redraw();await process_frame;await process_frame
	ck(fx.ages.has(0.0),"actual Arena draws the used state after a real tap")
	r.mana=r.max_mana-19.0
	key(v)
	ck(r.mana==r.max_mana-19.0,"F cannot bypass a used well")
	r.start(0,seed_value);r.mana=r.max_mana-5.0;seat(r,p.x,p.y)
	key(v)
	ck(r.mana==r.max_mana and r.effects.size()==1,"keyboard F can drink a fresh well exactly once too")
	v.queue_free();await process_frame

func verify() -> void:
	var world:=R.World.new()
	var w:=W.new()
	var variants:Dictionary={}
	var active:=0
	for seed_value in range(128):
		world.generate(seed_value);w.enter(world,0)
		var found:=false
		for room:Dictionary in world.chunks(0):
			if room.id!=world.OptionalRoutes.PLAINS.id: continue
			found=true
			if not variants.has(room.mirrored): variants[room.mirrored]=[seed_value,room.duplicate()]
			var p:=w.foot
			var supported:=false
			for deck:Rect2 in world.scaffolds(0):
				if deck.has_point(p+Vector2.DOWN): supported=true;break
			ck(w.present and supported and p.y<R.FLOOR and p.x>room.origin and p.x<room.origin+world.MODULE_WIDTH,"well is seated on same platform of its mirrored route")
			active+=1
		ck(w.present==found,"non-variant seeds have no extra well")
		for stage in range(1,4): w.enter(world,stage);ck(not w.present,"event cannot leak into subsequent biomes")
	ck(variants.size()==2 and active>24 and active<65,"both room orientations appear, event remains conditional")
	for data:Array in variants.values(): route_checks(data[0],data[1])
	if not variants.is_empty(): await real_scene(variants.values()[0][0])
	print("Optional mana well: %d checks, %d failures; %d of 128 seeds have the oak module."%[checks,errors,active]);quit(0 if errors==0 else 1)

class Capture extends M:
	var ages:Array[float]=[]
	func well(c:CanvasItem,p:Vector2,age:float,time:float) -> void:
		ages.append(age)
		super.well(c,p,age,time)
