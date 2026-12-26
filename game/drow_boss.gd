extends RefCounted
## Drow encounter only. The rain snapshots the hero's lane on drawing the bow:
## there is no tracking after that, including on Hard.
const HASTE_SECONDS := 2.0
const HASTE_RATE := 1.8
const RAIN_WINDUP := .83
const RAIN_HEIGHT := 214.0
const RAIN_SPEED := 575.0
const LANE_GAP := 78.0
const RADIUS := 20.0

static func hasted(r,e:Dictionary)->bool:
	return r.elapsed<float(e.get("frost_haste_until",0.0))

static func landed_gust(r,e:Dictionary)->void:
	e.frost_haste_until=r.elapsed+HASTE_SECONDS

static func prepare(r,e:Dictionary)->void:
	var count:int=e.boss_cast_count
	e.boss_mode="volley" if count%3==2 else "aim"
	e.windup=.67 if e.boss_mode=="volley" else .54
	if count%4==1 and absf(r.p.y-e.y)<40:
		e.boss_mode="gust"
		e.windup=.70
	elif count%4==3:
		e.boss_mode="rain"
		e.windup=RAIN_WINDUP
		var path=r.world.crossing(r.stage)
		var xs:=PackedFloat32Array()
		for lane in range(-2,3):
			var x:float=r.p.x+lane*LANE_GAP
			# Do not squeeze five arrows into a corner or stack duplicate lanes.
			if x>=path.left+RADIUS and x<=path.left+path.span()-RADIUS: xs.append(x)
		e.rain_xs=xs
		e.rain_floor=path.FLOOR+path.depth()

static func release(r,e:Dictionary)->void:
	var floor_y:float=e.rain_floor
	var start_y:=floor_y-RAIN_HEIGHT
	var cast:={"spent":false}
	for x:float in e.rain_xs:
		r.bolts.append({"kind":"drow_rain","source":e,"cast":cast,"pos":Vector2(x,start_y),
				"vel":Vector2.DOWN*RAIN_SPEED,"floor_y":floor_y})
	r.audio_cue.emit("arrow")

static func tick_arrow(r,b:Dictionary,dt:float)->bool:
	if r.stage!=2 or b.source.hp<=0 or r.hp<=0 or r.state!="combat": return true
	var path=r.world.crossing(r.stage)
	var start:Vector2=b.pos
	if not path.pit() or not path.inside(start.x): return true
	var end:Vector2=start+b.vel*dt
	var stop:float=r.segment_limit(start,end)
	b.pos=start.lerp(end,stop)
	var target:Vector2=r.p-Vector2(0,30)
	if not b.cast.spent and path.inside(r.p.x) and target.y>path.FLOOR and r.clear_line(start,target):
		var nearest:=Geometry2D.get_closest_point_to_segment(target,start,b.pos)
		if nearest.distance_to(target)<=RADIUS:
			# All lanes belong to one cast (at most one hit). Normal mitigation
			# and invincibility remain authoritative.
			b.cast.spent=true
			var before: float = r.hp
			r.take_hit(b.source)
			if r.hp<before: r.chill_left=maxf(r.chill_left,2.0)
			return true
	return stop<1.0 or b.pos.y>=b.floor_y

static func warning(view,e:Dictionary)->void:
	var progress:=clampf(1.0-float(e.wind)/float(e.windup),0.0,1.0)
	var floor_y:float=e.rain_floor
	for x:float in e.rain_xs:
		var at:=Vector2(x-view.cam,floor_y-2.0)
		var ink:=Color(.47,.88,1,.48+.4*progress)
		view.draw_rect(Rect2(at-Vector2(RADIUS,RAIN_HEIGHT),Vector2(2*RADIUS,RAIN_HEIGHT)),Color(.26,.65,1,.045+.065*progress))
		view.draw_line(at-Vector2(RADIUS,0),at+Vector2(RADIUS,0),ink,2.4,true)
		var tip:=at-Vector2(0.0,24.0-14*progress)
		view.draw_polyline(PackedVector2Array([tip+Vector2(-5,-6),tip,tip+Vector2(5,-6)]),ink,2,true)

static func arrow(view,b:Dictionary)->void:
	var tip:Vector2=b.pos-Vector2(view.cam,0)
	view.draw_line(tip-Vector2(0,38),tip,Color(.55,.88,1,.89),2.6,true)
	view.draw_line(tip-Vector2(0,62),tip-Vector2(0,22),Color(.41,.78,1,.26),5,true)
	view.draw_colored_polygon(PackedVector2Array([tip+Vector2(0,4),tip+Vector2(-4,-6),tip+Vector2(4,-6)]),Color("#eafaff"))
