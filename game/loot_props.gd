extends RefCounted
## Optional run-local scenery. None of these become a standing surface or gate.
const SecretCache := preload("res://game/secret_cache.gd")
const CHEST := "chest"
const CRATE := "crate"
const BARREL := "barrel"
const SIZES := {CHEST:Vector2(45,34), CRATE:Vector2(37,39), BARREL:Vector2(37,46)}
const OPEN_REACH := 65.0
const OPEN_HEIGHT := 38.0
const FUSE := .85
const BLAST := 92.0
const BLAST_FOE := 200.0
const BLAST_HERO := 250.0
const GEOMETRY_REACH := 112.0
const LEVER_REACH := 56.0
const LEVER_LEVEL := 9.0
const KEY_PICKUP := "key_pickup"
const KEY_STAGE := 3
const KEY_REACH := 56.0
const KEY_LEVEL := 9.0
# Grounded patch immediately left of the painted refuge's flagpole.
const KEY_X := 1486.0

var per_stage: Dictionary = {}
var objects: Array[Dictionary] = []

static func plan(world,stage: int,s: Dictionary) -> Array[Dictionary]:
	var random := RandomNumberGenerator.new()
	# Do not perturb room order, enemy generation or combat randomness.
	random.seed=hash([world.run_seed,stage,"loot-props-v1"])
	var result: Array[Dictionary]=[]
	if stage==3:
		var pier: Rect2=world.NightRoute.PIERS[1]
		_add(result,CHEST,pier.get_center().x,pier.position.y,random.randi_range(13,17),2)
	var sites: Array[float]=[]
	for room in s.chunks:
		if room.id in ["short_gap","wood_cabin"]: continue
		if stage==3 and room.id in ["ruined_aqueduct","abandoned_camp"]: continue
		for offset in range(40,710,24): sites.append(float(room.origin)+offset)
	if stage==0: sites.append_array([448.0,648.0,784.0,1008.0])
	if stage==3:
		# The draw-only props are not in World.props(); use verified clear lanes
		# around the authored room interiors, then the third seeded room.
		sites.append_array([1049.0,1065.0,1810.0,1870.0])
	# Private deterministic Fisher–Yates. Array.shuffle would consume global RNG.
	for i in range(sites.size()-1,0,-1):
		var j:=random.randi_range(0,i)
		var x:=sites[i]; sites[i]=sites[j]; sites[j]=x
	var safety_end: float=float(s.gate_x)-175.0
	if stage>0:
		for e: Array in s.enemies:
			if int(e[0]) in [world.CAVE_BOSS_SPECIES,world.ICE_BOSS_SPECIES,world.NIGHT_BOSS_SPECIES]:
				safety_end=minf(safety_end,float(e[1])-(510.0 if stage==3 else 380.0))
	var kinds: Array=[CRATE,BARREL] if stage==3 else [CHEST,CRATE,BARREL]
	var tier:=1 if stage==2 else 0
	for kind in kinds:
		for x: float in sites:
			if x<368.0 or x>safety_end: continue
			var y: float=world.floor_y_at(stage,x)
			if not _clear(world,stage,s,result,kind,x,y): continue
			var reward := 0 if kind==BARREL else (random.randi_range(7+3*tier,11+3*tier) if kind==CHEST else random.randi_range(2,4))
			_add(result,kind,x,y,reward,tier if kind==CHEST else 0)
			break
	if s.has("cabin"):
		for dx in [-130,78,129]:
			_add(result,CRATE,s.cabin+dx,world.FLOOR,3,0)
			result.back().indoor=true
	if s.has("short_gap"):
		var foot:Vector2=s.short_gap.reward_foot()
		_add(result,CHEST,foot.x,foot.y,12,0)
		# This prize belongs to the bridge, not later ordinary-loot dressing.
		result.back().bridge_prize=true
	if stage==1: _attach_mine_cache(world,s,result)
	if stage==KEY_STAGE: _attach_night_key(world,s,result)
	for obj in result:
		if obj.kind==BARREL: continue
		var roll:=posmod(hash([world.run_seed,stage,obj.id,"potion"]),100)
		if roll<(40 if obj.kind==CHEST else 22):
			obj.potion="health_potion" if roll%2==0 else "mana_potion"
	return result

