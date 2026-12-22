extends RefCounted
## A moth dives along one committed line, then flies back without dealing damage.
## Keep its ground reference independent of its flying center; both previews and
## live sweeps use the same head/wing/foot clearance against real scenery.
const RISE:=46.0
const SKIN:=.002
# Run.foe_hover preserves 43 px under a deck. The moth center is 32.2 px
# above its rendered feet, leaving 10 px at the head in a low corridor.
const BODY:=[Vector2.ZERO,Vector2(0,-10),Vector2(0,32),Vector2(-12,0),Vector2(12,0)]

static func limit(r,a:Vector2,b:Vector2) -> float:
	var t:=1.0
	for offset:Vector2 in BODY:
		t=minf(t,r.segment_limit(a+offset,b+offset))
	return t

static func plan(r,e:Dictionary,spot:Vector2,goal:Vector2) -> Dictionary:
	var origin:Vector2=r.foe_center(e)
	var high:=origin-Vector2(0,RISE)
	var room:=limit(r,origin,high)
	var from:=origin.lerp(high,maxf(0.0,room-SKIN))
	var target:=Vector2(spot.x,minf(goal.y,spot.y-35.0*float(e.get("body_scale",1.0))))
	if target.y<from.y+12.0: return {}
	var open:=limit(r,from,target)
	# A solid can shorten the dive, but a blocked takeoff gets recovery.
	if from.distance_to(target)*open<8.0: return {}
	var at:=from.lerp(target,maxf(0.0,open-SKIN) if open<1.0 else 1.0)
	var terrain:bool=absf(e.y-r.floor_y_at(e.x))<=.08
	var feet:=Vector2(at.x,r.floor_y_at(at.x) if terrain else float(e.y))
	return {"from":from,"to":at,"origin":origin,"feet":feet,"rise":origin.y-from.y,
		"terrain":terrain,"station_y":float(e.y),"blocked":open<1.0}

static func fly(r,e:Dictionary,a:Dictionary,want:Vector2,dt:float) -> bool:
	var start:Vector2=a.dive_center
	var t:=limit(r,start,want)
	var at:=start.lerp(want,maxf(0.0,t-SKIN) if t<1.0 else 1.0)
	a.dive_center=at
	e.motion_vx=(at.x-float(e.x))/maxf(dt,.001)
	e.x=at.x
	e.y=r.floor_y_at(at.x) if a.route.terrain else a.route.station_y
	return t<1.0
