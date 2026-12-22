extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
# Real combat stepping; armour/geometry isolates each ordinary cast, and the
# scene starts through the usual touch menu and cave portal.
const Run:=preload("res://game/run_model.gd")
const Move:=preload("res://game/creep_behaviors.gd")
const STEP:=1.0/60
var fails:=0
var checks:=0
var draws:=0

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,msg:String) -> void:
	checks+=1
	if not ok:
		fails+=1
		if fails<16: push_error(msg)

func input(view,rect:Rect2,on:bool,finger:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=finger
	ev.position=view.get_global_transform_with_canvas()*rect.get_center()
	ev.pressed=on
	view._input(ev)

func tap(view,rect:Rect2) -> void:
	input(view,rect,true)
	input(view,rect,false)

func place(r,x:float,y:float) -> void:
	r.p=Vector2(x,y)
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.dropping_through=false
	r.ascent_rail=Rect2()

func fixture(kind:String,gap:float) -> Run:
	var r:=Run.new()
	r.start(0,27)
	r.rocks().clear()
	r.scaffolds().clear()
	r.ladders().clear()
	r.combat_solids.clear()
	r.route_edges.clear()
	for e in r.foes.duplicate():
		if Move.mode(e)==kind:
			r.foes.assign([e])
			e.x=1260.0
			e.y=Run.FLOOR
			e.home=e.x
			e.home_y=e.y
			e.cooldown=0.0
			e.speed=0.0
			e.hp=1000.0
			e.max_hp=1000.0
			break
	place(r,1260.0+gap,Run.FLOOR)
	return r

func commit(r,kind:String) -> Dictionary:
	r.advance(STEP,0,false)
	var e:Dictionary=r.foes[0]
	var a:=Move.session(e)
	ck(a.get("kind")==kind and a.get("phase")=="tell" and e.wind>=.60,"ready "+kind+" starts a visible wind-up")
	return e

func ready(r,e:Dictionary) -> void:
	var hp:float=r.hp
	while Move.session(e).get("phase")=="tell" and e.wind>STEP+.0001:
		r.advance(STEP,0,false)
	ck(r.hp==hp,"no damage during warning")
	r.advance(STEP,0,false)

func losses(r,count:int) -> int:
	var hits:=0
	for i in range(count):
		var hp:float=r.hp
		r.advance(STEP,0,false)
		if r.hp<hp-.05: hits+=1
	return hits

func test_moth() -> void:
	var r:=fixture("moth",102.0)
	var e:=commit(r,"moth")
	var at:float=e.x
	var lift:=r.foe_hover(e)
	for i in range(10): r.advance(STEP,0,false)
	ck(absf(e.x-at)>6.0 and r.foe_hover(e)>lift+3.0,"moth visibly circles before its dive")
	for i in range(10): r.advance(STEP,0,false)
	ck(absf(e.x-at)<8.0 and r.foe_hover(e)>lift+13.0,"moth traces an orbit, not a diagonal shuffle")
	ready(r,e)
	ck(losses(r,32)==1,"moth crossing its locked target hits once")
	r=fixture("moth",102.0)
	e=commit(r,"moth")
	place(r,r.p.x+70.0,Run.FLOOR)
	ready(r,e)
	ck(losses(r,32)==0,"dodge outside the moth's locked route")

func test_moth_diagonal() -> void:
	for side in [-1.0,1.0]:
		var r:=fixture("moth",102.0*side)
		var e:=commit(r,"moth")
		var route:Dictionary=Move.session(e).get("route",{})
		if route.is_empty():
			ck(false,"moth locks a physical approach")
			continue
		var from:Vector2=route.from
		var to:Vector2=route.to
		ck((to.x-from.x)*side>100.0 and to.y-from.y>=50.0,"both mirrored starts establish a descending diagonal")
		ready(r,e)
		ck(r.foe_center(e).distance_to(from)<.1,"displayed/simulated body starts at the marked takeoff")
		var last:=from
		var diagonal:=true
		var hits:=0
		for i in range(46):
			var hp:=r.hp
			r.immunity=0.0
			r.advance(STEP,0,false)
			if r.hp<hp-.05: hits+=1
			var a:=Move.session(e)
			if a.get("phase")!="move": continue
			var actual:=r.foe_center(e)
			var expected:=from.lerp(to,float(a.age)/float(a.duration))
			if actual.distance_to(expected)>.12 or (actual.x-last.x)*side<=0.0 or actual.y<=last.y:
				diagonal=false
			last=actual
		ck(diagonal and last.distance_to(to)<8.0,"actual motion descends monotonically along the preview line")
		ck(hits==1,"one contact in the dive and no damage in recall, even with no immunity")
	var r:=fixture("moth",102.0)
	var e:=commit(r,"moth")
	var locked:Vector2=Move.session(e).route.to
	place(r,r.p.x+84,Run.FLOOR)
	r.face=-1
	for i in range(17): r.advance(STEP,0,false)
	ck(Move.session(e).route.to==locked,"stepping and turning during the tell never retarget the fixed dive")
	ready(r,e)
	ck(losses(r,48)==0,"a real retreat can dodge the fixed line")

	r=fixture("moth",0.0)
	e=commit(r,"moth")
	var point:Dictionary=Move.session(e).get("route",{})
	ck(not point.is_empty() and absf(Vector2(point.to).x-Vector2(point.from).x)>=Move.MOTH_MIN_RUN,"a hero immediately below still sees a diagonal instead of a vertical drop")
	ready(r,e)
	ck(losses(r,48)==1,"chosen same-X flank still threatens a hero who does not dodge")

func test_moth_barriers() -> void:
	var r:=fixture("moth",102.0)
	var e:=commit(r,"moth")
	var wall:=Rect2(1310.0,260.0,2.0,161.0)
	r.rocks().append(wall)
	r.combat_solids.append(wall)
	ready(r,e)
	var furthest:=float(e.x)
	var hit:=false
	for i in range(42):
		var hp:=r.hp
		r.advance(STEP,0,false)
		furthest=maxf(furthest,e.x)
		hit=hit or r.hp<hp-.05
	ck(furthest<=wall.position.x-11.9 and not hit,"late thin wall clips flying body and prevents a hit behind it")
	r=fixture("moth",102.0)
	var deck:=Rect2(1291.0,336.0,78.0,14.0)
	r.scaffolds().append(deck)
	r.combat_solids.append(deck)
	e=commit(r,"moth")
	var route:Dictionary=Move.session(e).get("route",{})
	ck(route.get("blocked",false) and Vector2(route.get("to",Vector2.INF)).x<r.p.x-32.0,"preview ends at the obstructing tier, not below or through it")
	ready(r,e)
	ck(losses(r,48)==0 and Move.session(e).is_empty(),"a deck that clips the preplanned arc cannot transmit a hit to the tier below")

	r=fixture("moth",102.0)
	var overhead:=Rect2(1190.0,335.0,280.0,15.0)
	r.scaffolds().append(overhead)
	r.combat_solids.append(overhead)
	e=commit(r,"moth")
	route=Move.session(e).get("route",{})
	ck(not route.is_empty() and not route.blocked and route.rise<4.0 and Vector2(route.to).y>Vector2(route.from).y+20.0,"low cave roof limits the climb without preventing the real diagonal")
	ready(r,e)
	ck(losses(r,48)==1,"crouched route under the existing deck can reach a player in that same corridor")

func moth_normal_scene(view) -> void:
	view.menu()
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	tap(view,view.SHOP_START)
	var r:Run=view.model
	ck(r.state=="combat" and r.stage==0,"moth test started through normal menu and shop inputs")
	var e:Dictionary={}
	for foe in r.foes:
		if Move.mode(foe)=="moth":
			e=foe
			break
	if e.is_empty():
		ck(false,"the ordinary plains include a real moth")
		return
	r.foes.assign([e])
	e.x=180.0
	e.y=r.floor_y_at(e.x)
	e.home=e.x
	e.home_y=e.y
	e.elite=""
	e.cooldown=0.0
	place(r,282.0,r.floor_y_at(282.0))
	view.cam=0.0
	view._physics_process(STEP)
	var a:=Move.session(e)
	ck(a.get("kind")=="moth" and a.get("phase")=="tell","actual arena prepares the visible diagonal guide")
	var before:=draws
	view.queue_redraw()
	await process_frame
	await process_frame
	var right:Rect2=view.layout.rect_for("right")
	input(view,right,true,1)
	for i in range(18): view._physics_process(STEP)
	input(view,right,false,1)
	for i in range(32): view._physics_process(STEP)
	a=Move.session(e)
	ck(a.get("phase")=="move" and a.has("dive_center"),"actual arena plays the diagonal, not an instant ground hit")
	view.queue_redraw()
	await process_frame
	await process_frame
	for i in range(44): view._physics_process(STEP)
	ck(draws>=before+2 and r.hp==r.max_hp,"both guide and motion render, and touch movement avoids the dive")

func test_ram() -> void:
	var r:=fixture("ram",94.0)
	var wall:=Rect2(1390.0,320.0,26.0,101.0)
	r.rocks().append(wall)
	r.combat_solids.append(wall)
	var e:=commit(r,"ram")
	ready(r,e)
	ck(losses(r,35)==1,"ram's body makes one charge contact only")
	ck(e.x<=wall.position.x-17.0+.06 and e.x>=wall.position.x-21.0,"charge is stopped at the wall")
	ck(Move.session(e).is_empty() and e.charge_timer==0.0 and e.cooldown>0.0,"wall impact ends the active attack and enforces recovery")
	r=fixture("ram",94.0)
	e=commit(r,"ram")
	e.rooted=1.0
	r.advance(STEP,0,false)
	ck(Move.session(e).is_empty() and losses(r,35)==0,"frost cancels an ordinary charge tell")

func missed_ram(gap:float) -> Run:
	var r:=fixture("ram",94.0)
	var e:=commit(r,"ram")
	place(r,float(e.x)+gap,Run.FLOOR)
	ready(r,e)
	var before:=r.hp
	for i in range(32):
		r.advance(STEP,0,false)
		if Move.session(e).get("retry",false): break
	ck(r.hp==before,"dodging the first ram route causes no contact damage")
	return r

func test_ram_retry() -> void:
	var r:=missed_ram(203.0)
	var e:=r.foes.front() as Dictionary
	var a:=Move.session(e)
	ck(a.get("retry",false) and a.get("phase")=="tell" and e.wind>=.64 and e.charge_timer==0.0,"clean miss starts a new full, non-damaging warning")
	if not a.get("retry",false): return
	ck(absf(Vector2(a.start).x-e.x)<.02 and Vector2(a.spot).x>r.p.x+30.0,"second tell starts at the stopped ram and draws a new route")
	ready(r,e)
	ck(losses(r,32)==1 and Move.session(e).is_empty() and e.cooldown>0.0,"ignoring the second tell hits once and ends the cast")
	r=missed_ram(203.0)
	e=r.foes.front()
	a=Move.session(e)
	place(r,Vector2(a.get("spot",r.p)).x+45.0,Run.FLOOR)
	ready(r,e)
	ck(losses(r,32)==0 and Move.session(e).is_empty() and e.cooldown>0.0,"second clean miss has no third wind-up")
	r=missed_ram(203.0)
	e=r.foes.front()
	e.rooted=1.0
	r.advance(STEP,0,false)
	ck(Move.session(e).is_empty() and losses(r,35)==0,"frost cancels the second warning")
	r=missed_ram(315.0)
	e=r.foes.front()
	ck(Move.session(e).is_empty() and e.cooldown>0.0,"a distant player does not trigger a retry")
	r=fixture("ram",94.0)
	e=commit(r,"ram")
	r.immunity=2.0
	ready(r,e)
	ck(losses(r,32)==0 and Move.session(e).is_empty(),"immunity still counts as a contacted target, not a miss")

func ram_normal_scene(view) -> void:
	view.menu()
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	tap(view,view.SHOP_START)
	var r:Run=view.model
	ck(r.state=="combat" and r.stage==0,"ram test started through normal menu and shop inputs")
	var ram:Dictionary={}
	for e in r.foes:
		if Move.mode(e)=="ram":
			ram=e
			break
	if ram.is_empty():
		ck(false,"real plains encounter includes an ordinary ram")
		return
	r.foes.assign([ram])
	r.rocks().clear()
	r.scaffolds().clear()
	r.combat_solids.clear()
	r.route_edges.clear()
	ram.x=180.0
	ram.y=r.floor_y_at(180.0)
	ram.home=ram.x
	ram.home_y=ram.y
	ram.cooldown=0.0
	ram.elite=""
	ram.speed=0.0
	place(r,274.0,r.floor_y_at(274.0))
	view.cam=0.0
	view._physics_process(STEP)
	var before:=draws
	view.queue_redraw()
	await process_frame
	await process_frame
	var right:Rect2=view.layout.rect_for("right")
	input(view,right,true,1)
	for i in range(28): view._physics_process(STEP)
	input(view,right,false,1)
	for i in range(61):
		view._physics_process(STEP)
		if Move.session(ram).get("retry",false): break
	var retry:=Move.session(ram)
	ck(retry.get("retry",false) and retry.get("phase")=="tell","dodging through real touch controls triggers the second warning")
	view.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>=before+2,"real arena draws the first and second warnings")

