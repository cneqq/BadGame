extends SceneTree
# End-to-end controls and safety on procedurally generated shafts.
const R:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Draft:=preload("res://tests/fixtures/passive_draft_fixture.gd")
const STEP:=1.0/60.0
var checks:=0
var failures:=0
var context:=""

func _initialize()->void: call_deferred("_probe")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(context+": "+what)

func tap(a,box:Rect2)->void:
	for active in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=0;ev.pressed=active
		ev.position=a.get_global_transform_with_canvas()*box.get_center()
		a._input(ev)

func key(a,code:int)->void:
	var e:=InputEventKey.new()
	e.pressed=true;e.keycode=code
	a._input(e)

func seat(r,p:Vector2)->void:
	r.p=p;r.v=Vector2.ZERO;r.grounded=true;r.climbing=false;r.dropping_through=false

func step(a,frames:int)->void:
	for i in range(frames): a._physics_process(STEP)

func until_idle(a)->bool:
	for i in range(220):
		if a.model.optional_mine_lift().phase=="idle": return true
		step(a,1)
	return false

func room_cache(r)->Dictionary:
	for prop:Dictionary in r.loot.objects:
		if prop.has("cache"): return prop
	return {}

func _probe()->void:
	var a=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(a)
	a.set_process(false);a.set_physics_process(false);a.soundscape.set_muted(true)
	var r=a.model
	a.hero_unlocks.archer_unlocked=true
	a.hero_unlocks.butcher_unlocked=true
	var seeds:Dictionary={}
	for n in range(96):
		r.start(0,n);r.stage=1;r.enter_stage()
		if r.optional_mine_lift().is_empty(): continue
		var stage_rooms:Array=r.world.chunks(1)
		for c:Dictionary in stage_rooms:
			if c.id=="lift_gallery" and not seeds.has(c.mirrored): seeds[c.mirrored]=n
		if seeds.size()>=2: break
	ck(seeds.size()==2,"mirrored lifts appear in actual seeded galleries")
	for mirror in seeds:
		for hero in range(3):
			context="seed %d / hero %d"%[seeds[mirror],hero]
			a.menu()
			a.clear_overlay()
			tap(a,a.home_art.action_rect(0));tap(a,a.HERO_PICK[hero])
			ck(r.state=="combat" and r.stage==0 and r.hero==hero and a.overlay=="","real menu starts the chosen hero without a shop")
			r.prepare_run(hero,seeds[mirror]);r.begin_prepared_stage()
			r.foes.clear()
			seat(r,Vector2(r.gate_x(),r.floor_y_at(r.gate_x())))
			tap(a,a.hud_action_rect("gate"))
			ck(Draft.on_arena(a),"real gate and passive before entering mine")
			tap(a,a.SHOP_START)
			ck(r.stage==1 and r.state=="combat" and r.foes.back().style=="seeker_boss","normal route still enters the mine with its boss")
			r.foes.clear()
			var chest:=room_cache(r)
			ck(not chest.is_empty() and Loot.locked(chest),"the original cache starts locked")
			var gold:int=r.shop.gold
			var before:Dictionary=r.optional_mine_lift()
			var deck:Rect2=before.deck
			var bottom:float=before.bottom_y
			var top:float=before.top_y
			var x:=deck.get_center().x
			seat(r,Vector2(x,bottom))
			a.cam=clampf(x-480,0,r.width()-960)
			step(a,1)
			ck(a.at(a.hud_action_rect("loot").get_center())=="loot","actual mobile action available at the bottom stop")
			tap(a,a.hud_action_rect("loot"))
			var going:Dictionary=r.optional_mine_lift()
			ck(going.phase=="up" and going.occupied,"touch boards, not a call-only action")
			ck(absf(r.p.y-bottom)<.3,"boarding doesn't teleport ahead")
			step(a,9)
			var midway:Dictionary=r.optional_mine_lift()
			var pos:Rect2=midway.deck
			ck(midway.phase=="up" and pos.position.y>top and pos.position.y<bottom,"real simulation has an intermediate up position")
			ck(absf(r.p.y-pos.position.y)<.2,"hero feet are on the moving deck")
			a.open_overlay("pause")
			step(a,15)
			var frozen:Rect2=r.optional_mine_lift().deck
			ck(frozen==pos,"menu pause does not move the cabin underneath the hero")
			a.clear_overlay()
			key(a,KEY_F);step(a,1)
			ck(r.optional_mine_lift().phase=="up","repeated F cannot reverse a live ride")
			ck(until_idle(a),"then resume to fully dock")
			ck(absf(r.p.y-top)<.2,"hero can disembark from the top stop")
			var stair_side:float=-1.0 if mirror else 1.0
			for i in range(13): r.advance(STEP,stair_side,false)
			ck((r.p.x-x)*stair_side>27.0 and absf(r.p.y-top)<.2 and r.grounded,"disembark onto original upper platform across the seam")
			for i in range(13): r.advance(STEP,-stair_side,false)
			ck(absf(r.p.x-x)<.25 and absf(r.p.y-top)<.2,"walk normally back inside the cabin")
			ck(r.drop_one_level(),"down action can leave the stopped upper car")
			step(a,45)
			ck(r.grounded and absf(r.p.y-bottom)<.2,"drop safely onto the unchanged lower route")
			key(a,KEY_F)
			var called:Dictionary=r.optional_mine_lift()
			ck(called.phase=="down" and not called.occupied,"F calls the car empty without grabbing the caller")
			ck(until_idle(a) and absf(r.p.y-bottom)<.2,"unoccupied car arrives and caller stays grounded")
			tap(a,a.hud_action_rect("loot"))
			ck(until_idle(a) and absf(r.p.y-top)<.2,"called platform works for the next rider")
			tap(a,a.hud_action_rect("loot"))
			ck(r.optional_mine_lift().phase=="down","touch can send it back from the top")
			ck(until_idle(a) and absf(r.p.y-bottom)<.2,"return trip reaches ground without a fall")
			var lever:Vector2=chest.cache.lever
			seat(r,lever)
			key(a,KEY_F)
			ck(not Loot.locked(chest) and r.shop.gold==gold,"F still activates the old separate lever without gold")
			seat(r,chest.foot)
			key(a,KEY_F);key(a,KEY_F)
			ck(r.shop.gold==gold+chest.gold and not r.gate_open(),"the old chest pays once and cannot open the normal portal")
	a.queue_free();await process_frame
	print("Generated mine lift: ",checks," checks, ",failures," failures.")
	quit(0 if failures==0 else 1)
