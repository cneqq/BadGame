extends RefCounted
## The lit stockyard before the original seeded mine rooms. Every height is
## an XY foot plane; darker cart/hoist artwork has no collision.
const FLOOR := 421.0
const TERRACE := 448.0
const BOTTOM := 481.0
const DOWN_FROM := 410.0
const DOWN_TO := 520.0
const CUT_FROM := 668.0
const CUT_TO := 754.0
const UP_FROM := 882.0
const UP_TO := 1082.0
const ROOMS_FROM := 1170.0
const LOWER_DECK := Rect2(574,383,182,15)
const UPPER_DECK := Rect2(704,313,221,15)
const DECKS := [LOWER_DECK,UPPER_DECK]
const WEST_LADDER := Rect2(606,383,44,65)
const EAST_LADDER := Rect2(830,313,44,168)
const UPPER_LADDER := Rect2(708,313,44,70)
const LADDERS := [WEST_LADDER,EAST_LADDER,UPPER_LADDER]
# [world x, whether supporting the upper deck]; this is render-only dressing.
const BRACES := [[596.0,false],[697.0,false],[742.0,false],[742.0,true],[791.0,true],[903.0,true]]
const BREAKS := [DOWN_FROM,DOWN_TO,CUT_FROM,CUT_TO,UP_FROM,UP_TO]
const LANTERN_INSET := 1.45 # decor only: opaque foot meets the plank/stone

static func height(x: float) -> float:
	if x<=DOWN_FROM or x>=UP_TO: return FLOOR
	if x<DOWN_TO: return lerpf(FLOOR,TERRACE,(x-DOWN_FROM)/(DOWN_TO-DOWN_FROM))
	if x<=CUT_FROM: return TERRACE
	if x<CUT_TO: return lerpf(TERRACE,BOTTOM,(x-CUT_FROM)/(CUT_TO-CUT_FROM))
	if x<=UP_FROM: return BOTTOM
	return lerpf(BOTTOM,FLOOR,(x-UP_FROM)/(UP_TO-UP_FROM))

static func add_layout(stage_data: Dictionary) -> void:
	stage_data.scaffolds.append_array(DECKS)
	stage_data.ladders.append_array(LADDERS)
	var lamps := [Vector2(486.0,height(486.0)),Vector2(536.0,TERRACE),Vector2(790.0,BOTTOM),
		Vector2(693.0,LOWER_DECK.position.y),Vector2(874.0,UPPER_DECK.position.y),Vector2(1003.0,height(1003.0))]
	for foot: Vector2 in lamps:
		# Same typed source and fixture offset as World._add_prop, no second
		# painter-only glow. Original entries are untouched and remain first.
		var seated_y:=foot.y+LANTERN_INSET
		stage_data.props.append({"sprite":"prop_lantern","x":foot.x,"y":seated_y,"w":32.0,"h":48.0})
		stage_data.lights.append({"x":foot.x+1.0,"y":seated_y-16.0,"radius":118.0,"color":Color("#ffc78b")})

static func is_ladder(r: Rect2) -> bool: return r in LADDERS
static func is_deck(r: Rect2) -> bool: return r in DECKS

static func support_base(x: float, upper: bool) -> float:
	return LOWER_DECK.position.y if upper and x>=LOWER_DECK.position.x+12.0 and x<=LOWER_DECK.end.x-12.0 else height(x)

static func support_rect(x: float, upper: bool) -> Rect2:
	var cap := (UPPER_DECK.position.y if upper else LOWER_DECK.position.y)+7.0
	return Rect2(x-15.0,cap,30.0,support_base(x,upper)-cap+1.0)

# First intersection with the continuous ramp, limited to the changed part
# of the map; the old flat segment and old room obstacles retain their logic.
static func segment_limit(a: Vector2,b: Vector2) -> float:
	if maxf(a.x,b.x)<DOWN_FROM or minf(a.x,b.x)>UP_TO: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	for i in range(BREAKS.size()-1):
		var start: float=BREAKS[i]
		var finish: float=BREAKS[i+1]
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
		var d0:=p.y-height(p.x)
		var d1:=q.y-height(q.x)
		if d0>.02: near=minf(near,lo)
		elif d1>.02: near=minf(near,lerpf(lo,hi,clampf(-d0/(d1-d0),0.0,1.0)))
	return near