func test_mole() -> void:
	var r:=fixture("mole",63.0)
	var original_x:=r.p.x
	r.face=-1
	var e:=commit(r,"mole")
	var patch:Vector2=Move.session(e).spot
	ck(Move.session(e).rear and patch.x==original_x+Move.MOLE_BACK and patch.y==r.floor_y_at(patch.x),"left-facing hero gets a readable warning behind them to the right")
	ready(r,e)
	ck(losses(r,24)==1 and absf(e.x-patch.x)<.08,"emerges once at the marked rear position, within existing impact reach")
	r=fixture("mole",63.0)
	r.face=1
	e=commit(r,"mole")
	patch=Move.session(e).spot
	ck(Move.session(e).rear and patch.x==original_x-Move.MOLE_BACK,"mirrored facing locks the mirrored rear position")
	place(r,r.p.x+58.0,Run.FLOOR)
	r.face=-1
	for i in range(12): r.advance(STEP,0,false)
	ck(Move.session(e).spot==patch,"preparation never follows later hero movement or turn")
	ready(r,e)
	ck(losses(r,25)==0 and absf(e.x-patch.x)<.08,"dodging a locked rear warning avoids the eruption")
	r=fixture("mole",63.0)
	r.face=1
	e=commit(r,"mole")
	ck(Move.session(e).spot==patch,"same seed, facing and starting positions pick the same point")
	r=fixture("mole",63.0)
	r.face=-1
	e=commit(r,"mole")
	var barrier:=Rect2(1299.0,345.0,19.0,76.0)
	r.rocks().append(barrier)
	r.combat_solids.append(barrier)
	ready(r,e)
	ck(losses(r,25)==0 and e.x<barrier.position.x,"burrowing does not tunnel through a wall added after the warning")

