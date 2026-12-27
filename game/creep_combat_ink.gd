extends RefCounted
const Venom=preload("res://game/venom_ink.gd")
## Ground warnings and poison follow the real XY floor
## after the darkness pass, so a cave telegraph does not disappear in shade.
const Move := preload("res://game/creep_behaviors.gd")
const DIVE := preload("res://assets/effects/creeps/dive.png")
const DUST := preload("res://assets/effects/creeps/dust.png")
const FEATHER := preload("res://assets/effects/creeps/feather.png")
const AMBER := Color("#ffc475")
const EARTH := Color("#ffd299")
const LIME := Color("#c4ff7d")
const PALE := Color("#bfe9ff")

static func _ratio(a:Dictionary)->float:
	return clampf(float(a.age)/maxf(float(a.duration),.001),0.0,1.0)

static func _floor(view,a:Dictionary,x:float)->float:
	return view.model.floor_y_at(x) if a.terrain else float(a.spot.y)

static func _path(view,a:Dictionary,x0:float,x1:float,c:Color,wide:float,dashed:bool=false) -> void:
	var n:=maxi(2,ceili(absf(x1-x0)/12.0))
	for i in range(n):
		if dashed and i%2==1: continue
		var l:=lerpf(x0,x1,float(i)/n)
		var r:=lerpf(x0,x1,float(i+1)/n)
		view.draw_line(Vector2(l-view.cam,_floor(view,a,l)-3.0),Vector2(r-view.cam,_floor(view,a,r)-3.0),c,wide,true)

# Projectiles hit the hero's center. Ground effects test the feet instead.
static func _lane(view,start:Vector2,stop:Vector2,radius:float,c:Color,t:float) -> void:
	var dir:=start.direction_to(stop)
	if dir.is_zero_approx(): return
	var shape:=PackedVector2Array()
	for sign_dir in [1,-1]:
		var center:=stop if sign_dir==1 else start
		for i in 13:
			shape.append(center+dir.rotated(PI*(i/12.0-.5))*sign_dir*radius)
	view.draw_colored_polygon(shape,Color(c,.10+.16*t))
	shape.append(shape[0])
	view.draw_polyline(shape,Color(c,.48+.48*t),1.6,true)
	var at:=start.lerp(stop,t)
	view.draw_line(at-dir.orthogonal()*radius,at+dir.orthogonal()*radius,Color(c,.7),2,true)

static func _charge(view,e:Dictionary,a:Dictionary,t:float) -> void:
	var start:Vector2=a.start
	var stop:Vector2=a.spot
	var lift:float=start.y-view.model.foe_center(e).y
	var points:=PackedVector2Array()
	var steps:=maxi(1,ceili(absf(stop.x-start.x)/7.0))
	for i in steps+1:
		var x:=lerpf(start.x,stop.x,float(i)/steps)
		var y:float=view.model.floor_y_at(x) if a.terrain else start.y
		var point:=Vector2(x,y-lift)
		if i>0 and (absf(point.y-points[-1].y)>20 or not view.model.clear_line(points[-1],point)): break
		points.append(point)
	if points.size()<2: return
	var shape:=PackedVector2Array()
	var side:=Vector2(0,33)
	for p in points: shape.append(p-side)
	for i in range(1,13): shape.append(points[-1]-side.rotated(e.aim*PI*i/12.0))
	for i in range(points.size()-2,-1,-1): shape.append(points[i]+side)
	for i in range(1,12): shape.append(points[0]+side.rotated(e.aim*PI*i/12.0))
	for i in shape.size(): shape[i].x-=view.cam
	view.draw_colored_polygon(shape,Color(AMBER,.10+.16*t))
	shape.append(shape[0])
	view.draw_polyline(shape,Color(AMBER,.48+.48*t),1.6,true)
	var at:=points[roundi(t*(points.size()-1))]-Vector2(view.cam,0)
	view.draw_line(at-side,at+side,Color(AMBER,.7),2,true)

static func _ground(view,a:Dictionary,left:float,right:float,c:Color,t:float) -> void:
	if right<=left: return
	var n:=ceili((right-left)/6.0)
	for i in n:
		var x:=lerpf(left,right,(i+.5)/n)
		var y:=_floor(view,a,x)
		if absf(y-a.spot.y)>28 or not view.model.clear_line(a.spot-Vector2(0,12),Vector2(x,y-26)): continue
		var w:float=(right-left)/n
		var rect:=Rect2(x-view.cam-w*.5,y-13,w+.1,26)
		view.draw_rect(rect,Color(c,.18+.18*t))
		view.draw_rect(Rect2(rect.position,Vector2(w+.1,2)),Color(c,.58+.40*t))

