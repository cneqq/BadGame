extends SceneTree
# Run the real touch controls from the normal stage entrance, and return
# from the camp roof to the old middle chest on the three existing piers.
const Run:=preload("res://game/run_model.gd")
const World:=preload("res://game/world.gd")
const Loot:=preload("res://game/loot_props.gd")
const Route:=preload("res://game/night_route.gd")
const Arena:=preload("res://game/arena.tscn")
var checks:=0
var failures:=0
var context:=""
var selected:Array[int]=[]
var unselected:=-1

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=24: push_error(context+" — "+what)

func epic(w:RefCounted)->Dictionary:
	for obj:Dictionary in w.loot_props(3):
		if obj.kind=="chest" and obj.tier==2: return obj
	return {}

func seeded()->void:
	var w:=World.new()
	var count:=0
	var chest_plane:Rect2=Route.PIERS[1]
	var refuge:Rect2=Route.REFUGE_TOP
	var key:=Vector2(Loot.KEY_X,refuge.position.y)
	var chosen_modes:Dictionary={}
	for seed_value in 512:
		context="seed %d"%seed_value
		w.generate(seed_value)
		var stage_rows:Array[Dictionary]=w.loot_props(3).duplicate(true)
		var e:=epic(w)
		var active:=e.has("key_cache")
		var boss:Array=w.enemies(3).back()
		ck(boss[0]==World.NIGHT_BOSS_SPECIES and boss[1]<w.gate_x(3),"boss and mandatory destination stay normal")
		ck(stage_rows.filter(func(o:Dictionary)->bool:return o.kind=="chest").size()==1,"one old epic chest, never a duplicate")
		ck(e.foot==Vector2(chest_plane.get_center().x,chest_plane.position.y) and e.gold>=13 and e.gold<=17,"the same epic reward on the same second pier")
		for stage in 3:
			ck(w.loot_props(stage).all(func(o:Dictionary)->bool:return not o.has("key_cache")),"no keys in other biomes")
		w.generate(seed_value)
		ck(w.loot_props(3)==stage_rows,"repeatable cache choice and original payout")
		if not active:
			if unselected<0: unselected=seed_value
			continue
		count+=1
		var mode:String=w.chunks(3)[2].id
		if not chosen_modes.has(mode):
			chosen_modes[mode]=true
			selected.append(seed_value)
		var meta:Dictionary=e.key_cache
		ck(meta.foot==key and meta.picked_at==-1.0 and meta.used_at==-1.0,"key starts at the same actual refuge lip")
		ck(w.scaffolds(3).has(refuge) and refuge.position.x<key.x-Run.PLAYER_HALF and refuge.end.x>key.x+Run.PLAYER_HALF,"the original upper approach supports the player")
		var standing:=Rect2(key-Vector2(36,Run.PLAYER_HEIGHT),Vector2(72,Run.PLAYER_HEIGHT))
		for solid:Rect2 in w.rocks(3)+w.scaffolds(3)+w.ladders(3):
			ck(not solid.intersects(standing),"safe head room at pickup")
	context="seeded coverage"
	var expected:Dictionary={}
	for room in World.NIGHT_ROOMS: expected[room.id]=true
	for room in World.ExtraRoutes.ROOMS[3]: expected[room.id]=true
	ck(count>=135 and count<=208 and chosen_modes==expected and selected.size()==expected.size() and unselected>=0,"one third and every original/new third-room variant")
	print("Night key: %d/512 seeds; %d examples %s, no-key seed %d."%[count,selected.size(),selected,unselected])

func touch(a,point:Vector2,pressed:bool,index:int=7)->void:
	var ev:=InputEventScreenTouch.new()
	ev.index=index
	ev.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
	ev.pressed=pressed
	root.push_input(ev,false)

func tap(a,point:Vector2,index:int=8)->void:
	touch(a,point,true,index)
	touch(a,point,false,index)

func f_key(a)->void:
	var ev:=InputEventKey.new()
	ev.physical_keycode=KEY_F
	ev.keycode=KEY_F
	ev.pressed=true
	a._input(ev)

