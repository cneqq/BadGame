extends RefCounted
# Small, local effects. Gameplay timers/positions are passed in unchanged.
const MARK_EDGE := Color("#ff90a7")
const MARK_CORE := Color("#ffdae5")
const ICE_EDGE := Color("#8be7fa")
const ICE_CORE := Color("#e0ffff")
const INK := Color("#243047")
const TRAIL_MAX_POINTS := 7

static func timer_part(time_left: float, base: float) -> float:
	return clampf(time_left/maxf(base,0.001),0.0,1.0)

static func root_part(foe: Dictionary, default_duration: float) -> float:
	return timer_part(float(foe.get("rooted",0.0)),float(foe.get("root_total",default_duration)))

static func trail_update(prior: Array[Dictionary], arrows: Array[Dictionary], dt: float) -> Array[Dictionary]:
	var next: Array[Dictionary] = []
	for a in arrows:
		if float(a.get("root_seconds",0.0))<=0.0: continue
		var point: Vector2 = a.pos
		var chain := PackedVector2Array()
		for sample in prior:
			if is_same(sample.arrow,a):
				chain = sample.points
				break
		if chain.is_empty(): chain.append(point-Vector2(a.vel)*dt)
		if chain[-1].distance_squared_to(point)>.01: chain.append(point)
		if chain.size()>TRAIL_MAX_POINTS: chain.remove_at(0)
		next.append({"arrow":a,"points":chain})
	return next

static func frost_arrow(view: CanvasItem, a: Dictionary, arcs: Array[Dictionary], cam: float) -> void:
	var world: Vector2 = a.pos
	var screen := world-Vector2(cam,0)
	var dir := Vector2(a.vel).normalized()
	var seq := PackedVector2Array([world-dir*27.0,world])
	for sample in arcs:
		if is_same(sample.arrow,a):
			seq = sample.points
			break
	for i in range(1,seq.size()):
		var f := float(i)/maxf(1,seq.size()-1)
		view.draw_line(seq[i-1]-Vector2(cam,0),seq[i]-Vector2(cam,0),Color(ICE_EDGE,.14+.72*f*f),lerpf(1.0,7.6,f),true)
	# A dark silhouette stays readable against blue ice and the cave lamps.
	var side := Vector2(-dir.y,dir.x)
	var spear := PackedVector2Array([screen+dir*12.0,screen-dir*1.5+side*5.2,screen-dir*8.0+side*2.7,screen-dir*13.0,screen-dir*3.0-side*4.6])
	facet(view,spear,Color("#39a4c5"),Color("#183d5a"),1.8)
	view.draw_colored_polygon(PackedVector2Array([spear[0],spear[1],screen-dir*7.0]),ICE_CORE)
	view.draw_line(screen-dir*17,screen-dir*6,Color(ICE_CORE,.78),1.45,true)

static func status_badge(view: CanvasItem, center: Vector2, frac: float, frost: bool) -> void:
	if frac<=0.0: return
	var edge := ICE_EDGE if frost else MARK_EDGE
	var core := ICE_CORE if frost else MARK_CORE
	view.draw_circle(center,9.0,Color(INK,.96),true,-1,true)
	view.draw_arc(center,8.0,-PI*.5,TAU-PI*.5,20,Color(edge,.32),1.2,true)
	view.draw_arc(center,8.0,-PI*.5,TAU*frac-PI*.5,maxi(3,ceili(20*frac)),edge,1.75,true)
	if frost:
		for i in range(3):
			var dir := Vector2.from_angle(PI*.5+PI*i/3.0)*4.0
			view.draw_line(center-dir,center+dir,core,1.45,true)
		return
	var corners := PackedVector2Array([center+Vector2(0,-5),center+Vector2(4,0),center+Vector2(0,5),center+Vector2(-4,0),center+Vector2(0,-5)])
	view.draw_polyline(corners,core,1.3,true)
	view.draw_line(center+Vector2(0,-2.5),center+Vector2(0,2.4),edge,1.3,true)

static func shard(view: CanvasItem, origin: Vector2, h: float, slant: float, w: float, alpha: float) -> void:
	var peak := origin+Vector2(slant,-h)
	var corners := PackedVector2Array([origin-Vector2(w,0),origin+Vector2(-w*.54,-h*.67),peak,origin+Vector2(w*.59,-h*.47),origin+Vector2(w,0)])
	view.draw_colored_polygon(corners,Color(ICE_EDGE,alpha*.66))
	view.draw_polyline(corners,Color(ICE_CORE,alpha*.88),1.1,true)
	view.draw_line(peak,origin-Vector2(0,2),Color(ICE_CORE,alpha*.56),1.0,true)

