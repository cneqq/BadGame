extends SceneTree
const Run=preload("res://game/run_model.gd")
const World=preload("res://game/world.gd")
const Icicle=preload("res://game/ice_icicle.gd")
const Arena=preload("res://game/arena.tscn")
var checks:=0
var failures:=0
var mirrors:Array[int]=[-1,-1]
var ctx:=""

func _initialize()->void: call_deferred("probe")
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=22: push_error("%s — %s"%[ctx,what])

func inspect_layout()->void:
	var w:=World.new()
	var count:=0
	for seed in 512:
		ctx="seed %d"%seed
		w.generate(seed)
		var stage_before:=w._stages[2].duplicate(true)
		var layout:=Icicle.layout_for(w)
		var expected:=false
		for i in [1,2]: expected=expected or w.chunks(2)[i].id==Icicle.ROOM
		ck(layout.is_empty()!=expected,"only middle blue-mine room, no encounter in other seeds")
		ck(w._stages[2]==stage_before,"no geometry, rewards, enemies, lights, boss or RNG layout mutations")
		if not expected: continue
		count+=1
		var room:Dictionary
		for c in w.chunks(2):
			if c.id==Icicle.ROOM: room=c
		if mirrors[int(room.mirrored)]<0: mirrors[int(room.mirrored)]=seed
		var x:float=layout.x
		ck(absf(x-w._at(room.origin,Icicle.LOCAL_X,room.mirrored))<.01,"mirrored world x")
		ck(layout.ceiling_y==168.0 and layout.anchor_y==206.0 and layout.impact_y==327.0,"both canonical supports and idle length")
		var lane:=Rect2(x-Icicle.RADIUS,layout.ceiling_y,Icicle.RADIUS*2.0,layout.impact_y-layout.ceiling_y)
		var attached:=false
		var catches:=false
		for slab:Rect2 in w.scaffolds(2):
			ck(not lane.intersects(slab),"nothing between the mount and the impact")
			if slab.position.x<lane.position.x and slab.end.x>lane.end.x:
				attached=attached or absf(slab.end.y-layout.ceiling_y)<.01
				catches=catches or absf(slab.position.y-layout.impact_y)<.01
		ck(attached and catches,"both ends of shaft lie on actual platforms")
		for rail:Rect2 in w.ladders(2): ck(not rail.intersects(lane.grow_individual(19,0,19,0)),"safe ladder")
		for obj:Dictionary in w.loot_props(2): ck(not lane.grow(35).has_point(obj.foot),"no loot in danger lane")
		for sample in [-46,0,46]:
			ck(w.floor_y_at(2,x+sample)-Run.PLAYER_HEIGHT>layout.impact_y,"whole body safe on ground")
		ck(w.gate_x(2)-x>780,"not a boss or portal hazard")
		var bridge:=w.ice_bridge_layout(2)
		if not bridge.is_empty(): ck(absf(x-Rect2(bridge.rect).get_center().x)>440,"other event is in a separate room")
	ck(mirrors.min()>=0 and count>=200 and count<=300,"both mirrors plus skipped seed coverage")
	print("Blue mine: %d/512 eligible seeds; plain/mirrored examples %s."%[count,mirrors])

func battle(a,hero:int,seed:int):
	a.model.start(hero,seed)
	a.overlay=""
	var m=a.model
	ck(m.optional_ice_icicle().is_empty(),"nothing in the plains")
	m.stage=2;m.enter_stage()
	ck(m.foes.back().style=="archer_boss","normal ice boss")
	m.foes.clear()
	return m

func pose(m,pos:Vector2):
	m.p=pos;m.v=Vector2.ZERO;m.grounded=true;m.climbing=false
func physics(a,seconds:float,dt:float):
	for i in ceili(seconds/dt): a._physics_process(dt)
