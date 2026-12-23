extends RefCounted
## Existing art only. Ground warnings and poison follow the real XY floor
## after the darkness pass, so a cave telegraph does not disappear in shade.
const Move := preload("res://game/creep_behaviors.gd")
const DIVE := preload("res://assets/effects/creeps/dive.png")
const DUST := preload("res://assets/effects/creeps/dust.png")
const FEATHER := preload("res://assets/effects/creeps/feather.png")
const SPIT := preload("res://assets/expansion/combat/spit.png")
const POISON := preload("res://assets/effects/creeps/poison.png")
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

static func _warning(view,a:Dictionary,radius:float,color:Color,t:float, show_pointer:=true) -> void:
	var spot:Vector2=a.spot
	_path(view,a,spot.x-radius,spot.x+radius,Color(color,.20),11)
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
		if t<.25 and view.model.difficulty==view.model.Challenge.NORMAL: return true
		match a.kind:
			"moth":
				_moth_guide(view,a,t)
			"ram":
				var start:Vector2=a.start
				var stop:Vector2=a.spot
				_path(view,a,start.x,stop.x,Color(AMBER,.22),12)
				_path(view,a,start.x,stop.x,Color(AMBER,.73+.22*t),3.0,true)
				_warning(view,a,16.0,AMBER,t)
				if a.get("retry",false):
					# Two bold chevrons at the re-brace, in addition to the fresh route below.
					for offset in [12.0,24.0]:
						var tip:=toe+Vector2(float(e.aim)*offset,-13)
						var back:=Vector2(float(e.aim)*7.0,0.0)
						view.draw_line(tip-back-Vector2(0,5),tip,Color(AMBER,.61+.37*t),2.2,true)
						view.draw_line(tip,tip-back+Vector2(0,5),Color(AMBER,.61+.37*t),2.2,true)
			"mole":
				_warning(view,a,float(Move.IMPACT_RADII.mole),EARTH,t,false)
				view.expansion_motion.cast(view,a,toe,view.cam)
			"toad": _spit_tell(view,a,t)
			"bird":
				var origin:Vector2=view.model.foe_center(e)
				var dir:=(Vector2(a.aim)-origin).normalized()
				if dir.is_zero_approx(): dir=Vector2(e.aim,0)
				for angle in Move.FAN:
					var end:=origin+dir.rotated(angle)*float(e.range+35.0)
					var clip:float=view.model.segment_limit(origin,end)
					view.draw_line(origin-Vector2(view.cam,0),origin.lerp(end,clip)-Vector2(view.cam,0),
						Color(PALE,.18+.56*t),1.5,true)
				view.draw_circle(origin-Vector2(view.cam,0),4.0+3.0*t,Color(PALE,.62))
	elif a.phase=="move":
		match a.kind:
			"mole":
				if view.model.difficulty!=view.model.Challenge.HARD: _warning(view,a,float(Move.IMPACT_RADII.mole),EARTH,.92)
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
	view.draw_line(from,to,Color(AMBER,.19+.10*t),9,true)
	var count:=maxi(2,ceili(length/11.0))
	for i in range(0,count,2):
		var start:=from.lerp(to,float(i)/count)
		var end:=from.lerp(to,float(i+1)/count)
		view.draw_line(start,end,Color(AMBER,.65+.30*t),2.4,true)
	view.draw_colored_polygon(PackedVector2Array([to,to-dir*13.0+side*6.0,to-dir*13.0-side*6.0]),Color(AMBER,.83+.14*t))
	if not a.route.blocked: _warning(view,a,25.0,AMBER,t)

static func _spit_tell(view,a:Dictionary,t:float) -> void:
	var preview:Dictionary=a.preview
	var shift:=Vector2(view.cam,0)
	var points:PackedVector2Array=preview.points
	var mouth:=points[0]-shift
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
	_path(view,hint,left,right,Color(LIME,.20),11)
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
	var dir:=Vector2(bolt.vel).normalized()
	if dir.is_zero_approx(): return
	var at:=Vector2(bolt.pos)-Vector2(view.cam,0)
	_oriented(view,SPIT,at-dir*13.0,dir,Vector2(46.0,21.0),Color.WHITE)

static func pools(view) -> void:
	for p in view.model.creep_pools:
		var b:Vector2=p.bounds
		if b.y<view.cam-10.0 or b.x>view.cam+970.0: continue
		var spot:Vector2=p.pos
		var tint:=Color.WHITE
		tint.a=clampf(float(p.life)*2.8,.0,.90)
		for i in range(6):
			var t0:=float(i)/6.0
			var t1:=float(i+1)/6.0
			var x0:=lerpf(b.x,b.y,t0)
			var x1:=lerpf(b.x,b.y,t1)
			var y0:float=view.model.floor_y_at(x0) if p.terrain else spot.y
			var y1:float=view.model.floor_y_at(x1) if p.terrain else spot.y
			view.draw_polygon(PackedVector2Array([Vector2(x0-view.cam,y0-31.0),Vector2(x1-view.cam,y1-31.0),
				Vector2(x1-view.cam,y1+4.0),Vector2(x0-view.cam,y0+4.0)]),PackedColorArray([tint,tint,tint,tint]),
				PackedVector2Array([Vector2(t0,0),Vector2(t1,0),Vector2(t1,1),Vector2(t0,1)]),POISON)

static func effect(view,fx:Dictionary,origin:Vector2) -> bool:
	if fx.kind=="creep_spit_splash":
		var t:=1.0-clampf(float(fx.life)/.30,0.0,1.0)
		for i in range(5):
			var angle:=PI+.31+float(i)*(PI-.62)/4.0
			var at:=origin+Vector2.from_angle(angle)*(4.0+22.0*t)
			view.draw_circle(at,clampf(4.0*(1.0-t),.4,4.0),Color(LIME,.87*(1.0-t)))
		return true
	if fx.kind!="creep_dust": return false
	var t:=1.0-clampf(float(fx.life)/.46,0.0,1.0)
	_sprite(view,DUST,origin-Vector2(0,15.0+t*9.0),Vector2(58.0+t*33.0,35.0+t*12.0),Color(1.0,.90,.78,1.0-t))
	return true