static func _attach_mine_cache(world,s:Dictionary,result:Array[Dictionary]) -> void:
	# Reuse the already rolled chest and its payout; this room never creates
	# a second chest or advances the placement/reward RNG.
	for room:Dictionary in s.chunks:
		if room.id!=world.OptionalRoutes.MINE.id: continue
		for obj in result:
			if obj.kind!=CHEST or obj.get("bridge_prize",false): continue
			obj.foot=_room_foot(world,room,world.OptionalRoutes.MINE_CACHE)
			obj.cache={"lever":_room_foot(world,room,world.OptionalRoutes.MINE_LEVER),"opened_at":-1.0}
			return

static func _attach_night_key(world,s:Dictionary,result:Array[Dictionary]) -> void:
	# A private seed decision after the standard placement and every payout
	# roll. The key is metadata on the existing epic chest, not another chest,
	# a shop slot, or a new candidate site for crates/barrels.
	if posmod(hash([world.run_seed,KEY_STAGE,"night-refuge-key-v1"]),3)!=0: return
	var deck:Rect2=world.NightRoute.REFUGE_TOP
	if not deck in s.scaffolds: return
	var foot:=Vector2(KEY_X,deck.position.y)
	var bounds:=Rect2(foot-Vector2(23.0,28.0),Vector2(46,28))
	if bounds.position.x<deck.position.x or bounds.end.x>deck.end.x: return
	for obstacle:Rect2 in s.rocks+s.scaffolds+s.ladders:
		if bounds.intersects(obstacle): return
	for prop:Dictionary in s.props:
		if bounds.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)): return
	for loot:Dictionary in result:
		var size:Vector2=SIZES[loot.kind]
		if bounds.intersects(Rect2(loot.foot-Vector2(size.x*.5,size.y),size)): return
	for obj:Dictionary in result:
		if obj.kind!=CHEST or obj.tier!=2: continue
		obj.key_cache={"foot":foot,"picked_at":-1.0,"used_at":-1.0}
		return

static func _room_foot(world,room:Dictionary,local:Vector2) -> Vector2:
	return Vector2(float(room.origin)+(world.MODULE_WIDTH-local.x if room.mirrored else local.x),world.FLOOR-local.y)

static func _add(into: Array[Dictionary],kind: String,x: float,y: float,gold: int,tier: int) -> void:
	into.append({"id":into.size(),"kind":kind,"foot":Vector2(x,y),"gold":gold,"tier":tier,"state":"ready","fuse":0.0,"motion_at":-1.0})

static func _clear(world,stage:int,s:Dictionary,result:Array[Dictionary],kind:String,x:float,y:float) -> bool:
	var size:Vector2=SIZES[kind]
	var half:=size.x*.5
	# A wide level patch keeps the apparent feet flush against the visible ground.
	for dx in [-half,half]:
		if absf(float(world.floor_y_at(stage,x+dx))-y)>2.0: return false
	var bounds:=Rect2(x-half-12,y-size.y-8,size.x+24,size.y+6)
	for rect: Rect2 in s.rocks+s.scaffolds+s.ladders:
		if bounds.intersects(rect): return false
	for enemy: Array in s.enemies:
		if absf(x-float(enemy[1]))<half+55.0 and absf(y-float(enemy[2]))<67.0: return false
	for prop: Dictionary in s.props:
		if bounds.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)): return false
	for other in result:
		if absf(x-float(other.foot.x))<GEOMETRY_REACH: return false
	return true

func reset() -> void:
	per_stage.clear()
	objects=[]

func enter(stage:int,spec: Array[Dictionary]) -> void:
	if not per_stage.has(stage): per_stage[stage]=spec.duplicate(true)
	objects=per_stage[stage]

static func middle(obj:Dictionary) -> Vector2:
	return obj.foot-Vector2(0,float(SIZES[obj.kind].y)*.55)

# The two optional rooms use independent state, but every interaction and
# debug target reads the same availability rule. No hidden or locked prize
# can be paid by taking another combat path.
static func room_reward_available(r,obj:Dictionary)->bool:
	return not obj.get("room_hidden",false) and (not obj.get("timed_room",false) or r.timed_room.goal_reached())

func _nearby_chest(r) -> Dictionary:
	if r.state!="combat" or r.night_controls_locked(): return {}
	var chosen: Dictionary={}
	var nearest:=INF
	for obj in objects:
		if obj.kind!=CHEST or obj.state!="ready" or SecretCache.hidden(obj) or not room_reward_available(r,obj): continue
		if obj.has("key_cache") and not _key_contact(r,obj.foot,OPEN_REACH): continue
		var delta:Vector2=obj.foot-r.p
		var sq:=delta.length_squared()
		if absf(delta.x)>OPEN_REACH or absf(delta.y)>OPEN_HEIGHT or sq>=nearest: continue
		if not r.clear_line(r.p-Vector2(0,30),middle(obj)): continue
		nearest=sq; chosen=obj
	return chosen