static func facet(view: CanvasItem, points: PackedVector2Array, fill: Color, outline: Color, stroke: float) -> void:
	view.draw_colored_polygon(points,fill)
	var loop := points.duplicate()
	loop.append(loop[0])
	view.draw_polyline(loop,outline,stroke,true)

static func fury_aura(view: CanvasItem, feet: Vector2, facing: int, elapsed: float, left: float, duration: float) -> void:
	if left<=0.: return
	var age:=maxf(0.,duration-left)
	var flash:float=1.-smoothstep(.0,.48,age)
	var fade:=smoothstep(.0,.25,left)
	var shift:=sin(elapsed*3.)*1.8
	var scale_y:=.75+.25*smoothstep(0.,.14,age)
	# Opposing flame/blade contours lean into the run; no whole-screen flash or full ring.
	for index in range(3):
		var s:float= -1. if index%2==0 else 1.
		var back:=float(facing)*(-6.-index)
		var base:=feet+Vector2(s*(16.+index*3.)+back,-9.-index*6.)
		var h:float=(24.+8.*index+13.*flash+shift)*scale_y
		var tip:=base+Vector2(s*(12.+5.*flash)-5.*facing,-h)
		var blade:=PackedVector2Array([base,base+Vector2(s*8.,-h*.21),tip,base+Vector2(s*2.,-h*.69),base+Vector2(-s*4.,-h*.28)])
		facet(view,blade,Color(Color("#e34548"),fade*(.39+.32*flash)),Color(Color("#661d3d"),fade*.82),1.5)
		view.draw_line(base+Vector2(s*4.,-h*.25),tip,Color(Color("#ffb079"),fade*(.72+.25*flash)),1.6,true)
	if flash>.02:
		var r:=12.+(1.-flash)*26.
		for i in range(2):
			var x:=float(i*2-1)
			view.draw_line(feet+Vector2(x*r,-3),feet+Vector2(x*(r+7.),-9.-6.*flash),Color(Color("#ffd09a"),flash),2.1,true)

static func root_feet(view: CanvasItem, feet: Vector2, width: float, frac: float) -> void:
	var a := smoothstep(0.,.16,frac)
	if a<=0.: return
	var grow := .48+.52*smoothstep(0.,.10,1.-frac)
	var rim := Color(ICE_EDGE,.93*a)
	var base:=PackedVector2Array([feet+Vector2(-width,0),feet+Vector2(-width*.64,-5),feet+Vector2(2,-3),feet+Vector2(width*.71,-5),feet+Vector2(width,0),feet+Vector2(2,5)])
	facet(view,base,Color(Color("#28648a"),.69*a),Color(Color("#17354f"),a),1.45)
	for item in [[-.82,20.,-6.,4.],[-.50,10.,-1.,3.],[.63,25.,5.,5.4],[.88,12.,3.,3.]]:
		var org:=feet+Vector2(width*float(item[0]),0.)
		var peak:=org+Vector2(float(item[2]),-float(item[1])*grow)
		var w:=float(item[3])
		var q:=PackedVector2Array([org-Vector2(w,0),peak,org+Vector2(w,0)])
		facet(view,q,Color(Color("#73c5df"),.90*a),Color(Color("#173950"),a),1.45)
		view.draw_line(peak,org+Vector2(1,-2),Color(ICE_CORE,a*.91),1.25,true)
	view.draw_line(feet+Vector2(-width*.36,1),feet+Vector2(width*.34,1),rim,1.3,true)

static func skill_impact(view: CanvasItem, point: Vector2, remaining: float, length: float, frost: bool) -> void:
	var t:=1.-timer_part(remaining,length)
	var alpha:=1.-smoothstep(.10,1.,t)
	if alpha<=0.: return
	if frost:
		# Six prismatic fractures develop in opposite pairs; the ground-root has its own life.
		for i in range(6):
			var dir:=Vector2.from_angle(PI*i/3.+.18)
			var side:=dir.orthogonal()
			var radius:float=9.+(11.+float(i%2)*7.)*ease(t,.56)
			var mid:=point+dir*radius
			var w:=2.8*(1.-t)+.7
			var pts:=PackedVector2Array([mid-dir*5.,mid+side*w,mid+dir*(6.+3.*(i%2)),mid-side*w])
			facet(view,pts,Color(ICE_CORE,alpha*.94),Color(Color("#346b95"),alpha*.86),1.45)
	else:
		# Four converging fang marks instead of the snowflake silhouette.
		for i in range(4):
			var d:=Vector2.from_angle(PI*i*.5+.77)
			var n:=d.orthogonal()
			var q:=point+d*(6.+10.*t)
			var talon:=PackedVector2Array([q-d*3.,q+d*8.+n*5.,q+d*(16.+8.*t)+n*5.,q+d*7.-n*1.5])
			facet(view,talon,Color(MARK_EDGE,alpha*.94),Color(Color("#581c44"),alpha*.87),1.4)
	if t<.24: view.draw_circle(point,4.2*(1.-t/.24)+1.,Color(ICE_CORE if frost else MARK_CORE,alpha*.78),true,-1,true)

