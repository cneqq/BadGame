extends SceneTree
const R:=preload("res://game/run_model.gd")
const L:=preload("res://game/mine_lift.gd")
const Draft:=preload("res://tests/fixtures/passive_draft_fixture.gd")
const DT:=1.0/60.0
var checks:=0
var errors:=0

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=18: push_error(what)

func _initialize() -> void: call_deferred("verify")

func seat(r,p:Vector2) -> void:
	r.p=p;r.grounded=true;r.climbing=false;r.v=Vector2.ZERO

func walk(r,x:float) -> bool:
	for i in range(450):
		if absf(r.p.x-x)<.05: return r.grounded
		r.move(DT,clampf((x-float(r.p.x))/(r.PLAYER_SPEEDS[r.hero]*DT),-1,1),0)
	return false

func tick(r,n:int,axis:float=0.0) -> void:
	for i in range(n): r.advance(DT,axis,false)

func routes(seed_id:int,room:Dictionary) -> void:
	for hero in range(3):
		var r:=R.new();r.start(hero,seed_id);r.stage=1;r.enter_stage();r.foes.clear()
		var s:=r.optional_mine_lift()
		var upper:float=s.top_y
		var lower:float=s.bottom_y
		var x:float=s.deck.get_center().x
		var side:= -1.0 if room.mirrored else 1.0
		var gold:int=r.shop.gold
		var terrain_solids:Array=r.combat_solids.duplicate()
		seat(r,Vector2(room.origin+(645.0 if room.mirrored else 15.0),lower))
		var far:float=room.origin+(15.0 if room.mirrored else 645.0)
		ck(walk(r,far) and absf(r.p.y-lower)<.01,"lower bypass unchanged without boarding")
		ck(walk(r,x) and r.world_action()=="lift_up","ordinary walking reaches the active lower car")
		var before:Vector2=r.p
		ck(r.interact_world() and r.p==before and not r.interact_world(),"no position snap on F / repeated tap")
		tick(r,18)
		var mid:=r.optional_mine_lift()
		ck(mid.occupied and mid.phase==&"up" and r.p.y<lower-6 and r.p.y>upper+6 and absf(mid.deck.position.y-r.p.y)<.03,"ride moves continuously with the passenger")
		ck(r.immunity<=0 and r.grounded,"ride doesn't grant invulnerability or fake climbing")
		tick(r,70)
		ck(r.optional_mine_lift().phase==&"idle" and r.grounded and absf(r.p.y-upper)<.03,"bounded ride terminates on stable upper support")
		ck(walk(r,x+side*50) and r.grounded and absf(r.p.y-upper)<.02,"exit onto old mezzanine without another interaction")
		ck(walk(r,x) and r.world_action()=="lift_down" and r.interact_world(),"walk back to start descent")
		tick(r,15)
		var moving_y:float=r.p.y
		r.jump_or_climb();tick(r,2)
		ck(not r.optional_mine_lift().occupied and r.p.y<moving_y-1,"jump releases immediately in midair; no stuck movement")
		tick(r,120)
		ck(r.optional_mine_lift().phase==&"idle" and r.p.y>=upper-.03,"empty cabin keeps travelling after jump")
		# Use the original stair from the ground to call the empty car back.
		seat(r,Vector2(x,lower))
		var rung:Rect2
		for rail:Rect2 in r.ladders():
			if absf(rail.position.y-upper)<.03 and absf(rail.end.y-lower)<.03 and absf(rail.get_center().x-x)<170.0:
				rung=rail
		ck(rung.has_area() and walk(r,rung.get_center().x),"unchanged original stairs remain physically accessible")
		r.jump_or_climb();tick(r,65)
		ck(r.grounded and absf(r.p.y-upper)<.03,"normal climb without riding")
		ck(walk(r,x+side*32) and r.world_action()=="lift_call","a player on adjacent solid deck can call the empty car")
		before=r.p
		ck(r.interact_world() and not r.interact_world(),"empty call starts once")
		tick(r,20)
		ck(not r.optional_mine_lift().occupied and r.p.distance_to(before)<.03,"call never drags or teleports its caller")
		tick(r,70)
		ck(r.mine_lift_boarding_hint() and r.world_action()=="" and not r.interact_world(),"from the fixed dock, F cannot yank the player through its floor")
		ck(walk(r,x) and r.world_action()=="lift_down" and r.interact_world(),"after boarding, a second press rides the called car")
		tick(r,90)
		ck(r.grounded and absf(r.p.y-lower)<.03 and walk(r,x-side*55),"land on ground and walk away")
		ck(r.combat_solids==terrain_solids and r.shop.gold==gold and r.xp==0 and not r.mine_boss_defeated,"geometry for AI, loot and boss completion unchanged")
		# Leave the car in motion and start a different location / run.
		walk(r,x);r.interact_world();tick(r,12)
		r.stage=2;r.enter_stage();ck(r.optional_mine_lift().is_empty(),"no stale rider or lift in ice")
		r.start(hero,seed_id);r.stage=1;r.enter_stage()
		ck(r.optional_mine_lift().phase==&"idle" and is_equal_approx(r.optional_mine_lift().deck.position.y,lower),"fresh run parks the car downstairs")