func setup(a,hero:int,seed_value:int)->void:
	a.overlay=""
	a.held.clear()
	a.cam=0.0
	a.model.start(hero,seed_value)
	ck(a.model.loot.key_cache_snapshot(a.model).is_empty(),"none in the plains")
	a.model.stage=3
	a.model.enter_stage()
	# Keep the real geometry and touch path. Isolate this route from
	# combat, which is covered by the separate Night Plains encounters.
	a.model.foes.clear()
	ck(a.model.p==Vector2(130,World.FLOOR) and not a.model.gear_dash_active(),"standard start without travel gear")

func walk(a,to:float,dt:float)->bool:
	var m=a.model
	var direction:=signf(to-float(m.p.x))
	if direction==0.0: return true
	var control:Vector2=a.hud_control_rect("right" if direction>0 else "left").get_center()
	touch(a,control,true,7)
	for _i in ceili(11.0/dt):
		a._physics_process(dt)
		if direction*(to-float(m.p.x))<=0.0: break
	touch(a,control,false,7)
	return direction*(to-float(m.p.x))<=.02

func ticks(a,duration:float,dt:float)->void:
	for _i in ceili(duration/dt): a._physics_process(dt)

func jump(a)->void:
	tap(a,a.hud_control_rect("jump").get_center())

func climb_piers(a,dt:float)->bool:
	var m=a.model
	if not walk(a,848.0,dt): return false
	jump(a)
	ticks(a,.67,dt)
	if not m.grounded or absf(float(m.p.y)-Route.PIERS[2].position.y)>.07: return false
	if not walk(a,828.0,dt): return false
	jump(a)
	if not walk(a,706.0,dt): return false
	ticks(a,.64,dt)
	return m.grounded and absf(float(m.p.y)-Route.PIERS[1].position.y)<=.07

func inventory(m)->Array:
	return [m.shop.gold,m.shop.equipment.duplicate(),m.shop.consumables.duplicate(),m.xp,m.kills,m.rng.state]

func live_route(a,hero:int,seed_value:int,dt:float)->void:
	context="Night route for hero %d seed %d at %d Hz"%[hero,seed_value,roundi(1/dt)]
	setup(a,hero,seed_value)
	var m=a.model
	var spec:=epic(m.world)
	var baseline:=inventory(m)
	var s:Dictionary=m.loot.key_cache_snapshot(m)
	ck(s.phase=="waiting" and not s.near_key and not s.near_chest,"key and lock start out of reach")
	s.foot=Vector2.ZERO
	ck(m.loot.key_cache_snapshot(m).foot==spec.key_cache.foot,"snapshot cannot move the real key")
	# Show the locked chest before visiting the key. Both ascents are the
	# real mechanics: a vertical jump to pier III, then left to pier II.
	ck(climb_piers(a,dt),"existing piers support a return by ordinary jump")
	s=m.loot.key_cache_snapshot(m)
	ck(s.near_chest and m.loot.near_locked_chest(m),"the new locked hint appears only on reachable pier")
	ck(m.world_action().is_empty(),"locked chest never offers an interaction")
	f_key(a)
	tap(a,a.hud_action_rect("loot").get_center())
	ck(inventory(m)==baseline and m.loot.key_cache_snapshot(m).phase=="waiting","no payment from pre-key F or touch")
	# Go back right through the ravine, then directly up the old camp steps.
	ck(walk(a,1270.0,dt),"clear lower route toward the refuge")
	ck(not m.loot.key_cache_snapshot(m).near_key,"not in reach from the ground")
	ck(walk(a,Loot.KEY_X,dt),"normal movement walks the authored steps")
	ck(m.grounded and absf(float(m.p.y)-Route.REFUGE_TOP.position.y)<.06,"key on real roof, not decoration")
	ck(m.world_action()==Loot.KEY_PICKUP and m.loot.key_cache_snapshot(m).near_key,"physical action appears on the upper surface")
	m.night_stun_left=.4
	ck(not m.interact_world() and m.world_action()!=Loot.KEY_PICKUP,"stunned hero cannot pick up the key")
	m.night_stun_left=0.0
	# A touch/keyboard press in mid-air is intentionally not allowed.
	jump(a)
	ck(not m.interact_world() and m.world_action()!=Loot.KEY_PICKUP,"cannot pick key while airborne")
	ticks(a,.95,dt)
	if hero==1: f_key(a)
	else: tap(a,a.hud_action_rect("loot").get_center())
	s=m.loot.key_cache_snapshot(m)
	ck(s.phase=="carrying" and s.picked_at>=0.0 and s.used_at==-1.0 and not s.near_key,"first real action takes key and removes the pickup")
	ck(inventory(m)==baseline and not m.interact_world(),"key occupies no slot and provides no second use or payout")
	# The copied metadata survives opening and closing an actual pause.
	a.open_overlay("pause")
	ticks(a,.4,dt)
	ck(m.loot.key_cache_snapshot(m)==s,"pause preserves carrying phase")
	a.overlay=""
	ck(climb_piers(a,dt),"backtrack from refuge to the same chest")
	ck(m.world_action()=="chest" and m.loot.key_cache_snapshot(m).near_chest,"old chest becomes the only action")
	jump(a)
	ck(not m.interact_world() and m.world_action()!="chest","chest also needs a trusted floor contact")
	ticks(a,.95,dt)
	if hero==2: f_key(a)
	else: tap(a,a.hud_action_rect("loot").get_center())
	var done:Dictionary=m.loot.key_cache_snapshot(m)
	ck(done.phase=="spent" and done.used_at>=done.picked_at and not done.near_chest,"opening consumes the held key")
	ck(int(m.shop.gold)==int(baseline[0])+int(spec.gold) and inventory(m).slice(1)==baseline.slice(1),"the original payout happens once")
	f_key(a);tap(a,a.hud_action_rect("loot").get_center())
	ck(int(m.shop.gold)==int(baseline[0])+int(spec.gold),"no double payout via both controls")
	m.stage=0
	m.enter_stage()
	ck(m.loot.key_cache_snapshot(m).is_empty(),"spent key never appears on another stage")
	m.stage=3
	m.enter_stage()
	m.foes.clear()
	ck(climb_piers(a,dt),"the optional chest ledges still work after technical reentry")
	ck(m.loot.key_cache_snapshot(m)==done and not m.interact_world() and int(m.shop.gold)==int(baseline[0])+int(spec.gold),"technical reentry preserves spent state and payment")
	setup(a,hero,seed_value)
	ck(m.loot.key_cache_snapshot(m).phase=="waiting","new run genuinely resets puzzle")

