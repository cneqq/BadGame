extends RefCounted
## Slow idle movement within a verified segment of the original footing.
## No added RNG calls, paths, enemies, stat/attack changes or forced movement.
const Ride := preload("res://game/creep_ride.gd")
const MAX_ROAM := 136.0
const STEP := 8.0
const MIN_ROUTE := 52.0

static func assign(r)->void:
	for e in r.foes:
		if not Ride.ordinary(e) or e.home<550.0 or e.get("optional_spawn",false): continue
		var seed_value:=hash([r.world.run_seed,r.stage,e.combat_id,"idle-roam-v1"])
		if not e.get("peaceful",false) and posmod(seed_value,3)!=0: continue
		var floor:bool=absf(e.home_y-r.floor_y_at(e.home))<.08
		var support=r.foe_support(e)
		if not floor and support==null: continue
		var limits:=Vector2(e.home,e.home)
		for direction:float in [-1.0,1.0]:
			for distance in range(int(STEP),int(MAX_ROAM)+1,int(STEP)):
				var x:float=e.home+direction*distance
				if not _safe(r,e,x,support,floor): break
				if direction<0: limits.x=x
				else: limits.y=x
		if limits.y-limits.x<MIN_ROUTE: continue
		e.idle_roam={"limits":limits,"floor":floor,"support":support,"direction":1 if posmod(seed_value,2)==0 else -1,"rest":float(posmod(seed_value,9))*.1}

static func _safe(r,e:Dictionary,x:float,support,floor:bool)->bool:
	if x<40.0 or x>r.width()-40.0 or x<e.low or x>e.high: return false
	var gap=r.world.short_gap(r.stage)
	for path in [gap,r.world.crossing(r.stage)]:
		if path and x+22>=path.left and x-22<path.left+path.span(): return false
	var y:float=r.floor_y_at(x)
	if floor:
		if absf(y-e.home_y)>24.0 or absf(y-r.floor_y_at(x-STEP))>20.0 or absf(y-r.floor_y_at(x+STEP))>20.0: return false
	else:
		if x-18.0<support.position.x or x+18.0>support.end.x: return false
		y=support.position.y
	# Don't roam into a rock or find a way to jump over an obstruction.
	var foot_body:=Rect2(x-18.0,y-45.0,36.0,44.9)
	for rect:Rect2 in r.rocks():
		if foot_body.intersects(rect): return false
	return true

static func step_idle(r,e:Dictionary,dt:float)->bool:
	if not e.has("idle_roam"): return false
	var route:Dictionary=e.idle_roam
	var limits:Vector2=route.limits
	if e.x<limits.x-EPS or e.x>limits.y+EPS or e.falling or e.rooted>0.0 or e.has("creep_cast") or e.charge_timer>0.0 or e.wind>0.0: return false
	if route.floor:
		if absf(e.y-r.floor_y_at(e.x))>.08: return false
	elif route.support!=r.foe_support(e): return false
	if route.rest>0.0:
		route.rest=maxf(0.0,route.rest-dt)
		return true
	var dest:float=limits.y if route.direction>0 else limits.x
	if absf(dest-e.x)<1.0:
		route.direction=-route.direction
		route.rest=.55
		return true
	var old:float=e.x
	e.facing=int(signf(dest-old))
	r.foe_walk(e,dest,dt,.42,false)
	if absf(e.x-old)<.01:
		route.direction=-route.direction
		route.rest=.55
	return true

const EPS := .08
