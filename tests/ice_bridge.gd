extends SceneTree

const Arena := preload("res://game/arena.tscn")
const World := preload("res://game/world.gd")
const Run := preload("res://game/run_model.gd")
const Bridge := preload("res://game/ice_bridge.gd")
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
var checks:=0
var fails:=0
var context:=""
var samples:Array[int]=[-1,-1]

func _initialize()->void: call_deferred("probe")

func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		fails+=1
		if fails<=20: push_error("%s: %s"%[context,label])

func probe_layout()->void:
	var w:=World.new()
	var choices:=0
	for seed in 512:
		context="seed %d"%seed
		# Baseline assembled with the same deterministic world stream but no
		# optional branch installed; compare real loot plan and stage data.
		w.generate(seed)
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([seed,2,"badgame-map-v3"])
		var base:Dictionary=w._make_ice_stage(rng)
		base.loot=World.LootProps.plan(w,2,base)
		var paired:Dictionary=w._stages[2]
		for k in ["rocks","enemies","chunks","lights","width","gate_x","loot"]:
			ck(base[k]==paired[k],"unchanged "+k)
		var variant:=w.ice_bridge_layout(2)
		var selected:bool=paired.chunks[1].id==Bridge.ROOM or paired.chunks[2].id==Bridge.ROOM
		ck(variant.is_empty()!=selected,"layout restricted to the middle room slots")
		for other in [0,1,3]: ck(w.ice_bridge_layout(other).is_empty(),"other stages not eligible")
		if not selected:
			ck(base.props==paired.props,"unselected dressing identical")
			ck(base.scaffolds==paired.scaffolds and base.ladders==paired.ladders,"unselected layout identical")
			continue
		choices+=1
		var mirror:=int(variant.mirrored)
		if samples[mirror]<0: samples[mirror]=seed
		var r:Rect2=variant.rect
		var lead:Rect2=variant.landing
		var sign_x:float=-1.0 if mirror else 1.0
		var center:=r.get_center().x
		var rung:Rect2=paired.ladders.back()
		ck(paired.scaffolds.slice(0,-1)==base.scaffolds and paired.scaffolds.back()==lead,"append only a permanent ledge")
		ck(paired.ladders.slice(0,-1)==base.ladders,"old rungs not shifted or replaced")
		ck(paired.props.slice(0,-2)==base.props,"all original dressing retained in the same order")
		for post:Dictionary in paired.props.slice(-2):
			ck(post.sprite=="prop_ice_support" and post.w==12.0 and absf(float(post.y)-rung.end.y)<.01
				and absf(float(post.y-post.h)-lead.position.y-7.0)<.01
				and float(post.x)>=lead.position.x+17.0 and float(post.x)<=lead.end.x-17.0,
				"both narrow supports attach to the underside and stand on the lower platform")
		ck(lead.has_point(rung.get_center()-Vector2(0,rung.size.y*.5)),"new rung leads to the stable ledge")
		ck(absf(rung.end.y-r.position.y-83.0)<.01,"continuous original lower route and short drop")
		ck(is_equal_approx(lead.end.x,r.position.x) if not mirror else is_equal_approx(lead.position.x,r.end.x),"landing and bridge meet without an invisible gap")
		var far_side:=Vector2(center+sign_x*(r.size.x*.5+1.0),r.position.y+.1)
		var lower_band:=Rect2(r.position.x-Run.PLAYER_HALF,rung.end.y-.1,r.size.x+Run.PLAYER_HALF*2.0,.2)
		ck(base.scaffolds.any(func(d:Rect2)->bool:return d.has_point(far_side)),"upper end seats into original deck")
		ck(base.scaffolds.any(func(d:Rect2)->bool:return absf(d.position.y-rung.end.y)<.01 and d.position.x<lower_band.position.x and d.end.x>lower_band.end.x),"full landing below with player-sized clearance")
		for dy in [0.,20.,40.]:
			ck(w.floor_y_at(2,center+dy*sign_x)==World.FLOOR,"mandatory floor remains open")
	context="coverage"
	ck(choices>=200 and choices<=310 and samples.min()>=0,"mixed seeds and both mirrors")
	print("Optional ice branch: %d/512 seeds; touch seeds %s."%[choices,samples])

func touch(a,point:Vector2,pressed:bool,index:int=0)->void:
	var ev:=InputEventScreenTouch.new()
	ev.index=index
	ev.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
	ev.pressed=pressed
	root.push_input(ev,false)

func tap(a,point:Vector2,index:int=0)->void:
	touch(a,point,true,index)
	touch(a,point,false,index)