func tap(v,rect:Rect2) -> void:
	for active in [true,false]:
		var e:=InputEventScreenTouch.new();e.index=0;e.pressed=active
		e.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(e)

func press_f(v) -> void:
	var e:=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;v._input(e)

func real_scene(seed_id:int) -> void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v);v.set_process(false);v.set_physics_process(false);v.soundscape.set_muted(true)
	tap(v,v.home_art.action_rect(0));tap(v,v.HERO_PICK[0])
	v.model.prepare_run(0,seed_id)
	tap(v,v.SHOP_START)
	var r=v.model
	seat(r,Vector2(r.gate_x(),r.floor_y_at(r.gate_x())))
	tap(v,v.GATE);ck(Draft.on_arena(v),"enter mine via real portal/draft/shop")
	tap(v,v.SHOP_START)
	var s:Dictionary=r.optional_mine_lift()
	if s.is_empty(): ck(false,"expected gallery after shop");v.queue_free();return
	r.foes.clear()
	seat(r,Vector2(s.deck.get_center().x,s.bottom_y));v.cam=r.p.x-480
	var button:Rect2=v.hud_action_rect("loot")
	ck(v.at(button.get_center())=="loot","actual Android touch HUD can operate lift")
	tap(v,button);tap(v,button)
	ck(r.optional_mine_lift().phase==&"up" and v.at(button.get_center())!="loot","screen touch starts only one trip")
	for i in range(20): v._physics_process(DT)
	var mid_y:float=r.p.y
	v.open_overlay("pause")
	for i in range(20): v._physics_process(DT)
	ck(is_equal_approx(mid_y,r.p.y) and mid_y<s.bottom_y-4,"real pause freezes motion")
	v.clear_overlay()
	for i in range(100): v._physics_process(DT)
	ck(r.world_action()=="lift_down" and absf(r.p.y-s.top_y)<.01,"resume ends ride normally")
	press_f(v)
	ck(r.optional_mine_lift().phase==&"down","keyboard F shares the same working action")
	v.queue_free();await process_frame

func verify() -> void:
	var w:=R.World.new()
	var orientations:Dictionary={}
	for seed_id in range(128):
		w.generate(seed_id)
		var lift:=L.new();lift.enter(w,1)
		var found:=false
		for room:Dictionary in w.chunks(1):
			if room.id!=w.OptionalRoutes.MINE.id: continue
			found=true
			if not orientations.has(room.mirrored): orientations[room.mirrored]=[seed_id,room.duplicate()]
			var dir:= -1.0 if room.mirrored else 1.0
			var edge:=lift.x+dir*L.WIDTH*.5
			var joint:=false
			for deck:Rect2 in w.scaffolds(1):
				if deck.has_point(Vector2(edge+dir, lift.top_y+1)) and not deck.has_point(Vector2(edge-dir,lift.top_y+1)): joint=true
				ck(not deck.intersects(Rect2(lift.x-19,lift.top_y-54,38,lift.bottom_y-lift.top_y+54)),"whole rider's body fits through shaft")
			ck(joint and absf(w.floor_y_at(1,lift.x)-lift.bottom_y)<.01,"cabin abuts real deck and local floor in either orientation")
		ck(lift.present==found,"no hoist outside lift gallery")
		for stage in [0,2,3]:
			lift.enter(w,stage);ck(lift.snapshot().is_empty(),"no hoist in other stages")
	ck(orientations.size()==2,"mirrored and ordinary gallery samples")
	for data:Array in orientations.values(): routes(data[0],data[1])
	if not orientations.is_empty(): await real_scene(orientations.values()[0][0])
	print("Optional mine hoist: %d checks, %d failures."%[checks,errors]);quit(0 if errors==0 else 1)
