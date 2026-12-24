extends RefCounted
const Walker=preload("res://game/butcher_player_ink.gd")
const Venom=preload("res://game/venom_ink.gd")
const WorldInk = preload("res://game/world_ink.gd")
const Night = preload("res://game/night_butcher.gd")
const CELL := Vector2(192,176)
const ANCHOR := Vector2(96,158)

static func actor(v,e:Dictionary,feet:Vector2,tint:Color)->void:
	var name_key:="boss_night_butcher_motion"
	var row:=0
	var frame:=posmod(floori(v.model.elapsed*3.8),8)
	var face:int=e.facing
	var flurry:=Night.rapid_age(v.model,e)
	if e.wind>0.0:
		face=e.aim
		row=1 if e.boss_mode in ["chain","seeking_chain","hook_swing"] else (3 if e.boss_mode in ["slam","leap","knife"] else 0)
		frame=clampi(floori(8.0*(1.0-e.wind/e.windup)),0,7)
	elif e.has("leap_origin"):
		face=e.aim
		row=4
		frame=clampi(floori(3+float(e.leap_age)*5.0/Night.Leap.DURATION),3,7)
	elif not String(e.get("hook_phase","")).is_empty():
		face=e.aim
		row=2
		frame=e.hook_frame
	elif flurry>=0.0 and flurry+.000001<Night.RAPID_LIFE:
		face=e.aim
		var phase:=Night.rapid_phase(flurry)
		if phase<Night.RAPID_WINDUP:
			row=3
			frame=clampi(floori(8.0*phase/Night.RAPID_WINDUP),0,7)
		else:
			row=4
			frame=clampi(floori(8.0*(phase-Night.RAPID_WINDUP)/(Night.RAPID_PERIOD-Night.RAPID_WINDUP)),0,7)
	elif e.boss_cast_timer>0.0 and e.boss_cast not in ["chain","seeking_chain"]:
		face=e.aim
		row=2 if e.boss_cast in ["chain","seeking_chain","hook_swing"] else (4 if e.boss_cast in ["slam","leap","knife"] else 0)
		frame=clampi(floori(8.0*(1.0-e.boss_cast_timer/.46)),0,7)
	elif absf(e.motion_vx)>1 and e.rooted<=0 and e.mist_life<=0 and not e.falling and v.tex.has(Walker.KEY):
		var height:=WorldInk.height(e.h)
		var cycles:=float(e.get("walk_distance",0.0))/Walker.stride_length(height)
		Walker.paint(v,feet,height,1 if e.motion_vx>0 else -1,tint,Walker.walk_pose(cycles))
		return
	if e.rooted>0.0 and row==0: frame=0
	if e.boss_mode=="mist" and (e.wind>0 or e.mist_life>0):
		tint=tint.lerp(Color("#bbdfa9"),.35)
	var scale_px:float=WorldInk.height(e.h)/137.0
	var dest:=Rect2(feet-ANCHOR*scale_px,CELL*scale_px)
	# Negative size flips Godot's UVs but keeps the image at its original rect.
	if face<0: dest.size.x=-dest.size.x
	if v.tex.has(name_key):
		v.draw_texture_rect_region(v.tex[name_key],dest,Rect2(Vector2(frame,row)*CELL,CELL),tint)
	elif v.tex.has("boss_night_butcher"):
		v.draw_texture_rect(v.tex["boss_night_butcher"],dest,false,tint)

