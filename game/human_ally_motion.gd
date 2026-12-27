extends RefCounted
## A small, non-solid friendly body. Walk/hop on actual terrain or plank tops,
## climb only along real ladders, or steer flyers around solid geometry.
## All points are feet; the collision core is deliberately independent of art.
## Tuning of the core/routing limits below is provisional.

const HALF := 9.0
const HEIGHT := 28.0
const STEP_HEIGHT := 14.0
const MAX_HOP_X := 100.0
const MAX_HOP_Y := 72.0
const MAX_DROP := 84.0
const EPS := 0.06
const PROBES := [Vector2(-HALF,-HEIGHT),Vector2(HALF,-HEIGHT),
	Vector2(-HALF,-.15),Vector2(HALF,-.15),Vector2(0,-HEIGHT*.5)]

static func center(foot: Vector2) -> Vector2:
	return foot-Vector2(0,HEIGHT*.5)

# Minimum across the feet on a slope, not the downhill edge.
static func floor_foot(r, x: float) -> float:
	return minf(float(r.floor_y_at(x)),minf(float(r.floor_y_at(x-HALF)),float(r.floor_y_at(x+HALF))))

static func body_clear(r, foot: Vector2, rung: Rect2=Rect2()) -> bool:
	if not foot.is_finite() or foot.x<HALF+1.0 or foot.x>r.width()-HALF-1.0 or foot.y<HEIGHT or foot.y>floor_foot(r,foot.x)+EPS:
		return false
	var body:=Rect2(foot.x-HALF,foot.y-HEIGHT,HALF*2,HEIGHT-EPS)
	for solid: Rect2 in r.combat_solids:
		if not body.intersects(solid): continue
		# A climb may cross its own one-way deck endpoints, as for the hero.
		# Never ignore rock or a plank away from those endpoints.
		if rung.has_area() and solid not in r.rocks() and rung.get_center().x>=solid.position.x and rung.get_center().x<=solid.end.x:
			if absf(solid.position.y-rung.position.y)<1.0 or absf(solid.position.y-rung.end.y)<1.0: continue
		return false
	return true

static func swept_clear(r, from: Vector2, to: Vector2, rung: Rect2=Rect2()) -> bool:
	var steps:=maxi(1,ceili(from.distance_to(to)/4.0))
	for i in range(steps+1):
		if not body_clear(r,from.lerp(to,float(i)/steps),rung): return false
	for offset: Vector2 in PROBES:
		# Endpoint decks have an explicit ladder exception. The terrain and
		# rock sweep still applies through those endpoints.
		if rung.has_area():
			if r.segment_limit(from+offset,to+offset,true)<.99999: return false
		elif r.segment_limit(from+offset,to+offset)<.99999: return false
	return true

static func _platform_foot(r,x:float,near_y:float,up:float,down:float) -> float:
	var options: Array[float]=[floor_foot(r,x)]
	for solid:Rect2 in r.combat_solids:
		if x>=solid.position.x+HALF-EPS and x<=solid.end.x-HALF+EPS:
			options.append(solid.position.y)
	var result:=INF
	for y:float in options:
		if y<near_y-up or y>near_y+down or not body_clear(r,Vector2(x,y)): continue
		if absf(y-near_y)<absf(result-near_y): result=y
	return result

static func spawn_position(r, flying:bool) -> Vector2:
	for distance in [45.0,66.0,24.0,88.0]:
		for side in [-r.face,r.face]:
			var x:float=r.p.x+distance*side
			if flying:
				var p:=Vector2(x,r.p.y-48.0)
				if body_clear(r,p) and r.clear_line(r.p-Vector2(0,35),center(p)): return p
			else:
				var y:=_platform_foot(r,x,r.p.y,18.0,38.0)
				var p:=Vector2(x,y)
				if is_finite(y) and r.clear_line(r.p-Vector2(0,35),center(p)): return p
	return Vector2.INF

static func _walk(r,a:Dictionary,x:float,distance:float) -> bool:
	var from:Vector2=a.foot
	var next_x:=move_toward(from.x,x,distance)
	if absf(next_x-from.x)<.001: return true
	var next_y:=_platform_foot(r,next_x,from.y,STEP_HEIGHT,STEP_HEIGHT)
	var to:=Vector2(next_x,next_y)
	if not is_finite(next_y) or not swept_clear(r,from,to): return false
	a.foot=to
	return true

static func _ladder_for(r,a:Dictionary,goal:Vector2) -> Rect2:
	var best:=Rect2()
	var cost:=INF
	var from:Vector2=a.foot
	for rung:Rect2 in r.ladders():
		var x:=rung.get_center().x
		var up:=goal.y<from.y-HEIGHT
		var entry:=rung.end.y if up else rung.position.y
		var exit:=rung.position.y if up else rung.end.y
		if absf(exit-goal.y)>=absf(entry-goal.y) or absf(x-from.x)>400.0: continue
		var y:=_platform_foot(r,x,from.y,STEP_HEIGHT,STEP_HEIGHT)
		if not is_finite(y) or absf(y-entry)>STEP_HEIGHT: continue
		var score:=absf(x-from.x)+absf(x-goal.x)*.35
		if score<cost:
			cost=score
			best=rung
	return best

static func _advance_ladder(r,a:Dictionary,distance:float) -> bool:
	var rung:Rect2=a.ladder
	if not rung.has_area() or rung not in r.ladders():
		a.ladder=Rect2()
		return false
	var from:Vector2=a.foot
	var to:=Vector2(rung.get_center().x,move_toward(from.y,float(a.ladder_exit),distance))
	if not swept_clear(r,from,to,rung):
		a.ladder=Rect2()
		return false
	a.foot=to
	if absf(to.y-float(a.ladder_exit))<EPS: a.ladder=Rect2()
	return true