func test_mole_rear_fallback() -> void:
	var r:=fixture("mole",63.0)
	r.face=-1
	var wall:=Rect2(1372.0,345.0,27.0,76.0)
	r.rocks().append(wall)
	r.combat_solids.append(wall)
	var e:=commit(r,"mole")
	var warning:=Move.session(e)
	ck(not warning.rear and warning.spot==r.p,"rear center clear but the body clips a wall; fall back to the marked reachable point")
	ready(r,e)
	ck(losses(r,25)==1 and e.x<wall.position.x,"fallback erupts once, never on the other side of the wall")

	r=fixture("mole",63.0)
	r.face=-1
	e=r.foes[0]
	var deck:=Rect2(1210.0,346.0,130.0,15.0)
	r.scaffolds().append(deck)
	r.combat_solids.append(deck)
	e.y=deck.position.y
	e.home_y=e.y
	place(r,r.p.x,deck.position.y)
	e=commit(r,"mole")
	warning=Move.session(e)
	ck(not warning.rear and warning.spot==r.p,"rear over an unsupported edge falls back on the same platform")
	ready(r,e)
	ck(losses(r,25)==1 and e.y==deck.position.y and not e.falling,"fall back stays above the ground under the deck")

	r=fixture("mole",63.0)
	e=r.foes[0]
	r.face=1
	e.x=88.0
	e.home=e.x
	place(r,21.0,Run.FLOOR)
	e=commit(r,"mole")
	warning=Move.session(e)
	ck(not warning.rear and Vector2(warning.spot).x>=19.0,"map edge can't produce an off-screen rear eruption")

	r=fixture("mole",63.0)
	e=r.foes[0]
	var isolated:=Rect2(1279.0,315.0,22.0,106.0)
	r.rocks().append(isolated)
	r.combat_solids.append(isolated)
	r.face=-1
	# Existing aggro won't choose this obstructed cast; directly validate the
	# planner's last-resort behavior if geometry changed on that same frame.
	Move.begin(r,e,r.p-Vector2(0,30))
	warning=Move.session(e)
	ck(not warning.get("rear",true) and Vector2(warning.get("spot",Vector2.ZERO))==Vector2(e.x,e.y),"when both target paths are blocked, stay on the original footing")
	ready(r,e)
	ck(losses(r,25)==0 and e.x<isolated.position.x,"last-resort eruption cannot harm an actor through a wall")

