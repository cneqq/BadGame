extends RefCounted
## A short fixed icy ridge after the original arch and entry rock. World Y
## increases down. Both snow shelves join using ordinary full-grip walking;
## the little scaffold on the crest is an optional overlook.
const FLOOR := 421.0
const LOWER_SHELF_Y := 393.0
const CREST_Y := 348.0
const ENTRY_RISE := 454.0
const LOWER_FROM := 534.0
const LOWER_TO := 643.0
const CREST_FROM := 784.0
const CREST_TO := 908.0
const FALL_END := 1112.0
const ROOMS_FROM := 1160.0
const OLD_ROOMS_FROM := 435.0
const RIDGE_X := [ENTRY_RISE, LOWER_FROM, LOWER_TO, CREST_FROM, CREST_TO, FALL_END]
const RIDGE_Y := [FLOOR, LOWER_SHELF_Y, LOWER_SHELF_Y, CREST_Y, CREST_Y, FLOOR]
const LOOKOUT := Rect2(746,260,204,15)
const LOOKOUT_LADDER := Rect2(826,260,44,88)
const PILOT_LANTERN := Vector2(881.0,260.0)

static func height(x:float)->float:
	if x<=ENTRY_RISE or x>=FALL_END: return FLOOR
	for i in range(RIDGE_X.size()-1):
		var x1:float=RIDGE_X[i+1]
		if x>x1: continue
		var x0:float=RIDGE_X[i]
		return lerpf(RIDGE_Y[i],RIDGE_Y[i+1],(x-x0)/(x1-x0))
	return FLOOR

static func add_layout(stage_data:Dictionary)->void:
	# Append after seeded rooms so their geometry, enemies and indices keep
	# their existing meaning. Props and lamps are passed through World.
	stage_data.scaffolds.append(LOOKOUT)
	stage_data.ladders.append(LOOKOUT_LADDER)

static func is_ladder(r:Rect2)->bool: return r==LOOKOUT_LADDER

static func is_deck(r:Rect2)->bool: return r==LOOKOUT

# Clip shots against the raised ridge before they cross its visible slope.
# Terrain minus shot Y is linear on each interval, so no frame substeps are
# needed. Outside this passage the legacy flat-ice tests stay unchanged.
static func segment_limit(a:Vector2,b:Vector2)->float:
	if maxf(a.x,b.x)<ENTRY_RISE or minf(a.x,b.x)>FALL_END: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	for i in range(RIDGE_X.size()-1):
		var x0:float=RIDGE_X[i]
		var x1:float=RIDGE_X[i+1]
		var lo:=0.0
		var hi:=near
		if absf(dx)<.00001:
			if a.x<x0 or a.x>x1: continue
		else:
			var u:float=(x0-a.x)/dx
			var v:float=(x1-a.x)/dx
			lo=maxf(0.0,minf(u,v))
			hi=minf(near,maxf(u,v))
		if lo>=hi: continue
		var p:=a.lerp(b,lo)
		var q:=a.lerp(b,hi)
		var block_lo:=p.y-height(p.x)
		var block_hi:=q.y-height(q.x)
		if block_lo>.02: near=minf(near,lo)
		elif block_hi>.02: near=minf(near,lerpf(lo,hi,clampf(-block_lo/(block_hi-block_lo),0.0,1.0)))
	return near