static func locked(obj:Dictionary) -> bool:
	return obj.get("room_hidden",false) or SecretCache.hidden(obj) or (obj.has("cache") and float(obj.cache.opened_at)<0.0) or (
		obj.has("key_cache") and float(obj.key_cache.picked_at)<0.0)

func nearby_chest(r) -> Dictionary:
	var obj:=_nearby_chest(r)
	return {} if locked(obj) else obj

func near_locked_chest(r) -> bool:
	return locked(_nearby_chest(r))

func _nearby_lever(r) -> Dictionary:
	if r.state!="combat" or r.night_controls_locked() or not r.grounded or r.climbing: return {}
	for obj in objects:
		if not obj.has("cache") or float(obj.cache.opened_at)>=0.0: continue
		var lever:Vector2=obj.cache.lever
		var delta:Vector2=lever-r.p
		if absf(delta.x)>LEVER_REACH or absf(delta.y)>LEVER_LEVEL: continue
		if r.clear_line(r.p-Vector2(0,30),lever-Vector2(0,20)): return obj
	return {}

func _key_contact(r,site:Vector2,reach:float) -> bool:
	if r.stage!=KEY_STAGE or r.state!="combat" or r.hp<=0.0 or r.night_controls_locked(): return false
	if not r.grounded or r.climbing or r.dropping_through or r.gear_dash_active(): return false
	var delta:Vector2=site-r.p
	return absf(delta.x)<=reach and absf(delta.y)<=KEY_LEVEL and r.clear_line(r.p-Vector2(0,30),site-Vector2(0,18))

func _key_chest() -> Dictionary:
	for obj:Dictionary in objects:
		if obj.kind==CHEST and obj.has("key_cache"): return obj
	return {}

func _nearby_key(r) -> Dictionary:
	if r.stage!=KEY_STAGE: return {}
	var obj:=_key_chest()
	if obj.is_empty() or obj.state!="ready" or float(obj.key_cache.picked_at)>=0.0: return {}
	return obj if _key_contact(r,obj.key_cache.foot,KEY_REACH) else {}

func key_cache_snapshot(r) -> Dictionary:
	if r.stage!=KEY_STAGE: return {}
	var obj:=_key_chest()
	if obj.is_empty(): return {}
	var meta:Dictionary=obj.key_cache
	var waiting:bool=float(meta.picked_at)<0.0
	var spent:bool=float(meta.used_at)>=0.0
	return {"foot":meta.foot,"chest_foot":obj.foot,
		"phase":"spent" if spent else ("waiting" if waiting else "carrying"),
		"picked_at":meta.picked_at,"used_at":meta.used_at,
		"near_key":waiting and _key_contact(r,meta.foot,KEY_REACH),
		"near_chest":not spent and _nearby_chest(r)==obj}

func _nearby_secret(r)->Dictionary:
	for obj:Dictionary in objects:
		if SecretCache.nearby(r,obj): return obj
	return {}

func interaction(r) -> String:
	if not _nearby_lever(r).is_empty(): return "lever"
	if not _nearby_key(r).is_empty(): return KEY_PICKUP
	if not _nearby_secret(r).is_empty(): return SecretCache.ACTION
	return "chest" if not nearby_chest(r).is_empty() else ""

func interact(r) -> bool:
	var obj:=_nearby_lever(r)
	if not obj.is_empty():
		obj.cache.opened_at=r.elapsed
		r.audio_cue.emit("rung")
		return true
	obj=_nearby_key(r)
	if not obj.is_empty():
		obj.key_cache.picked_at=r.elapsed
		r.audio_cue.emit("tap")
		return true
	obj=_nearby_secret(r)
	if not obj.is_empty(): return SecretCache.reveal(r,obj)
	return open_nearby(r)

func open_nearby(r) -> bool:
	var obj:=nearby_chest(r)
	if obj.is_empty(): return false
	obj.state="open"
	obj.motion_at=r.elapsed
	if obj.has("key_cache"): obj.key_cache.used_at=r.elapsed
	_pay(r,obj)
	return true

func _pay(r,obj:Dictionary) -> void:
	if obj.has("potion"): obj.potion_ready=true
	var before: int=r.shop.gold
	r.reward(obj.gold)
	var got: int=r.shop.gold-before
	if got<=0: return
	r.effects.append({"pos":middle(obj)-Vector2(0,20),"kind":"loot_gold","life":.76,"amount":got})
	r.audio_cue.emit("coin")