func carrying_reentry(a)->void:
	context="key held on technical reentry"
	setup(a,0,selected[0])
	var m=a.model
	ck(walk(a,Loot.KEY_X,1.0/60.0),"the free camp approach doesn't require the chest")
	ck(m.interact_world(),"take key on the reachable ledge")
	var taken:Dictionary=m.loot.key_cache_snapshot(m)
	m.stage=2;m.enter_stage()
	ck(m.loot.key_cache_snapshot(m).is_empty(),"a carried key has no effect on a different stage")
	m.stage=3;m.enter_stage();m.foes.clear()
	ck(climb_piers(a,1.0/60.0),"return to the old original pier after reentry")
	var restored:Dictionary=m.loot.key_cache_snapshot(m)
	ck(restored.phase=="carrying" and restored.picked_at==taken.picked_at and restored.used_at==-1.0 and restored.near_chest and m.interact_world(),"take state persists until the existing chest is opened")

func ordinary(a)->void:
	context="ordinary epic chest outside key subset"
	setup(a,0,unselected)
	var m=a.model
	ck(m.loot.key_cache_snapshot(m).is_empty(),"other seeds never show key or lock")
	ck(climb_piers(a,1.0/60.0),"same unmodified route")
	var old:int=m.shop.gold
	f_key(a)
	ck(int(m.shop.gold)==old+int(epic(m.world).gold),"no-key seeds preserve ordinary epic chest behavior")

func exercise()->void:
	seeded()
	if selected.size()<4 or unselected<0: quit(1);return
	var a=Arena.instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true) # Avoid dummy mixer retaining one-shot resources on shutdown.
	a.set_physics_process(false)
	a.set_process(false)
	ordinary(a)
	for hero in 3:
		for i in selected.size():
			var dt:float=[1.0/30.0,1.0/60.0,1.0/120.0][i%3]
			live_route(a,hero,selected[i],dt)
	carrying_reentry(a)
	a.queue_free()
	await process_frame
	await process_frame
	print("Night keyed cache: %d checks, %d failures."%[checks,failures])
	quit(1 if failures else 0)