static func ground_mark(view: CanvasItem, center: Vector2, radius: float, t: float, impact: bool) -> void:
	# Splayed floor sigil announces the full hit radius. Its inward strokes meet before detonation.
	var depth:=19.
	var a:=1.-smoothstep(.04,1.,t) if impact else .67+.28*t
	var hot:=Color("#ffbca9") if impact else MARK_EDGE
	var ellipse:=PackedVector2Array()
	for i in range(32):
		var angle:=TAU*float(i)/32.
		ellipse.append(center+Vector2(cos(angle)*radius,sin(angle)*depth))
	facet(view,ellipse,Color(Color("#7f2452"),a*(.36 if impact else .18)),Color(Color("#4b203f"),a*.9),3.)
	for corner in range(4):
		var arc:=PackedVector2Array()
		for i in range(8):
			var angle:=TAU*corner/4.+.09+float(i)/7.*1.34
			arc.append(center+Vector2(cos(angle)*radius,sin(angle)*depth))
		view.draw_polyline(arc,Color(hot,a),2.,true)
	for sign_x in [-1.,1.]:
		var dir:=float(sign_x)
		var x:=lerpf(radius*.77,radius*.35,smoothstep(0.,1.,t)) if not impact else radius*(.35+.44*t)
		var side:=center+Vector2(x*dir,0.)
		var pts:=PackedVector2Array([side+Vector2(dir*13.,-8.),side,side+Vector2(dir*13.,8.)])
		view.draw_polyline(pts,Color(hot,a),2.5,true)
	var eye:=PackedVector2Array([center+Vector2(-11,0),center+Vector2(0,-6),center+Vector2(11,0),center+Vector2(0,6)])
	facet(view,eye,Color(Color("#b33f69"),.75*a),Color(MARK_CORE,.94*a),1.7)
	if impact:
		for i in range(5):
			var x:=radius*float(i-2)*.34
			var h:float=(19.+float((i+1)%3)*7.)*(.65+.65*ease(t,.55))
			var base:=center+Vector2(x,2.)
			var pts:=PackedVector2Array([base-Vector2(5.,0.),base+Vector2(x*.12,-h*.67),base+Vector2(x*.20+3.,-h),base+Vector2(4.,-4.)])
			facet(view,pts,Color(Color("#ec627f"),a*.80),Color(Color("#ffe0d2"),a*.78),1.2)

static func bow_glint(view:CanvasItem, feet:Vector2, facing:int, frost:bool, draw_ratio:float) -> void:
	# Accents converge toward the bow; the real projectile remains the only traveling tip.
	var c:=feet+Vector2(28.*facing,-46.)
	var a:=.46+.47*draw_ratio
	var col:=ICE_CORE if frost else Color("#ffdeaa")
	var r:=11.-5.*draw_ratio
	for i in range(3):
		var d:=Vector2.from_angle(float(i-1)*.49)*Vector2(float(facing),1.)
		var q:=c+d*r
		view.draw_line(q,q+d*(5.+draw_ratio*2.),Color(col,a),1.4,true)

static func volley_arrow(view:CanvasItem, point:Vector2, velocity:Vector2) -> void:
	var d:=velocity.normalized()
	var n:=d.orthogonal()
	# Short copper/gold streaks distinguish the spread from the much longer cyan frost trail.
	view.draw_line(point-d*34.,point-d*9.,Color(Color("#824f5f"),.68),4.4,true)
	view.draw_line(point-d*28.,point-d*7.,Color(Color("#ffc991"),.90),1.7,true)
	var head:=PackedVector2Array([point+d*7.,point-d*4.+n*3.3,point-d*1.8,point-d*4.-n*3.3])
	facet(view,head,Color("#fff0b5"),Color("#59354c"),1.3)
	for s in [-1.,1.]:
		view.draw_line(point-d*22.,point-d*28.+n*float(s)*2.8,Color("#ffbe88"),1.2,true)

static func volley_hit(view:CanvasItem, point:Vector2, dir:Vector2, t:float) -> void:
	var a:=1.-smoothstep(.12,1.,t)
	if a<=0.: return
	var d:=dir.normalized()
	for i in range(3):
		var axis:=d.rotated(float(i-1)*.64)
		var q:=point+axis*(3.+17.*t)
		view.draw_line(q,q+axis*(4.+6.*(1.-t)),Color(Color("#713951"),a*.95),3.7,true)
		view.draw_line(q,q+axis*(4.+6.*(1.-t)),Color(Color("#ffdf9a"),a),1.5,true)
