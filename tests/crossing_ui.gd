extends SceneTree

const A := preload("res://game/arena.tscn")
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
const C := preload("res://game/crossing.gd")
const DT := 1.0/60.0
const SEEDS := [0,71,411]
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func ck(value:bool,text:String) -> void:
	checks+=1
	if not value:
		failures+=1
		push_error(text)

func screen(v,rect:Rect2,on:bool,finger:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=finger
	ev.position=v.get_global_transform_with_canvas()*rect.get_center()
	ev.pressed=on
	v._input(ev)

func tap(v,rect:Rect2,finger:int=0) -> void:
	screen(v,rect,true,finger);screen(v,rect,false,finger)

func f(v) -> void:
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=KEY_F
	v._input(ev)

func place(r,x:float,h:float) -> void:
	r.p=Vector2(x,h)
	r.v=Vector2.ZERO
	r.grounded=true

func hold_until(v,input:String,goal:float,ticks:int) -> Dictionary:
	var r=v.model
	var rect:Rect2=v.hud_control_rect(input)
	screen(v,rect,true,5)
	var deepest:float=r.p.y
	var min_visible:=540.0
	var max_visible:=0.0
	var advanced:=0
	var righthand:=input=="right"
	for _t in range(ticks):
		if r.state!="combat": break
		v._physics_process(DT)
		deepest=maxf(deepest,r.p.y)
		min_visible=minf(min_visible,r.p.y+v.camera_lift-55)
		max_visible=maxf(max_visible,r.p.y+v.camera_lift)
		advanced+=1
		if (r.p.x>=goal if righthand else r.p.x<=goal): break
	screen(v,rect,false,5)
	return {"deepest":deepest,"min_visible":min_visible,"max_visible":max_visible,"ticks":advanced}

func retreat(v,wall_x:float,stage_id:Array) -> void:
	var r=v.model
	screen(v,v.hud_control_rect("left"),true,5)
	for h:float in [C.FLOOR+96.0,C.FLOOR+48.0,C.FLOOR]:
		tap(v,v.hud_control_rect("jump"),7)
		ck(not r.grounded,"jump button responds at the western wall %s"%[stage_id])
		for _t in range(90):
			v._physics_process(DT)
			if r.grounded: break
		ck(r.grounded and absf(r.p.y-h)<.03,"each rendered stone ledge supports a jump while backtracking %s (%s)"%[stage_id,r.p])
	screen(v,v.hud_control_rect("left"),false,5)
	ck(r.p.x<wall_x-2 and r.grounded,"can walk back onto the original western bank %s"%[stage_id])

func choose_hero(v,hero:int,seed_id:int) -> void:
	v.hero_unlocks.archer_unlocked=true
	v.hero_unlocks.butcher_unlocked=true
	tap(v,v.home_art.action_rect(0))
	tap(v,v.HERO_PICK[hero])
	var r=v.model
	ck(r.state=="combat" and r.stage==0 and r.hero==hero and v.overlay=="" and r.shop.gold==r.START_GOLD,"fresh run enters plains without initial shop %s"%[[hero,seed_id]])
	# Re-seed after verifying production startup. Do not edit movement or economy
	# to cross an obstacle: only seat the run at the approach to each long section.
	r.start(hero,seed_id)

func follow(v,hero:int,seed_id:int) -> void:
	var r=v.model
	for stage in 4:
		var route=r.world.crossing(stage)
		var stage_id:=[hero,seed_id,stage]
		ck(r.stage==stage and r.state=="combat","entered real stage via normal portal/shops %s"%[stage_id])
		# Boss fights and ambush balance are separate from physical/hud traversability.
		r.foes.clear()
		place(r,route.left-130,C.FLOOR)
		var x:float=route.left
		v.cam=x-300
		v.camera_lift=0.0
		if route.bridge():
			hold_until(v,"right",x+5,200)
			ck(r.p.x>=x and r.world_action()!="bridge","the far side cannot call from midair %s"%[stage_id])
			for _t in range(90): v._physics_process(DT)
			ck(r.p.x<x and r.grounded and route.opened<0.0,"closed pit returns a falling hero to the same bank %s"%[stage_id])
			var button:Rect2=v.hud_action_rect("loot")
			ck(v.at(button.get_center())=="loot" and r.world_action()=="bridge","real bridge actuation in action HUD %s"%[stage_id])
			var before:Vector2=r.p
			if stage==1: tap(v,button)
			else: f(v)
			ck(route.opened>=0.0 and r.p==before and not r.interact_world(),"one action opens bridge, with no snap %s"%[stage_id])
		else:
			if stage==2: ck(route.broken<0.0 and route.escape_steps().is_empty() and r.floor_y_at(x+60)==C.FLOOR,"intact ice starts as solid-looking regular floor without exposing the lower path")
		if stage==2:
			var stats:=hold_until(v,"right",x+route.span()-C.WALL_CLEARANCE,540)
			ck(route.pit() and r.grounded and absf(r.p.y-C.FLOOR-route.depth())<.1,"ice collapses into deep boss arena %s"%[stage_id])
			ck(stats.max_visible<540 and stats.min_visible>0,"camera follows deep fall %s (%s)"%[stage_id,stats])
			ck(route.escape_steps().is_empty() and not r.gate_open(),"no escape ledges or open portal before boss")
			for direction in [-1,1]:
				screen(v,v.hud_control_rect("left" if direction<0 else "right"),true,5)
				for k in range(260):
					if k%55==0: r.jump()
					v._physics_process(DT)
				screen(v,v.hud_control_rect("left" if direction<0 else "right"),false,5)
				ck(r.p.x>=route.left+C.WALL_CLEARANCE-.1 and r.p.x<=route.left+route.span()-C.WALL_CLEARANCE+.1 and r.p.y>C.FLOOR+100,"both walls prevent escape even with repeated jumps")
		else:
			var stats:=hold_until(v,"right",x+C.SPAN+46,540)
			ck(r.p.x>=x+C.SPAN+45 and r.grounded and absf(r.p.y-C.FLOOR)<.01,"touch-gated route can reach far bank without purchased items %s (%s)"%[stage_id,r.p])
			ck(stats.max_visible<540 and stats.min_visible>0,"camera keeps the hero in frame %s (%s)"%[stage_id,stats])
			if not route.bridge():
				ck(stats.deepest>C.FLOOR+100.0,"walking falls into basin then uses the stairs %s"%[stage_id])
				for ledge:Rect2 in route.escape_steps():
					ck(ledge.size.x>=C.WALL_CLEARANCE+12,"ledge supports stance away from wall")
					ck(r.combat_solids.has(ledge) and not r.clear_line(ledge.get_center()-Vector2(0,40),ledge.get_center()+Vector2(0,21)),"visible escape ledges also block projectile rays %s"%[stage_id])
				ck(route.escape_steps().size()==2,"ground and fresh collapse expose exactly two ledges")
	
				# Wait at right edge, then go down from the right and try to reach
				# the sealed left wall. The shaft should stop, not teleport or trap.
				screen(v,v.hud_control_rect("left"),true,5)
				for _t in range(180): v._physics_process(DT)
				screen(v,v.hud_control_rect("left"),false,5)
				ck(r.grounded and absf(r.p.x-x-C.WALL_CLEARANCE)<.1 and r.p.y>C.FLOOR+100.0,"cannot phase through lower left wall %s (%s)"%[stage_id,r.p])
				retreat(v,x,stage_id)
				hold_until(v,"right",x+C.SPAN+46,540)
				ck(r.p.x>=x+C.SPAN+45 and r.grounded,"can exit pit again after returning backwards %s"%[stage_id])
		if stage==1:
			var before:float=r.hp
			route.rock_at=-1.0
			route.next_rock=0.0
			v._physics_process(DT)
			for _t in range(44): v._physics_process(DT)
			ck(route.rock_at>0.0 and r.hp>=before,"stalactite telegraphs before damage %s"%[stage_id])
			var sealed:float=r.hp
			for _t in range(30): v._physics_process(DT)
			ck(r.hp<sealed and r.state=="combat","not moving during the whole warning applies one environment hit %s"%[stage_id])
			route.rock_at=-1.0
			route.next_rock=0.0
			v._physics_process(DT)
			hold_until(v,"right",r.p.x+128,60)
			var safe:float=r.hp
			for _t in range(78): v._physics_process(DT)
			ck(r.hp>=safe,"moving away from the held warning avoids the hit %s"%[stage_id])
		if stage<3:
			# Credit guard victory to isolate transitions, not to simulate fights.
			if stage==1: r.mine_boss_defeated=true
			if stage==2: r.boss_defeated=true
			place(r,r.gate_x(),r.floor_y_at(r.gate_x()))
			tap(v,v.hud_action_rect("gate"))
			ck(Draft.on_arena(v) and v.overlay=="shop","between-zone shop and passive draft still open %s"%[stage_id])
			tap(v,v.SHOP_START)

func verify() -> void:
	for hero in 3:
		for seed_id:int in SEEDS:
			var v=A.instantiate()
			root.add_child(v)
			v.set_process(false);v.set_physics_process(false)
			v.soundscape.set_muted(true)
			choose_hero(v,hero,seed_id)
			follow(v,hero,seed_id)
			v.queue_free()
			await process_frame
	print("CROSSING UI AUDIT ",checks," checks, ",failures," failures, ",3*SEEDS.size()," runs.")
	quit(0 if failures==0 else 1)