func ticks(a,duration:float,dt:float)->void:
	for i in ceili(duration/dt): a._physics_process(dt)

func walk(a,to:float,dt:float,level:float=INF)->bool:
	var m=a.model
	var direction:=signf(to-float(m.p.x))
	if direction==0.0: return true
	var control:Vector2=a.hud_control_rect("right" if direction>0 else "left").get_center()
	touch(a,control,true,8)
	var on_level:=true
	for i in ceili(3.0/dt):
		a._physics_process(dt)
		if level!=INF and (absf(float(m.p.y)-level)>.06 or not m.grounded): on_level=false
		if direction*(to-float(m.p.x))<=0.0: break
	touch(a,control,false,8)
	return on_level and direction*(to-float(m.p.x))<=.02

func jump(a)->void: tap(a,a.hud_control_rect("jump").get_center(),9)

func enter_ice_through_ui(a,hero:int,seed:int)->void:
	a.menu()
	a.hero_unlocks.archer_unlocked=true
	a.hero_unlocks.butcher_unlocked=true
	tap(a,a.home_art.action_rect(0).get_center())
	tap(a,a.HERO_PICK[hero].get_center())
	var m=a.model
	ck(m.state=="combat" and m.stage==0 and m.hero==hero and a.overlay=="","Play and avatar go straight to the plains")
	m.prepare_run(hero,seed);m.begin_prepared_stage()
	for stage in 2:
		# Use production progression conditions; fast-forward the previous
		# combat and warp near the portal so movement below stays a real test.
		if stage==1:
			m.harm(m.foes.back(),10000.0)
			m.advance(1.0/60.0,0.0,false)
		m.foes.clear()
		m.p=Vector2(m.gate_x(),World.FLOOR)
		m.grounded=true
		tap(a,a.hud_action_rect("gate").get_center())
		ck(Draft.on_arena(a),"normal portal still opens the passive choice")
		tap(a,a.SHOP_START.get_center())
		ck(m.stage==stage+1 and m.state=="combat","shop leads to correct level")
	ck(m.foes.back().style=="archer_boss","ice boss still present and unchanged")
	ck(not m.gear_dash.active() and m.shop.bonus("speed")==0.0,"hero has no speed item/dash")