static func _warning(view,a:Dictionary,radius:float,color:Color,t:float, show_pointer:=true) -> void:
	var spot:Vector2=a.spot
	_ground(view,a,spot.x-radius,spot.x+radius,color,t)
	_path(view,a,spot.x-radius,spot.x+radius,Color(color,.68+.28*t),2.3,true)
	var base:=Vector2(spot.x-view.cam,_floor(view,a,spot.x)-3.0)
	var length:=10.0+5.0*t
	if show_pointer:
		view.draw_colored_polygon(PackedVector2Array([base,base+Vector2(-7,-length),base+Vector2(7,-length)]),
			Color(color,.55+.40*t))
	for side in [-1,1]:
		var edge:float=spot.x+side*radius
		var point:=Vector2(edge-view.cam,_floor(view,a,edge)-2.5)
		view.draw_line(point,point-Vector2(0,7),Color(color,.7),2,true)

static func before_actor(view,e:Dictionary,toe:Vector2) -> bool:
	var a:=Move.session(e)
	if a.is_empty(): return false
	var t:=_ratio(a)
	if a.phase=="tell":
		match a.kind:
			"moth":
				_moth_guide(view,a,t)
				if a.pollen: _cloud(view,a.route.to,.45+.45*t)
				if a.double_dive:
					for dx in [-6,6]:
						var tip:=toe+Vector2(dx,-74)
						view.draw_polyline(PackedVector2Array([tip+Vector2(-4,-6),tip,tip+Vector2(4,-6)]),AMBER,2,true)
			"stomp": _warning(view,a,Move.STOMP_RADIUS,AMBER,t)
			"ram":
				_charge(view,e,a,t)
				if a.get("retry",false):
					# Two bold chevrons at the re-brace, in addition to the fresh route below.
					for offset in [12.0,24.0]:
						var tip:=toe+Vector2(float(e.aim)*offset,-13)
						var back:=Vector2(float(e.aim)*7.0,0.0)
						view.draw_line(tip-back-Vector2(0,5),tip,Color(AMBER,.61+.37*t),2.2,true)
						view.draw_line(tip,tip-back+Vector2(0,5),Color(AMBER,.61+.37*t),2.2,true)
			"mole":
				_warning(view,a,a.radius,EARTH,t,false)
				view.expansion_motion.cast(view,a,toe,view.cam)
			"toad":
				for shot in a.shots: _spit_tell(view,shot,t)
			"leap":
				_warning(view,a,Move.LEAP_RADIUS,LIME,t)
				for i in range(0,16,2):
					var u:=i/16.0
					var point:=Vector2(a.start).lerp(a.spot,u)-Vector2(view.cam,Move.LEAP_HEIGHT*sin(PI*u))
					view.draw_circle(point,2.4,Color(LIME,.52+.42*t))
			"bird":
				var origin:Vector2=view.model.foe_center(e)
				var dir:=(Vector2(a.aim)-origin).normalized()
				if dir.is_zero_approx(): dir=Vector2(e.aim,0)
				for angle in a.angles:
					var end:=origin+dir.rotated(angle)*Move.FEATHER_SPEED*Move.FEATHER_LIFE
					var clip:float=view.model.segment_limit(origin,end)
					var tip:=origin.lerp(end,clip)
					var steps:=ceili(origin.distance_to(tip)/7.0)
					for i in range(1,steps+1):
						var point:=origin.lerp(tip,float(i)/steps)
						if point.y>view.model.floor_y_at(point.x):
							tip=point
							break
					_lane(view,origin-Vector2(view.cam,0),tip-Vector2(view.cam,0),18.0,PALE,t)
				view.draw_circle(origin-Vector2(view.cam,0),4.0+3.0*t,Color(PALE,.62))
	elif a.phase=="move":
		match a.kind:
			"leap": _warning(view,a,Move.LEAP_RADIUS,LIME,1.0)
			"mole":
				_warning(view,a,a.radius,EARTH,.92)
				_sprite(view,DUST,toe-Vector2(0,5),Vector2(52.0,26.0),Color(EARTH,.58))
			"ram": view.expansion_motion.cast(view,a,toe,view.cam)
			"moth":
				var aim:=(Vector2(a.route.to)-Vector2(a.route.from)).normalized()
				var center:=Vector2(a.dive_center)-Vector2(view.cam,0.0)
				_oriented(view,DIVE,center-aim*12.0,aim,Vector2(80,51),Color(AMBER,.78-.21*t))
	return true