func walk(m,x:float,dt:float):
	var d:=signf(x-m.p.x)
	for i in ceili(2.2/dt):
		if d*(x-m.p.x)<=.01: break
		m.advance(dt,d,false)
	return d*(x-m.p.x)<=.01

func live(a,hero:int,mirror:int,dt:float)->void:
	ctx="hero %d mirror %d at %d Hz"%[hero,mirror,roundi(1/dt)]
	var m=battle(a,hero,mirrors[mirror])
	var s:Dictionary=m.optional_ice_icicle()
	ck(s.phase=="idle" and s.age==0.0 and s.tip_y==s.anchor_y and s.x>0,"idle snapshot")
	var x:float=s.x;var y:float=s.impact_y
	var facing:=1.0 if mirror==0 else -1.0
	var gold:int=m.shop.gold;var xp:int=m.xp;var rng_before:int=m.rng.state
	s.x=0;ck(m.optional_ice_icicle().x==x,"copied snapshot")
	pose(m,Vector2(x-55.0*facing,World.FLOOR))
	ck(walk(m,x+55.0*facing,dt),"walk mandatory lane")
	physics(a,1.8,dt)
	ck(m.optional_ice_icicle().phase=="idle" and m.hp==m.max_hp,"ground route does not trigger")
	var room:Dictionary
	for c in m.world.chunks(2):
		if c.id==Icicle.ROOM: room=c
	var rail_x:float=m.world._at(room.origin,133,room.mirrored)
	# Only the travel to the chosen room is fast-forwarded. Ascend and walk
	# along the actual optional catwalk with ordinary player's inputs.
	pose(m,Vector2(rail_x,World.FLOOR))
	m.jump_or_climb();physics(a,.8,dt)
	ck(m.grounded and absf(m.p.y-y)<.1,"normal ladder reaches ledge without a special item")
	ck(walk(m,x,dt) and m.optional_ice_icicle().phase=="warn","feet on the ledge arm the shard")
	var started:Dictionary=m.optional_ice_icicle()
	a.open_overlay("pause");physics(a,1.0,dt)
	ck(m.optional_ice_icicle()==started,"warning pauses with the actual arena")
	a.overlay=""
	while m.optional_ice_icicle().phase=="warn" and m.optional_ice_icicle().age+dt<Icicle.WARNING:
		a._physics_process(dt)
	ck(m.hp==m.max_hp and m.optional_ice_icicle().tip_y==s.anchor_y,"full warning before damage or drop")
	a._physics_process(dt)
	ck(m.optional_ice_icicle().phase=="fall","animation starts falling")
	var now:Dictionary=m.optional_ice_icicle()
	a.open_overlay("pause");physics(a,.8,dt)
	ck(m.optional_ice_icicle()==now and m.hp==m.max_hp,"actual fall pauses without damage")
	a.overlay=""
	var hits:=0;var cues:={}
	var on_cue:=func(key:String): cues[key]=int(cues.get(key,0))+1
	m.audio_cue.connect(on_cue)
	for k in ceili((Icicle.DROP_TIME+.2)/dt):
		var before:float=m.hp
		a._physics_process(dt)
		if m.hp<before-.1:
			hits+=1
			var state:Dictionary=m.optional_ice_icicle()
			ck(state.phase=="fall" and state.tip_y>=m.p.y-Run.PLAYER_HEIGHT-.05,"actual visible tip inside body")
			ck(absf(before-m.hp-Icicle.DAMAGE)<.2 and absf(m.immunity-.34)<.01,"one 30 HP hit with protection frames")
	ck(hits==1 and cues.get("drop",0)==1 and cues.get("hurt",0)==1,"one plane contact and shatter, not a lingering hazard")
	m.audio_cue.disconnect(on_cue)
	ck(m.optional_ice_icicle().phase=="spent" and m.slow==0.0,"spent shards neither hit nor slow")
	ck(m.shop.gold==gold and m.xp==xp and m.rng.state==rng_before,"no payouts or combat draws")
	physics(a,.6,dt)
	var spent:Dictionary=m.optional_ice_icicle()
	m.stage=1;m.enter_stage();ck(m.optional_ice_icicle().is_empty(),"no stale view in other stages")
	m.stage=2;m.enter_stage();m.foes.clear()
	pose(m,Vector2(x,y));physics(a,.7,dt)
	ck(m.optional_ice_icicle()==spent,"spent persists without replay across stage re-entry")

