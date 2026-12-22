extends SceneTree

const R:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Routes:=preload("res://game/optional_routes.gd")
const Draft:=preload("res://tests/fixtures/passive_draft_fixture.gd")
const Motion:=preload("res://game/expansion_motion.gd")
const DT:=1.0/60.0
var checks:=0
var errors:=0

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<16: push_error(what)

func _initialize() -> void: call_deferred("verify")

func cache_for(r) -> Dictionary:
	for obj:Dictionary in r.loot.objects:
		if obj.has("cache"): return obj
	return {}

func at(r,x:float,y:float) -> void:
	r.p=Vector2(x,y);r.v=Vector2.ZERO;r.grounded=true;r.climbing=false

func walk(r,x:float) -> bool:
	for i in range(430):
		if absf(r.p.x-x)<.035:
			for j in range(90):
				if r.grounded: return true
				r.move(DT,0.0,0.0)
			return false
		var axis:=clampf((x-float(r.p.x))/(R.PLAYER_SPEEDS[r.hero]*DT),-1,1)
		r.move(DT,axis,0)
	return false

func climb(r,ladder:Rect2) -> bool:
	if not walk(r,ladder.get_center().x) or absf(r.p.y-ladder.end.y)>.05: return false
	r.jump_or_climb()
	for t in range(150):
		r.move(DT,0.0,0.0)
		if r.grounded: return absf(r.p.y-ladder.position.y)<.06
	return false

func tap(v,rect:Rect2) -> void:
	for active in [true,false]:
		var ev:=InputEventScreenTouch.new();ev.index=0;ev.pressed=active
		ev.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(ev)

func press_f(v) -> void:
	var e:=InputEventKey.new();e.pressed=true;e.keycode=KEY_F
	v._input(e)

func scenes(seed_value:int,room:Dictionary) -> void:
	for hero in range(3):
		var r:=R.new();r.start(hero,seed_value);r.stage=1;r.enter_stage();r.foes.clear()
		var side:= -1.0 if room.mirrored else 1.0
		var start:float=room.origin+(18.0 if room.mirrored else 642.0)
		var finish:float=room.origin+(642.0 if room.mirrored else 18.0)
		var o:=cache_for(r)
		ck(not o.is_empty(),"one real cave cache for each mirrored seed")
		if o.is_empty(): continue
		var money:int=r.shop.gold
		var lever:Vector2=o.cache.lever
		var bottom:Rect2
		var upper:Rect2
		for rail:Rect2 in r.ladders():
			if absf(rail.get_center().x-lever.x)>85.0: continue
			if is_equal_approx(rail.position.y,lever.y) and is_equal_approx(rail.end.y,R.FLOOR): bottom=rail
			if is_equal_approx(rail.end.y,lever.y) and is_equal_approx(rail.position.y,o.foot.y): upper=rail
		ck(bottom.has_area() and upper.has_area(),"attached positions have access from both tiers, independent of items")
		at(r,start,R.FLOOR)
		ck(walk(r,finish) and walk(r,start) and Loot.locked(o),"both directions on floor remain unobstructed with grate closed")
		ck(climb(r,bottom) and climb(r,upper),"existing ladders reach the upper tier before touching the lever")
		ck(walk(r,o.foot.x+side*22.0) and Loot.locked(o),"upper bypass still passes a closed grate")
		ck(r.loot.near_locked_chest(r) and r.loot.interaction(r)=="" and not r.loot.open_nearby(r) and r.shop.gold==money,"cannot open locked cache from appropriate adjacent position")
		ck(walk(r,upper.get_center().x) and r.drop_one_level(),"upper tier clean drop to lever tier without clipping a gate")
		for k in range(65): r.move(DT,0,0)
		ck(walk(r,lever.x) and r.loot.interaction(r)=="lever","lower tier lever becomes actionable")
		r.grounded=false
		ck(not r.loot.interact(r),"passing lever in the air cannot toggle it")
		r.grounded=true
		ck(r.loot.interact(r) and not Loot.locked(o) and r.shop.gold==money,"one lever release; no reward until touching the chest")
		var opened:float=o.cache.opened_at
		ck(not r.loot.interact(r) and o.cache.opened_at==opened,"holding or retapping cannot toggle grate back")
		ck(climb(r,upper) and walk(r,o.foot.x) and r.loot.interact(r),"proper route and actual interaction collect chest after release")
		ck(not r.loot.interact(r) and r.shop.gold==money+o.gold,"only existing chest payout, once")
		r.enter_stage()
		ck(cache_for(r).state=="open" and not Loot.locked(cache_for(r)),"stage re-entry cannot reset the gate or reissue the receipt")
		ck(not r.gate_open(),"operating the cache cannot open the normal Seeker portal")
		r.start(hero,seed_value);r.stage=1;r.enter_stage()
		ck(cache_for(r).state=="ready" and Loot.locked(cache_for(r)),"new run resets only its own gate and chest")

