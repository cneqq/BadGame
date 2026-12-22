extends RefCounted
## Simulate and preview the same segmented arc. Only a descending hit onto an
## upper surface carries a damaging pool; a wall/underside just stops the spit.
const SEGMENTS:=12
const ARC:=32.0
const EPS:=0.00001
const DURATION:=0.43

static func _knot(origin:Vector2,target:Vector2,i:int)->Vector2:
	var u:=float(i)/SEGMENTS
	return origin.lerp(target,u)-Vector2(0,ARC*sin(PI*u))

static func trace(r,origin:Vector2,target:Vector2,from_t:float,to_t:float)->Dictionary:
	var slot:=mini(SEGMENTS-1,floori(from_t*SEGMENTS+EPS))
	var a:=_knot(origin,target,slot)
	var b:=_knot(origin,target,slot+1)
	var start:=a.lerp(b,clampf(from_t*SEGMENTS-slot,0.0,1.0))
	var points:=PackedVector2Array([start])
	var direction:=b-a
	for i in range(slot,SEGMENTS):
		var stop:=b if to_t>=(i+1.0)/SEGMENTS else a.lerp(b,clampf(to_t*SEGMENTS-i,0.0,1.0))
		direction=stop-start
		var clipped:=_clip(r,start,stop)
		points.append(clipped.pos)
		if clipped.blocked:
			clipped.points=points
			clipped.vel=direction
			return clipped
		if to_t<=(i+1.0)/SEGMENTS+EPS: break
		a=b
		b=_knot(origin,target,i+2)
		start=stop
	return {"pos":points[-1],"points":points,"blocked":false,"land":false,"vel":direction}

static func _clip(r,a:Vector2,b:Vector2)->Dictionary:
	var t:float=r.segment_limit(a,b)
	var hit:=a.lerp(b,t)
	var descending:=b.y>a.y+EPS
	var land:=false
	var terrain:=false
	var support:=Rect2()
	# Ordinary flat stretches can be outside the map's slope intersection code.
	if descending and hit.y>=r.floor_y_at(hit.x)-.02 and a.y<r.floor_y_at(a.x)-.02:
		var low:=0.0
		var high:=t
		for i in range(10):
			var mid:=(low+high)*.5
			var at:=a.lerp(b,mid)
			if at.y>=r.floor_y_at(at.x): high=mid
			else: low=mid
		hit=a.lerp(b,high)
		hit.y=r.floor_y_at(hit.x)
		land=true
		terrain=true
	elif descending:
		for slab:Rect2 in r.combat_solids:
			if a.y>=slab.position.y-.02 or absf(hit.y-slab.position.y)>.03: continue
			if hit.x<slab.position.x+.06 or hit.x>slab.end.x-.06: continue
			hit.y=slab.position.y
			support=slab
			land=true
			break
	return {"pos":hit,"blocked":t<1.0 or land,"land":land,"terrain":terrain,"support":support}
