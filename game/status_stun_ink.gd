extends RefCounted
## Compact world-space cue. Game rules, timer and movement remain in RunModel.

# Stunned silhouettes' helmet/hood/hair are offset from the same foot pivots
# used to render the actors. At an 81 px actor size this leaves air above them.
const HEAD_OFFSETS := [Vector2(15,-86),Vector2(5,-92),Vector2(18,-95)]
const EDGE := Color("#392322")
const RING := Color("#efbd6f")
const GOLD := Color("#ffd781")
const CORE := Color("#fff1b7")
const ORBIT := Vector2(18.5,6.6)
const TURN_SPEED := TAU*2.35

static func visible(time_left:float) -> bool:
	return time_left>0.0

# Coordinates here deliberately include both camera axes in logical space,
# not the actual CanvasItem transform or another (duplicate) world offset.
static func anchor(world_feet:Vector2,cam:float,lift:float,hero:int,face:int,body_scale:Vector2=Vector2.ONE) -> Vector2:
	var offset:Vector2=HEAD_OFFSETS[clampi(hero,0,HEAD_OFFSETS.size()-1)]
	return world_feet+Vector2(offset.x*float(face)*body_scale.x-cam,offset.y*body_scale.y+lift)

static func phase(elapsed:float) -> float:
	return fposmod(elapsed*TURN_SPEED,TAU)

static func orbit_point(center:Vector2,angle:float) -> Vector2:
	return center+Vector2.from_angle(angle)*ORBIT

static func draw_star(view,at:Vector2,radius:float,angle:float,tone:Color,alpha:float) -> void:
	var shape:=PackedVector2Array()
	for i in 10:
		var len:=radius if i%2==0 else radius*.46
		shape.append(at+Vector2.from_angle(angle+i*TAU/10.0)*len)
	view.draw_colored_polygon(shape,Color(tone,alpha))
	shape.append(shape[0])
	view.draw_polyline(shape,Color(EDGE,alpha),1.35,true)
	view.draw_circle(at,clampf(radius*.22,.8,1.8),Color(CORE,.9*alpha),true,-1,true)

static func paint(view,center:Vector2,elapsed:float,time_left:float) -> void:
	if not visible(time_left): return
	# Solid from the hit onward. Brief tail only, so the exact end still reads.
	var opacity:=lerpf(.66,1.0,clampf(time_left/.11,0,1))
	var a:=phase(elapsed)
	view.draw_set_transform(Vector2.ZERO)
	var ring:=PackedVector2Array()
	for p in 31: ring.append(orbit_point(center,p*TAU/30.0))
	view.draw_polyline(ring,Color(EDGE,.92*opacity),3.1,true)
	view.draw_polyline(ring,Color(RING,.56*opacity),1.05,true)
	var tail:=PackedVector2Array()
	for i in 10: tail.append(orbit_point(center,a-.95+i*.095))
	view.draw_polyline(tail,Color(GOLD,.87*opacity),1.8,true)
	# Opposite star is smaller; depth varies as it passes behind the crown.
	draw_star(view,orbit_point(center,a+PI),3.2-.85*sin(a),-phase(elapsed*.84),Color("#edae60"),opacity)
	draw_star(view,orbit_point(center,a),5.7+1.05*sin(a),phase(elapsed*1.36),GOLD,opacity)
