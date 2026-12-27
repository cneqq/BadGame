extends RefCounted
## Ordinary enemies pick one target before preparing an attack. An ally ID
## remains locked through the cast; disappeared targets never become the hero.
const STATS=preload("res://game/stats.gd")
const KEY:="human_ally_target"
const SPECIES:=["creature_moth","creature_ram","creature_mole","creature_bird","creature_toad","marsh_fish","marsh_boar"]

static func id(e:Dictionary)->int:
	return int(e.get(KEY,0))

static func actor(r,which:int)->Dictionary:
	if which<=0 or r.hero!=STATS.HUMAN: return {}
	for a:Dictionary in r.human.allies.snapshot():
		if a.id==which and a.hp>0 and a.remaining>0: return a
	return {}

static func feet(r,e:Dictionary)->Vector2:
	if id(e)==0: return r.p
	var a:=actor(r,id(e))
	return a.get("foot",Vector2.INF)

static func point(r,e:Dictionary)->Vector2:
	if id(e)==0: return r.p-Vector2(0,30)
	var f:=feet(r,e)
	return f-Vector2(0,14) if f.is_finite() else Vector2.INF

static func facing(r,e:Dictionary)->int:
	if id(e)==0: return r.face
	return int(actor(r,id(e)).get("facing",1))

static func aimed(r,e:Dictionary,origin:Vector2,speed:float)->Vector2:
	return r.aimed_point(origin,speed) if id(e)==0 else point(r,e)

static func grounded(r,e:Dictionary)->bool:
	if id(e)==0: return r.grounded
	var a:=actor(r,id(e))
	return not a.is_empty() and not a.flying and a.hop.is_empty() and not a.ladder.has_area() and float(a.get("fall_speed",0.0))<=0.0

static func choose(r,e:Dictionary)->bool:
	if r.hero!=STATS.HUMAN or e.get("is_boss",false) or e.get("peaceful",false) or e.get("mirror",false) or e.get("sprite","") not in SPECIES:
		e.erase(KEY)
		return true
	var busy:bool=e.get("wind",0.0)>0.0 or e.get("charge_timer",0.0)>0.0 or e.get("surge",0.0)>0.0 or e.has("creep_cast")
	# Preserve the attack already announced to the hero, even when a summon
	# appears halfway through it. If an allied target vanishes, cancel it.
	if busy: return id(e)==0 or not actor(r,id(e)).is_empty()
	e.erase(KEY)
	if e.get("returning",false): return true
	var origin:Vector2=r.foe_center(e)
	var best:=origin.distance_to(r.p-Vector2(0,30))
	for a:Dictionary in r.human.allies.snapshot():
		if a.hp<=0 or a.remaining<=0: continue
		var goal:Vector2=a.foot-Vector2(0,14)
		var dist:=origin.distance_to(goal)
		if dist>=best or dist>float(e.range)+105 or absf(a.foot.x-e.home)>r.FOE_RETURN_TRIGGER: continue
		if not r.clear_line(origin,goal): continue
		best=dist
		e[KEY]=a.id
	return true

static func hit(r,e:Dictionary,target:Dictionary)->bool:
	var which:=id(target)
	if which==0:
		var old:float=r.hp
		r.take_hit(e)
		return r.hp<old
	if r.state!="combat" or actor(r,which).is_empty(): return false
	var dealt:float=r.EliteCreeps.outgoing(e,r.rng.randf_range(e.damage_min,e.damage_max))
	if r.difficulty==r.Challenge.HARD: dealt*=1.1
	return r.human.allies.receive_hit(which,dealt)

static func stamp(target:Dictionary,source:Dictionary)->void:
	if id(source)>0: target[KEY]=id(source)
