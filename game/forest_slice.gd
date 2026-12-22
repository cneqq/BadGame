extends RefCounted
## Fixed route before the Plains' original seeded rooms. All y values are
## feet/top surfaces in the same XY coordinates as the old flat world.
const FLOOR := 421.0
const BOTTOM := 469.0
const DOWN_FROM := 464.0
const DOWN_TO := 624.0
const UP_FROM := 816.0
const UP_TO := 976.0
const ROOMS_FROM := 1060.0
const DECK := Rect2(544,359,374,15)
const LEFT_PLANK := Rect2(544,359,107,18)
const RIGHT_PLANK := Rect2(828,359,90,18)
const TOWER_ART := Rect2(645,207.8,219.6,262.2)
const LEFT_LADDER := Rect2(542,359,44,92)
const TOWER_LADDER := Rect2(693,359,44,110)
const SUPPORT_X := [617.0,883.0]
const SLOPE_EDGES := [DOWN_FROM,DOWN_TO,UP_FROM,UP_TO]

static func height(x: float) -> float:
	if x<=DOWN_FROM or x>=UP_TO: return FLOOR
	if x<DOWN_TO: return lerpf(FLOOR,BOTTOM,(x-DOWN_FROM)/(DOWN_TO-DOWN_FROM))
	if x<=UP_FROM: return BOTTOM
	return lerpf(BOTTOM,FLOOR,(x-UP_FROM)/(UP_TO-UP_FROM))

static func support_rect(x: float) -> Rect2:
	var cap := DECK.position.y+7.0
	return Rect2(x-16,cap,32,height(x)-cap+1.0)

static func add_layout(stage_data: Dictionary) -> void:
	stage_data.scaffolds.append(DECK)
	stage_data.ladders.append(LEFT_LADDER)
	stage_data.ladders.append(TOWER_LADDER)

static func is_ladder(r: Rect2) -> bool:
	return r==LEFT_LADDER or r==TOWER_LADDER

# Earliest penetration of the continuous terrain under the ravine only.
# Heights and a projectile are linear over each interval; no substeps.
static func segment_limit(a: Vector2,b: Vector2) -> float:
	if maxf(a.x,b.x)<DOWN_FROM or minf(a.x,b.x)>UP_TO: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	for i in range(SLOPE_EDGES.size()-1):
		var start: float = SLOPE_EDGES[i]
		var finish: float = SLOPE_EDGES[i+1]
		var lo:=0.0
		var hi:=near
		if absf(dx)<.00001:
			if a.x<start or a.x>finish: continue
		else:
			var u:float=(start-a.x)/dx
			var v:float=(finish-a.x)/dx
			lo=maxf(0.0,minf(u,v))
			hi=minf(near,maxf(u,v))
		if lo>=hi: continue
		var p:=a.lerp(b,lo)
		var q:=a.lerp(b,hi)
		var below_a:=p.y-height(p.x)
		var below_b:=q.y-height(q.x)
		if below_a>.02: near=minf(near,lo)
		elif below_b>.02:
			near=minf(near,lerpf(lo,hi,clampf(-below_a/(below_b-below_a),0.0,1.0)))
	return near