func dodge_and_edges(a,seed:int,hero:int,dt:float)->void:
	# Restart for each dodge so neither a pre-spent shard nor immunity masks a hit.
	ctx="dodge/edge hero %d"%hero
	for side in [-1,1]:
		var m=battle(a,hero,seed)
		var s:Dictionary=m.optional_ice_icicle()
		pose(m,Vector2(s.x,s.impact_y))
		a._physics_process(dt)
		ck(m.optional_ice_icicle().phase=="warn","new run genuinely rearms")
		ck(walk(m,s.x+side*54.0,dt),"ordinary walk away in both directions")
		physics(a,1.6,dt)
		ck(m.hp==m.max_hp and m.optional_ice_icicle().phase=="spent","walk dodge avoids hit")
		for off in [24.9,25.1]:
			m=battle(a,hero,seed);s=m.optional_ice_icicle()
			pose(m,Vector2(s.x+side*off,s.impact_y))
			var minimum_hp:float=m.max_hp
			for i in ceili(1.8/dt):
				a._physics_process(dt);minimum_hp=minf(minimum_hp,m.hp)
			ck((minimum_hp<m.max_hp)==(off<25.0),"damage matches painted band to .1 px either side")
	var m=battle(a,hero,seed)
	var s:Dictionary=m.optional_ice_icicle()
	pose(m,Vector2(s.x,s.impact_y));m.guard_scale=.4;m.guard_left=4.0
	var replies:=[]
	var report:=func(key:String):
		if key=="hurt": replies.append(m.effects.back().amount)
	m.audio_cue.connect(report)
	physics(a,2.0,dt)
	m.audio_cue.disconnect(report)
	ck(replies==[18],"established defense reduces 30 to 18")
	m=battle(a,hero,seed);s=m.optional_ice_icicle()
	pose(m,Vector2(s.x,s.impact_y));m.immunity=1.28
	physics(a,2.0,dt)
	ck(m.hp==m.max_hp and m.optional_ice_icicle().phase=="spent","immunity consumes contact without a delayed hit")

func sweep_check()->void:
	ctx="swept shard"
	var shard:=Icicle.new()
	shard._layout={"x":0.0,"anchor_y":0.0,"impact_y":100.0,"ceiling_y":-38.0}
	var t:=Icicle.DROP_TIME
	ck(shard._touches_fall(Vector2(50,85),Vector2(-30,85),0,t,13,35),"fast traversal overlapping late fall hits")
	ck(not shard._touches_fall(Vector2(105,20),Vector2(0,20),0,t,13,35),"crosses lane only after tip already passed")
	ck(not shard._touches_fall(Vector2(26,80),Vector2(26,80),0,t,25,55),"out of range throughout")
	ck(not shard._touches_fall(Vector2(0,200),Vector2(0,200),0,t,25,55),"cannot hit through impact floor")

func probe()->void:
	inspect_layout()
	if mirrors.min()<0: quit(1);return
	var a=Arena.instantiate();root.add_child(a)
	a.set_physics_process(false);a.set_process(false)
	a.soundscape.set_muted(true)
	for mirror in 2:
		for hero in 3:
			for dt in [1.0/30,1.0/60,1.0/120]: live(a,hero,mirror,dt)
			dodge_and_edges(a,mirrors[mirror],hero,1.0/60)
	sweep_check()
	a.queue_free()
	await process_frame
	await process_frame
	print("Optional icicle: %d checks, %d failures."%[checks,failures])
	quit(1 if failures else 0)