static func _moth_guide(view,a:Dictionary,t:float) -> void:
	var cam:=Vector2(view.cam,0.0)
	var from:=Vector2(a.route.from)-cam
	var to:=Vector2(a.route.to)-cam
	var length:=from.distance_to(to)
	var dir:=from.direction_to(to)
	var side:=Vector2(-dir.y,dir.x)
	_lane(view,from,to,30.0,AMBER,t)
	var count:=maxi(2,ceili(length/11.0))
	for i in range(0,count,2):
		var start:=from.lerp(to,float(i)/count)
		var end:=from.lerp(to,float(i+1)/count)
		view.draw_line(start,end,Color(AMBER,.65+.30*t),2.4,true)
	view.draw_colored_polygon(PackedVector2Array([to,to-dir*13.0+side*6.0,to-dir*13.0-side*6.0]),Color(AMBER,.83+.14*t))

static func _spit_tell(view,a:Dictionary,t:float) -> void:
	var preview:Dictionary=a.preview
	var shift:=Vector2(view.cam,0)
	var points:PackedVector2Array=preview.points
	var mouth:=points[0]-shift
	Venom.glow(view,mouth,34,28,LIME,.35*t)
	view.draw_circle(mouth,4.0+4.0*t,Color(LIME,.52+.35*t))
	for i in range(points.size()-1):
		if i%2==0:
			view.draw_line(points[i]-shift,points[i+1]-shift,Color(LIME,.34+.43*t),2,true)
	if not preview.land: return
	var span:=float(Move.IMPACT_RADII.toad)
	var at:Vector2=preview.pos
	var terrain:bool=preview.terrain
	var left:=maxf(0.0,at.x-span)
	var right:=minf(view.model.width(),at.x+span)
	if not terrain:
		var deck:Rect2=preview.support
		left=maxf(left,deck.position.x)
		right=minf(right,deck.end.x)
	var hint:Dictionary={"terrain":terrain,"spot":at}
	_ground(view,hint,left,right,LIME,t)
	_path(view,hint,left,right,Color(LIME,.69+.26*t),2.3,true)
	view.draw_arc(at-shift-Vector2(0,5),8.0+3.0*t,PI,TAU,8,Color(LIME,.75+.2*t),2.3,true)

static func actor_tint(e:Dictionary,tint:Color) -> Color:
	var a:=Move.session(e)
	if a.get("kind")=="mole" and a.get("phase")=="move": return Color(tint,tint.a*.55)
	return tint

static func _sprite(view, art:Texture2D, pos:Vector2, size:Vector2, tint:Color) -> void:
	view.draw_texture_rect(art,Rect2(pos-size*.5,size),false,tint)

static func _oriented(view,art:Texture2D,pos:Vector2,aim:Vector2,size:Vector2,tint:Color) -> void:
	var u:=aim*size.x*.5
	var v:=Vector2(-aim.y,aim.x)*size.y*.5
	view.draw_polygon(PackedVector2Array([pos-u-v,pos+u-v,pos+u+v,pos-u+v]),
		PackedColorArray([tint,tint,tint,tint]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),art)

static func feather(view,bolt:Dictionary) -> void:
	var dir:=Vector2(bolt.vel).normalized()
	var at:=Vector2(bolt.pos)-Vector2(view.cam,0)
	_oriented(view,FEATHER,at-dir*7.0,dir,Vector2(38.0,15.2),Color.WHITE)

static func spit(view,bolt:Dictionary) -> void:
	Venom.spit(view,bolt)

static func _cloud(view,world:Vector2,alpha:float) -> void:
	var at:=world-Vector2(view.cam,0)
	var c:=Color("#ffe07a")
	var radius:=Move.POLLEN_RADIUS
	view.draw_circle(at,radius,Color(c,.17*alpha))
	view.draw_arc(at,radius,0,TAU,48,Color(c,.85*alpha),1.6,true)
	for i in 24:
		var u:=fposmod(view.clock*.45+i*.27183,1.0)
		var offset:=Vector2.from_angle(i*2.4+view.clock*.36)*radius*sqrt(u)
		view.draw_circle(at+offset,1.4+i%3,Color(c,alpha*sin(u*PI)*.86))

static func pools(view) -> void:
	for p in view.model.creep_pools:
		if p.get("pollen",false):
			if p.ticks<Move.POOL_TICKS: _cloud(view,p.pos,minf(1,p.life*3))
		else: Venom.pool(view,p)

static func effect(view,fx:Dictionary,origin:Vector2) -> bool:
	if fx.kind=="creep_spit_splash":
		var t:=1.0-clampf(float(fx.life)/.30,0.0,1.0)
		Venom.impact(view,origin,t)
		return true
	if fx.kind!="creep_dust": return false
	var t:=1.0-clampf(float(fx.life)/.46,0.0,1.0)
	_sprite(view,DUST,origin-Vector2(0,15.0+t*9.0),Vector2(58.0+t*33.0,35.0+t*12.0),Color(1.0,.90,.78,1.0-t))
	return true