static func _hop_point(from:Vector2,to:Vector2,t:float,arc:float)->Vector2:
	# Rise before horizontal travel near a rock; ordinary linear X plus a
	# parabola would run the body into the rock while still near the ground.
	var x_progress:=smoothstep(.25,.75,t)
	return from.lerp(to,x_progress)-Vector2(0,4.0*t*(1.0-t)*arc)

static func _start_hop(r,a:Dictionary,goal:Vector2) -> bool:
	var from:Vector2=a.foot
	var dir:=signf(goal.x-from.x)
	if dir==0.0: return false
	for dx in [MAX_HOP_X,75.0,50.0]:
		if absf(goal.x-from.x)<dx: dx=maxf(24.0,absf(goal.x-from.x))
		var x:float=from.x+dir*dx
		var y:=_platform_foot(r,x,from.y,MAX_HOP_Y,MAX_DROP)
		if not is_finite(y): continue
		var to:=Vector2(x,y)
		var arc:=maxf(67.0,(from.y-to.y)*.65+44.0)
		var prev:=from
		var clear:=true
		for i in range(1,25):
			var p:=_hop_point(from,to,float(i)/24.0,arc)
			if not swept_clear(r,prev,p):
				clear=false
				break
			prev=p
		if clear:
			a.hop={"from":from,"to":to,"arc":arc,"t":0.0,"duration":maxf(.40,dx/maxf(1.0,float(a.speed)))}
			return true
	return false

static func _advance_hop(r,a:Dictionary,dt:float) -> bool:
	var hop:Dictionary=a.hop
	var t:=minf(1.0,float(hop.t)+dt/float(hop.duration))
	var to:=_hop_point(hop.from,hop.to,t,hop.arc)
	if not swept_clear(r,a.foot,to):
		# Geometry changed during a jump. Expire this isolated ally rather
		# than tunnel through it or teleport to a guessed surface.
		a.hp=0.0
		a.hop={}
		return false
	a.foot=to
	hop.t=t
	if t>=1.0: a.hop={}
	return true

static func _fly(r,a:Dictionary,goal:Vector2,distance:float,detour:bool) -> bool:
	var from:Vector2=a.foot
	var to:=from.move_toward(goal,distance)
	if swept_clear(r,from,to):
		a.foot=to
		return true
	if not detour: return false
	# Persist a visible outside corner while routing around a wall/deck.
	# Every movement remains individually swept; unreachable paths wait.
	var waypoint:Vector2=a.get("waypoint",Vector2.INF)
	if waypoint.is_finite() and from.distance_to(waypoint)>2.0:
		to=from.move_toward(waypoint,distance)
		if swept_clear(r,from,to):
			a.foot=to
			return true
	a.waypoint=Vector2.INF
	var best:=INF
	for solid:Rect2 in r.combat_solids:
		if solid.get_center().distance_to(from)>320.0: continue
		for corner in [Vector2(solid.position.x-HALF-4,solid.position.y-4),
			Vector2(solid.end.x+HALF+4,solid.position.y-4),
			Vector2(solid.position.x-HALF-4,solid.end.y+HEIGHT+4),
			Vector2(solid.end.x+HALF+4,solid.end.y+HEIGHT+4)]:
			if from.distance_to(corner)<4.0 or not swept_clear(r,from,corner): continue
			var score:float=from.distance_to(corner)+corner.distance_to(goal)
			if score<best:
				best=score
				a.waypoint=corner
	if a.waypoint.is_finite():
		a.foot=from.move_toward(a.waypoint,distance)
		return true
	# Terrain slopes: try rising beside the obstruction before going across.
	var delta:=goal-from
	for offset in [Vector2(signf(delta.x),-1),Vector2.UP,Vector2(signf(delta.x),1),Vector2.DOWN]:
		to=from+offset.normalized()*distance
		if swept_clear(r,from,to):
			a.foot=to
			return true
	return false

static func advancing(a:Dictionary)->bool:
	return not a.hop.is_empty() or a.ladder.has_area()

static func move(r,a:Dictionary,goal:Vector2,dt:float,speed_factor:=1.0,nav:=true) -> bool:
	var distance:=float(a.speed)*speed_factor*dt
	if a.flying: return _fly(r,a,goal,distance,nav)
	if not a.hop.is_empty(): return _advance_hop(r,a,dt)
	if a.ladder.has_area(): return _advance_ladder(r,a,distance)
	var from:Vector2=a.foot
	if not body_clear(r,from): a.hp=0.0; return false
	var support:=_platform_foot(r,from.x,from.y,EPS,EPS)
	if not is_finite(support):
		# A temporary deck disappeared. Fall a short, checked distance if
		# another support is present; otherwise the summon expires.
		var lower:=_platform_foot(r,from.x,from.y,EPS,MAX_DROP)
		if not is_finite(lower): a.hp=0.0; return false
		var fall_speed:=minf(420.0,float(a.get("fall_speed",0.0))+1040.0*dt)
		var landing:=Vector2(from.x,move_toward(from.y,lower,fall_speed*dt))
		if not swept_clear(r,from,landing): a.hp=0.0; return false
		a.foot=landing
		a.fall_speed=fall_speed if landing.y<lower-EPS else 0.0
		return true
	a.fall_speed=0.0
	var x:=goal.x
	if nav and absf(goal.y-from.y)>HEIGHT:
		var rung:=_ladder_for(r,a,goal)
		if rung.has_area():
			x=rung.get_center().x
			if absf(x-from.x)<3.0:
				a.ladder=rung
				a.ladder_exit=rung.position.y if goal.y<from.y else rung.end.y
				return _advance_ladder(r,a,distance)
	if _walk(r,a,x,distance): return true
	return nav and _start_hop(r,a,goal)