func test_bird() -> void:
	var r:=fixture("bird",184.0)
	var e:=commit(r,"bird")
	ready(r,e)
	ck(r.bolts.size()==3,"bird casts a fan of exactly three feathers")
	if r.bolts.size()!=3: return
	var saved:=r.bolts.duplicate()
	ck(saved[0].kind=="creep_feather" and absf(saved[0].vel.angle_to(saved[2].vel))>.30,"fan opens instead of making stacked darts")
	var hits:=0
	for bolt in saved:
		r.immunity=0.0 # test the shared receipt, not the usual immunity.
		var old:float=r.hp
		bolt.pos=r.p-Vector2(7.0,30.0)
		bolt.vel=Vector2(420,0)
		ck(Move.feather(r,bolt,STEP),"feather contact consumes the projectile")
		if r.hp<old: hits+=1
	ck(hits==1,"overlap cannot multiply one feather fan's damage")
	r=fixture("bird",184.0)
	e=commit(r,"bird")
	ready(r,e)
	ck(losses(r,39)==1,"ordinary simulation does hit with a centered feather")

func test_toad() -> void:
	var r:=fixture("toad",80.0)
	var e:=commit(r,"toad")
	var cast:=Move.session(e)
	var target:Vector2=cast.preview.pos
	var feet:=Vector2(e.x,e.y)
	ck(cast.preview.land and absf(target.x-r.p.x)<.8 and absf(target.y-Run.FLOOR)<.01 and r.bolts.is_empty(),"toad visibly previews a reachable floor spot before release")
	ready(r,e)
	ck(r.bolts.size()==1 and r.bolts[0].kind=="creep_spit","the warning releases one airborne poison spit")
	if r.bolts.is_empty(): return
	var min_y:float=r.bolts[0].pos.y
	var old_hp:=r.hp
	for i in range(25):
		r.advance(STEP,0,false)
		if not r.bolts.is_empty(): min_y=minf(min_y,r.bolts[0].pos.y)
	ck(min_y<float(cast.origin.y)-8.0 and Vector2(e.x,e.y)==feet,"the spit takes a visible XY arc; the creature never leaps")
	ck(r.hp==old_hp and r.bolts.is_empty() and r.creep_pools.size()==1,"only the actual surface splash spawns exactly one pool; no projectile or contact damage")
	if r.creep_pools.is_empty(): return
	ck(r.creep_pools[0].pos.distance_to(target)<.09,"pool matches the locked landing preview")
	e.cooldown=20.0
	ck(losses(r,145)==3 and r.creep_pools.is_empty(),"persistent exposure takes at most three spaced ticks and expires")
	r=fixture("toad",80.0)
	e=commit(r,"toad")
	place(r,r.p.x+80.0,Run.FLOOR)
	ready(r,e)
	ck(losses(r,150)==0,"running out of the lit pool avoids poison; attack does not home")
	for i in range(13):
		e.combat_id=i
		Move._add_pool(r,e,target,true)
	ck(r.creep_pools.size()==Move.MAX_POOLS,"effect budget limits concurrent pools")
	var keep:=r.creep_pools.size()
	Move._add_pool(r,e,target,true)
	ck(r.creep_pools.size()==keep,"one toad replaces its previous pool")
	r.enter_stage()
	ck(r.creep_pools.is_empty() and r.bolts.is_empty(),"transition clears all pools and projectiles")