func scene_touch(seed_value:int) -> void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v);v.set_process(false);v.set_physics_process(false);v.soundscape.set_muted(true)
	tap(v,v.home_art.action_rect(0));tap(v,v.HERO_PICK[0])
	v.model.prepare_run(0,seed_value) # fixed seed only; we still use the real start and transition UI
	tap(v,v.SHOP_START)
	var r=v.model
	r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
	tap(v,v.GATE)
	ck(Draft.on_arena(v),"normal portal still opens the draft and no-cache shop")
	tap(v,v.SHOP_START)
	ck(r.stage==1 and r.state=="combat","real touch entry into procedural mine")
	var o:=cache_for(r)
	if o.is_empty(): ck(false,"touch scene has canonical cache");return
	v.expansion_motion=Capture.new()
	var capture:Capture=v.expansion_motion
	var button:Rect2=v.hud_action_rect("loot")
	var p:Vector2=o.foot
	v.cam=p.x-480
	at(r,p.x,p.y);tap(v,button)
	ck(v.at(button.get_center())!="loot" and o.state=="ready","lock hint isn't a tappable chest action")
	v.queue_redraw();await process_frame;await process_frame
	ck(capture.clips.has(["gate",false]) and capture.clips.has(["lever",false]),"production scene draws idle latch and lever atlas")
	var lever:Vector2=o.cache.lever
	at(r,lever.x,lever.y)
	ck(v.at(button.get_center())=="loot","nearby lever shares the existing actionable mobile HUD slot")
	var gold:int=r.shop.gold
	tap(v,button);tap(v,button)
	ck(not Loot.locked(o) and r.shop.gold==gold,"touch lever opens gate without paying")
	capture.clips.clear();v.queue_redraw();await process_frame;await process_frame
	ck(capture.clips.has(["gate",true]) and capture.clips.has(["lever",true]),"closed-to-open animation begins on actual shared state")
	at(r,p.x,p.y)
	press_f(v);press_f(v)
	ck(o.state=="open" and r.shop.gold==gold+o.gold,"same keyboard interaction opens chest once after touch lever")
	v.queue_free();await process_frame

func verify() -> void:
	var w:=R.World.new()
	var orientations:Dictionary={}
	var an_active_seed:=-1
	for seed_value in range(128):
		w.generate(seed_value)
		var count:=0
		var active:=false
		for room:Dictionary in w.chunks(1):
			if room.id!=Routes.MINE.id: continue
			active=true
			if not orientations.has(room.mirrored): orientations[room.mirrored]=[seed_value,room.duplicate()]
		for item:Dictionary in w.loot_props(1):
			if item.has("cache"):
				count+=1
				ck(item.kind==Loot.CHEST and item.gold>=7 and item.gold<=11,"one original ordinary mine chest payout")
		ck(count==(1 if active else 0),"cache only where the actual procedural gallery exists")
		if active and an_active_seed<0: an_active_seed=seed_value
	ck(orientations.size()==2,"both mirrored orientations have cache fixtures")
	for data:Array in orientations.values(): scenes(data[0],data[1])
	if an_active_seed>=0: await scene_touch(an_active_seed)
	print("Optional mine cache: %d checks, %d failures."%[checks,errors]);quit(0 if errors==0 else 1)

class Capture extends Motion:
	var clips:Array=[]
	func play(c:CanvasItem,kind:String,p:Vector2,t:float,sample_reward:=true) -> void:
		if kind in ["gate","lever"]: clips.append([kind,t>=0.0])
		super.play(c,kind,p,t,sample_reward)