static func area(v,e:Dictionary)->void:
	var mode:String=e.boss_mode
	if not Night.COLORS.has(mode): return
	var c:Color=Night.COLORS[mode]
	var center:=Vector2(e.x-v.cam,e.y-2)
	var warm:bool=e.wind>0.0
	var part:=1.0-clampf(float(e.wind)/maxf(.01,e.windup),0.0,1.0)
	if mode=="leap":
		if not warm and not e.has("leap_goal") and e.boss_cast_timer<=0.0: return
		var goal:Vector2=e.get("leap_goal",Vector2(e.x,e.y))
		var left:=goal-Vector2(v.cam,3)
		var radius:=Night.Leap.RADIUS
		var ring:=PackedVector2Array()
		for j in 33:
			var a:=TAU*j/32.0
			ring.append(left+Vector2(cos(a)*radius,sin(a)*7))
		v.draw_colored_polygon(ring.slice(0,32),Color(c,.13+.14*part))
		v.draw_polyline(ring,Color(c,.86),2,true)
		for side in [-1,1]:
			var edge:=left+Vector2(side*radius,0)
			v.draw_line(edge,edge+Vector2(-side*6,-10),c,2,true)
		if not warm and not e.has("leap_goal"):
			var wave:=clampf(1.0-e.boss_cast_timer/.46,0,1)
			v.draw_arc(left,radius*wave,PI,TAU,32,Color(c,1.0-wave),3,true)
		return
	if mode in ["chain","seeking_chain"]:
		if not warm: return
		var origin:Vector2=Night.hook_hand(v.model,e,0)
		var aim:Vector2=e.aim_point-origin
		var direction:Vector2=aim.normalized()
		if direction==Vector2.ZERO: direction=Vector2(e.aim,0)
		var length:float=Night.HOOK_TRAVEL*v.model.segment_limit(origin,origin+direction*Night.HOOK_TRAVEL)
		var end:=origin+direction*length-Vector2(v.cam,0)
		origin=WorldInk.socket(v.foe_ink_feet(e),origin)-Vector2(v.cam,0)
		v.draw_dashed_line(origin,end,Color(c,.45+.48*part),2,8,true,true)
		var sigil:Vector2=e.aim_point-Vector2(v.cam,0)
		v.draw_arc(sigil,11.0-4.0*part,0,TAU,24,Color(c,.85),1.5,true)
		if mode=="seeking_chain":
			# Forked reticle distinguishes the steering cast without text or colour.
			for side in [-1,1]:
				v.draw_arc(sigil,17.0,side*PI*.5-.52,side*PI*.5+.52,8,c,2.4,true)
		return
	if mode in ["knife","hook_swing"]:
		if warm:
			var end:=center+Vector2(e.aim*Night.RADII[mode],0)
			v.draw_line(center,end,Color(c,.45+.4*part),2,true)
			v.draw_line(end,end-Vector2(0,10),Color(c,.85),2,true)
		elif e.boss_cast_timer>0.0:
			var sweep:=clampf(1-e.boss_cast_timer/.46,0,1)
			var start:float=-1.0+sweep
			var finish:float=.6+sweep
			if e.aim<0:
				start=PI-(.6+sweep)
				finish=PI-(-1.0+sweep)
			v.draw_arc(center-Vector2(0,38),Night.RADII[mode]*.75,start,finish,18,Color(c,1-sweep),3,true)
		return
	var radius:float=Night.RADII[mode]
	var active:bool=(mode=="mist" and e.mist_life>0.0) or (mode=="slam" and e.boss_cast_timer>0.0)
	if not warm and not active: return
	if mode=="mist" and active:
		Venom.fog(v,e,false)
		return
	var rim:=PackedVector2Array()
	for i in range(41):
		var rad:=TAU*i/40.0
		rim.append(center+Vector2(cos(rad)*radius,sin(rad)*9.0))
	v.draw_colored_polygon(rim.slice(0,40),Color(c,.12+.17*part))
	v.draw_polyline(rim,Color(c,.63+.30*part),1.8,true)
	for side in [-1,1]:
		var edge:=center+Vector2(side*radius,0)
		v.draw_line(edge,edge+Vector2(0,-10),Color(c,.78),1.7,true)
	if mode=="slam" and active:
		for j in [1,-1]:
			var dist:=radius*clampf(1.0-e.boss_cast_timer/.46,0.,1.)
			var k:=center+Vector2(dist*j,0)
			v.draw_line(k,k+Vector2(j*8,-12),Color(c,e.boss_cast_timer/.46),3.0,true)

static func chain_points(v,bolt:Dictionary)->PackedVector2Array:
	var e:Dictionary=bolt.source
	var physical:Vector2=Night.hook_hand(v.model,e,e.hook_frame)
	var hand:=WorldInk.socket(v.foe_ink_feet(e),physical)
	var tip:=WorldInk.socket(v.model.p,bolt.pos,v.player_pose_deform()) if bolt.phase=="reel" else WorldInk.free_tip(physical,hand,bolt.pos)
	var camera:=Vector2(v.cam,0)
	return PackedVector2Array([hand-camera,tip-camera])

static func chain(v,bolt:Dictionary)->void:
	var points:=chain_points(v,bolt)
	var from:=points[0]
	var to:=points[1]
	var length:=from.distance_to(to)
	if length<1.0: return
	var dir:Vector2=from.direction_to(to)
	var norm:=Vector2(-dir.y,dir.x)
	var phase:String=bolt.phase
	# Individually defined interlocking links, not a straight beam or a second
	# hook at the shoulder. Both endpoints follow the current animated poses.
	v.draw_line(from,to,Color("#332c2c"),3.6,true)
	var links:=clampi(ceili(length/7.0),1,68)
	for i in range(links):
		var mid:=from.lerp(to,(i+.5)/links)
		var long:=dir*(.49*length/links)
		var width:float=1.35 if i%2==0 else .60
		var link:=PackedVector2Array([mid-long,mid-long*.32+norm*width,mid+long*.38+norm*width,mid+long,mid+long*.35-norm*width,mid-long*.32-norm*width,mid-long])
		v.draw_polyline(link,Color("#d4c6a9") if i%2==0 else Color("#8d857b"),1.35,true)
	if v.tex.has("boss_night_butcher_hook"):
		# Draw around its cropped shaft socket; the released head is never
		# duplicated in the tracking frames of the character's atlas.
		var item:Texture2D=v.tex["boss_night_butcher_hook"]
		var size:Vector2=item.get_size()*(WorldInk.height(42)/item.get_width())
		var sign_x:float=-1.0 if dir.x<0.0 else 1.0
		# Mirror horizontally like the actor; simply rotating by PI would
		# flip the curved point upside-down when throwing to the left.
		v.draw_set_transform(to+Vector2(0,v._world_draw_y),(dir*sign_x).angle(),Vector2(sign_x,1))
		v.draw_texture_rect(item,Rect2(-size*Vector2(.033,.367),size),false)
		v.draw_set_transform(Vector2(0,v._world_draw_y))
	else:
		v.draw_polyline(PackedVector2Array([to-dir*11+norm*6,to+dir*4,to+dir*7-norm*5,to+dir*2-norm*8]),Color("#ffe3a7"),2.8,true)
	if bolt.get("seeking",false) and phase=="out":
		v.draw_arc(to,7.0,0,TAU,14,Color("#edabff"),1.7,true)
	if phase=="reel" and float(bolt.clock)<.09:
		v.draw_arc(to,6.0+float(bolt.clock)*50.0,0,TAU,16,Color(1,.78,.45,.75*(1.-float(bolt.clock)/.09)),1.6,true)