func test_toad_surfaces() -> void:
	var r:=fixture("toad",80.0)
	var e:=commit(r,"toad")
	ready(r,e)
	var wall:=Rect2(1300.0,305.0,3.0,Run.FLOOR-305.0)
	r.rocks().append(wall)
	r.combat_solids.append(wall)
	var bolt:Dictionary=r.bolts[0]
	ck(Move.spit(r,bolt,.43) and Vector2(bolt.pos).x<=wall.position.x+.06,"one long step cannot tunnel through a thin wall added during flight")
	ck(r.creep_pools.is_empty() and losses(r,35)==0,"a wall splash creates no hazard beyond or beside the wall")

	r=fixture("toad",80.0)
	e=commit(r,"toad")
	var hanging:=Rect2(1268.0,366.0,63.0,9.0)
	r.scaffolds().append(hanging)
	r.combat_solids.append(hanging)
	ready(r,e)
	ck(losses(r,40)==0 and r.creep_pools.is_empty() and r.bolts.is_empty(),"spit hitting the underside of a deck makes no pool")
	r=fixture("toad",80.0)
	var deck:=Rect2(1305.0,397.0,60.0,9.0)
	r.scaffolds().append(deck)
	r.combat_solids.append(deck)
	e=commit(r,"toad")
	var intercept:Dictionary=Move.session(e).preview
	ck(intercept.land and not intercept.terrain and absf(Vector2(intercept.pos).y-deck.position.y)<.03,"warning marks a platform intercepted from above, not the ground below")
	ready(r,e)
	ck(losses(r,44)==0 and r.creep_pools.size()==1,"pool on the upper surface cannot harm the player below")
	if r.creep_pools.size()==1:
		var pool:Dictionary=r.creep_pools[0]
		ck(Vector2(pool.pos).distance_to(intercept.pos)<.09 and pool.bounds.x>=deck.position.x and pool.bounds.y<=deck.end.x,"platform pool is clipped to the actual landing support, not the toad's support")
		place(r,Vector2(pool.pos).x,deck.position.y)
		ck(losses(r,1)==1,"touching poison on the platform does deal its normal delayed damage")

	r=fixture("toad",80.0)
	e=commit(r,"toad")
	e.rooted=1.1
	ck(losses(r,70)==0 and r.bolts.is_empty() and r.creep_pools.is_empty(),"fresh frost cancels the telegraph before release")