func probe_touch(a,hero:int,mirror:int,dt:float)->void:
	context="touch hero %d mirror %d"%[hero,mirror]
	enter_ice_through_ui(a,hero,samples[mirror])
	var m=a.model
	m.foes.clear() # no combat interruptions in this terrain exercise
	var untouched_gold:int=m.shop.gold
	var untouched_xp:int=m.xp
	var snapshot:Dictionary=m.optional_ice_bridge()
	ck(snapshot.phase=="idle" and snapshot.age==0.0 and is_equal_approx(snapshot.duration,Bridge.WARNING),"idle view owns a consistent warning duration")
	var r:Rect2=snapshot.rect
	var mid:=r.get_center().x
	var sign_x:float=-1.0 if mirror else 1.0
	var rail:Rect2=m.ladders().back()
	var lower_y:=rail.end.y
	var land_y:=r.position.y
	var ground_rung_x:=rail.get_center().x+sign_x*3.0
	var a0:=Vector2(mid,land_y-9.0)
	var b0:=Vector2(mid,land_y+30.0)
	snapshot.phase="broken"
	ck(m.optional_ice_bridge().phase=="idle","read-only view cannot mutate runtime")
	ck(r in m.scaffolds() and r in m.combat_solids and m.segment_limit(a0,b0)<1.0,"idle bridge physical for movement and projectiles")
	m.p=Vector2(ground_rung_x-sign_x*44.0,World.FLOOR)
	m.v=Vector2.ZERO
	m.grounded=true
	ck(walk(a,ground_rung_x,dt,World.FLOOR),"original low approach remains passable")
	jump(a)
	ck(m.climbing,"ordinary touch jump climbs original rung")
	ticks(a,.67,dt)
	ck(m.grounded and absf(float(m.p.y)-lower_y)<.05,"original rung still makes first landing")
	jump(a)
	ck(m.climbing,"separate touch jump takes new rung")
	ticks(a,.63,dt)
	ck(m.grounded and absf(float(m.p.y)-land_y)<.05 and m.optional_ice_bridge().phase=="idle","upper landing reached without triggering bridge")
	ck(walk(a,mid,dt,land_y),"walks naturally onto fragile plane")
	var crack:Dictionary=m.optional_ice_bridge()
	ck(crack.phase=="crack" and crack.age<.5 and r in m.scaffolds(),"stepping in starts a climbable, timed warning")
	var high_exit:=mid+sign_x*(r.size.x*.5+32.0)
	ck(walk(a,high_exit,dt,land_y) and m.optional_ice_bridge().phase=="crack","even slowest unbuffed hero can finish before fracture")
	# Return to the center just before expiry; guard that a pure fixture has
	# not advanced the timer. Present hurt/regeneration is not exercised.
	m.p=Vector2(mid,land_y)
	m.v=Vector2.ZERO
	m.grounded=true
	ck(m.can_drop(),"existing context down recognizes live bridge")
	var age:float=m.optional_ice_bridge().age
	ticks(a,maxf(.0,Bridge.WARNING-age-.04),dt)
	ck(m.optional_ice_bridge().phase=="crack" and m.grounded,"warning before deadline retains collision")
	ticks(a,.105,dt)
	ck(m.optional_ice_bridge().phase=="broken" and not m.grounded,"deadline collapses and hero starts falling")
	ck(r not in m.scaffolds() and r not in m.combat_solids and m.segment_limit(a0,b0)==1.0,"no invisible deck or projectile obstruction")
	ticks(a,.52,dt)
	ck(m.grounded and absf(float(m.p.y)-lower_y)<.05,"lands cleanly on existing lower route")
	ck(walk(a,mid+sign_x*34.0,dt,lower_y),"lower route remains passable after collapse")
	ck(m.shop.gold==untouched_gold and m.xp==untouched_xp and m.hp==m.max_hp,"branch gives neither payout nor forced fall damage")
	m.enter_stage()
	ck(m.optional_ice_bridge().phase=="broken" and r not in m.combat_solids,"technical re-entry does not restore an already broken deck")
	m.start(hero,samples[mirror])
	ck(m.optional_ice_bridge().is_empty(),"new run has no leaked state in first level")
	m.stage=2
	m.enter_stage()
	ck(m.optional_ice_bridge().phase=="idle" and r in m.combat_solids,"new run starts with intact bridge")
	m.foes.clear()
	m.p=Vector2(mid,lower_y)
	m.v=Vector2.ZERO
	m.grounded=true
	ticks(a,Bridge.WARNING+.2,dt)
	ck(m.optional_ice_bridge().phase=="idle" and m.grounded,"waiting directly underneath never triggers a fracture")

func probe_rooted_foe()->void:
	context="rooted creature / active lower lane"
	var m:=Run.new(true)
	m.start(0,samples[0])
	m.stage=2
	m.enter_stage()
	var creature:Dictionary={}
	for e:Dictionary in m.foes:
		if e.hover==0.0 and e.style!="archer_boss":
			creature=e
			break
	ck(not creature.is_empty(),"existing terrestrial enemy suitable for physics fixture")
	if creature.is_empty(): return
	m.foes=[creature]
	var r:Rect2=m.optional_ice_bridge().rect
	var mid:=r.get_center().x
	var lower_y:=r.position.y+Bridge.UPPER-Bridge.LOWER
	var dt:=1.0/60.0
	creature.x=mid
	creature.y=r.position.y
	creature.rooted=10.0
	creature.cooldown=10.0
	m.p=Vector2(mid,r.position.y)
	m.advance(dt,0.,false)
	ck(m.optional_ice_bridge().phase=="crack" and m.foe_support(creature)==r,"rooted creature supported on the active deck")
	m.p=Vector2(mid-34.0,lower_y)
	m.v=Vector2.ZERO
	m.grounded=true
	var stable:=true
	for n in 16:
		m.advance(dt,1.,false)
		if not m.grounded or absf(m.p.y-lower_y)>.06: stable=false
	ck(stable and m.p.x>mid+30.0 and m.optional_ice_bridge().phase=="crack","real gait underneath continues through active warning")
	for n in 43: m.advance(dt,0.,false)
	ck(m.optional_ice_bridge().phase=="broken" and creature.falling,"root does not leave a creature hovering after collapse")
	for n in 34: m.advance(dt,0.,false)
	ck(not creature.falling and absf(float(creature.y)-lower_y)<.06,"creature lands on preserved lower route")

func probe()->void:
	probe_layout()
	probe_rooted_foe()
	var a=Arena.instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	await process_frame
	for mirror in 2:
		for hero in 3:
			probe_touch(a,hero,mirror,1.0/120.0 if hero==1 else 1.0/60.0)
	a.queue_free()
	await process_frame
	print("Ice Bridge: %d checks, %d failures."%[checks,fails])
	quit(int(fails>0))