func _hit(r,obj:Dictionary) -> void:
	if obj.kind==BARREL:
		obj.state="live"
		obj.fuse=FUSE
	else:
		obj.state="spent"
		obj.motion_at=r.elapsed
		_pay(r,obj)

func melee(r,origin:Vector2,facing:int,behind:float,reach:float,height:float) -> void:
	for obj in objects:
		if obj.state!="ready" or obj.kind==CHEST or not room_reward_available(r,obj): continue
		if obj.get("indoor",false) and r.cabin_reveal()<.5: continue
		var center:=middle(obj)
		var delta:=center-origin
		var forward:=delta.x*facing
		if forward>=-behind and forward<=reach and absf(delta.y)<=height and r.clear_line(origin,center): _hit(r,obj)

static func projectile_target(obj:Dictionary)->Rect2:
	var size:Vector2=SIZES[obj.kind]
	var foot:Vector2=obj.foot
	return Rect2(foot-Vector2(size.x*.5,size.y),size).grow(2.0)

func arrow(r,a:Vector2,b:Vector2,limit:float) -> bool:
	var selected: Dictionary={}
	var first:=limit
	var run:=b-a
	for obj in objects:
		if obj.state!="ready" or obj.kind==CHEST or not room_reward_available(r,obj): continue
		if obj.get("indoor",false) and r.cabin_reveal()<.5: continue
		var t:=_segment_rect(a,run,projectile_target(obj))
		if t>=first or not r.clear_line(a,a+run*t): continue
		selected=obj; first=t
	if selected.is_empty(): return false
	_hit(r,selected)
	return true

static func _segment_rect(start:Vector2,delta:Vector2,rect:Rect2) -> float:
	var near:=0.0
	var far:=1.0
	for i in range(2):
		if absf(delta[i])<.00001:
			if start[i]<rect.position[i] or start[i]>rect.end[i]: return INF
			continue
		var t:=(rect.position[i]-start[i])/delta[i]
		var u:=(rect.end[i]-start[i])/delta[i]
		near=maxf(near,minf(t,u));far=minf(far,maxf(t,u))
		if near>far: return INF
	return near

func tick(r,dt:float) -> void:
	for obj in objects:
		if not obj.get("potion_ready",false): continue
		var delta:Vector2=obj.foot-r.p
		if absf(delta.x)<=56 and absf(delta.y)<=45 and r.clear_line(r.p-Vector2(0,25),obj.foot-Vector2(0,12)):
			if r.shop.grant_potion(obj.potion):
				obj.potion_ready=false
				r.effects.append({"pos":obj.foot-Vector2(0,35),"kind":"loot_potion","life":.76,"amount":1})
				r.audio_cue.emit("coin")
	# Batches share a simulation frame. A neighbor lit by this frame's blast
	# must get its entire warning, irrespective of placement order or delta.
	var expired:=false
	for obj in objects:
		if obj.state!="live": continue
		obj.fuse=maxf(0.0,float(obj.fuse)-dt)
		if obj.fuse<=.000001: expired=true
	if not expired: return
	var due: Array[Dictionary]=[]
	for obj in objects:
		if obj.state=="live" and obj.fuse<=.000001: due.append(obj)
	if due.size()>1:
		due.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return int(a.id)<int(b.id))
	for obj in due: _detonate(r,obj)

func _detonate(r,obj:Dictionary) -> void:
	obj.state="spent"
	obj.motion_at=r.elapsed
	var center:=middle(obj)
	for other in objects:
		if other.kind!=BARREL or other.state!="ready": continue
		var other_center:=middle(other)
		if other_center.distance_squared_to(center)<=BLAST*BLAST and r.clear_line(center,other_center):
			_hit(r,other)
	r.audio_cue.emit("night_slam")
	for e: Dictionary in r.foes:
		if e.hp<=0 or e.get("is_boss",false): continue
		var p: Vector2=r.foe_center(e)
		if p.distance_squared_to(center)<=BLAST*BLAST and r.clear_line(center,p): r.harm(e,BLAST_FOE,false,"loot_blast")
	var hero: Vector2=r.p-Vector2(0,30)
	if r.immunity<=0.0 and hero.distance_squared_to(center)<=BLAST*BLAST and r.clear_line(center,hero):
		var damage:float=r.hazard_damage(BLAST_HERO)
		r.hp=maxf(0.0,r.hp-damage)
		r.immunity=.34
		r.effects.append({"pos":r.p-Vector2(0,83),"kind":"hurt","life":.46,"amount":int(damage)})
		r.audio_cue.emit("hurt")