func test_toad_on_mine_slope() -> void:
	var r:=Run.new()
	r.start(0,27)
	r.stage=1
	r.enter_stage()
	for e in r.foes:
		if Move.mode(e)!="toad": continue
		r.foes.assign([e])
		e.x=425.0
		e.y=r.floor_y_at(e.x)
		e.home=e.x
		e.home_y=e.y
		e.cooldown=0.0
		var goal:=495.0
		place(r,goal,r.floor_y_at(goal))
		ck(absf(r.p.y-e.y)>10.0,"mine fixture uses an actual, continuous ramp")
		e=commit(r,"toad")
		var landing:Dictionary=Move.session(e).get("preview",{})
		ck(landing.get("terrain",false) and absf(Vector2(landing.pos).y-r.floor_y_at(Vector2(landing.pos).x))<.03,"mine telegraph follows the authored soil height")
		ready(r,e)
		for i in range(32): r.advance(STEP,0,false)
		ck(r.creep_pools.size()==1 and absf(Vector2(r.creep_pools[0].pos).y-r.floor_y_at(Vector2(r.creep_pools[0].pos).x))<.03,"actual mine slope impact rests on the same soil")
		return
	ck(false,"seeded mine has an ordinary toad")

func toad_normal_scene(view) -> void:
	view.menu()
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	tap(view,view.SHOP_START)
	var r:Run=view.model
	ck(r.state=="combat" and r.stage==0,"toad test started through normal menu and shop inputs")
	var e:Dictionary={}
	for foe in r.foes:
		if Move.mode(foe)=="toad":
			e=foe
			break
	if e.is_empty():
		ck(false,"plains include a real swamp toad")
		return
	r.foes.assign([e])
	e.x=190.0
	e.y=r.floor_y_at(e.x)
	e.home=e.x
	e.home_y=e.y
	e.elite=""
	e.cooldown=0.0
	place(r,270,r.floor_y_at(270))
	view.cam=0.0
	view._physics_process(STEP)
	var tell:=Move.session(e)
	ck(tell.get("kind")=="toad" and tell.get("phase")=="tell","real arena shows the targeting arc")
	var before:=draws
	view.queue_redraw()
	await process_frame
	await process_frame
	# Tap and hold movement, dodge to the right, and stop on the safe side.
	input(view,view.layout.rect_for("right"),true,1)
	for i in range(16): view._physics_process(STEP)
	input(view,view.layout.rect_for("right"),false,1)
	for i in range(39): view._physics_process(STEP)
	ck(r.bolts.size()==1 and r.bolts[0].kind=="creep_spit","real arena has a visible projectile during travel")
	view.queue_redraw()
	await process_frame
	await process_frame
	for i in range(35): view._physics_process(STEP)
	ck(r.creep_pools.size()==1 and r.hp==r.max_hp,"telegraphed landing is dodged by moving through actual controls")
	view.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>=before+3,"live scene draws warning, projectile, and impact pool")

func cave(view) -> void:
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	tap(view,view.SHOP_START)
	var r=view.model
	ck(r.state=="combat" and r.stage==0 and r.p==Vector2(130,421),"real game entry")
	r.foes.clear()
	var right:Rect2=view.layout.rect_for("right")
	input(view,right,true,1)
	for i in range(2280):
		if r.near_gate(): break
		var prev:float=r.p.x
		view._physics_process(STEP)
		if absf(prev-r.p.x)<.02 and r.grounded: tap(view,view.layout.rect_for("jump"))
	input(view,right,false,1)
	tap(view,view.GATE)
	ck(r.state=="preparing" and r.pending_stage==1,"first actual portal opens the passive selection")
	ck(PassiveFixture.on_arena(view),"Select one offered passive through ordinary touch before entering the shop")
	tap(view,view.SHOP_START)
	ck(r.stage==1 and r.state=="combat","shop starts ordinary dark cave")
	var found:Dictionary={}
	for e in r.foes:
		if e.style=="seeker_boss": ck(e.is_boss and Move.mode(e)=="","Seeker is not routed through ordinary attacks")
		if found.is_empty() and Move.mode(e)=="mole": found=e
	ck(not found.is_empty(),"mine still spawns the original mole")
	if found.is_empty(): return
	r.foes.assign([found])
	# Isolate paint and melee at the first connected slope. Keep actual
	# slopes, decks, lanterns and ambient light, only adjust actor positions.
	found.x=486.0
	found.y=r.floor_y_at(found.x)
	found.home=found.x
	found.home_y=found.y
	found.cooldown=0.0
	place(r,551.0,r.floor_y_at(551.0))
	view.cam=250.0
	view._physics_process(STEP)
	var tell:=Move.session(found)
	var patch:Vector2=tell.get("spot",Vector2.ZERO)
	ck(tell.get("kind")=="mole" and tell.get("rear",false) and absf(patch.x-551.0)==Move.MOLE_BACK and is_equal_approx(patch.y,r.floor_y_at(patch.x)),"rear marker follows the live mined slope and terrace")
	var before_tell:=draws
	view.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>before_tell,"actual dark-cave preview drawn")
	var prev:=draws
	input(view,right,true,1)
	for i in range(26): view._physics_process(STEP)
	input(view,right,false,1)
	ck(Move.session(found).get("spot",Vector2.ZERO)==patch and view.model.p.distance_to(patch)>52.0,"real move input dodges the same locked mound")
	tap(view,view.layout.rect_for("jump"))
	view.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>prev,"live dark-cave telegraph drawn through arena")
	r.stage=2
	r.enter_stage()
	var ice:Dictionary=r.foes[-1]
	ck(Move.mode(ice)=="" and ice.is_boss,"the ice boss does not enter ordinary-species behavior")
	r.stage=3
	r.enter_stage()
	var night:Dictionary=r.foes[-1]
	ck(Move.mode(night)=="" and night.is_boss,"the Night Butcher remains untouched")

func exercise() -> void:
	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	view.set_physics_process(false)
	view.soundscape.set_muted(true)
	view.draw.connect(func(): draws+=1)
	test_moth()
	test_moth_diagonal()
	test_moth_barriers()
	test_ram()
	test_ram_retry()
	test_mole()
	test_mole_rear_fallback()
	test_bird()
	test_toad()
	test_toad_surfaces()
	test_toad_on_mine_slope()
	await cave(view)
	await ram_normal_scene(view)
	await toad_normal_scene(view)
	await moth_normal_scene(view)
	view.queue_free()
	await process_frame
	print("Creep behaviors: ",checks," checks, ",draws," live draws, both bosses excluded; ",fails," failures.")
	quit(0 if fails==0 else 1)
