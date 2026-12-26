extends RefCounted
## A committed jump, not a homing teleport. The marked landing never follows
## the player. Only take off when the full swept body can reach real ground.
const DISTANCE := 188.0
const HEIGHT := 88.0
const DURATION := .65
const RADIUS := 79.0
const MAX_FEET_DELTA := 34.0
const STUN := 1.0

static func point(start:Vector2,goal:Vector2,t:float)->Vector2:
	return start.lerp(goal,t)-Vector2(0,4.0*HEIGHT*t*(1.0-t))

static func clear_step(r,a:Vector2,b:Vector2)->bool:
	var rect:=Rect2(Vector2(minf(a.x,b.x)-17.0,minf(a.y,b.y)-56.0),Vector2(absf(a.x-b.x)+34.0,absf(a.y-b.y)+55.0))
	for solid:Rect2 in r.combat_solids:
		if rect.intersects(solid): return false
	var crossing=r.world.crossing(r.stage)
	var gap=r.world.short_gap(r.stage)
	for x in [a.x,(a.x+b.x)*.5,b.x]:
		if (gap and gap.inside(x)) or (crossing.inside(x) and not crossing.ready_to_walk()): return false
	return b.y<=r.floor_y_at(b.x)+1.0

static func destination(r,e:Dictionary)->Vector2:
	var start:=Vector2(e.x,e.y)
	if absf(start.y-r.floor_y_at(start.x))>1.0 or e.rooted>0.0: return Vector2.INF
	var delta:=clampf(r.p.x-start.x,-DISTANCE-32.0,DISTANCE+32.0)
	var x:=clampf(start.x+delta-signf(delta)*32.0,maxf(20.0,e.home-r.FOE_LEASH+1.0),minf(r.width()-20.0,e.home+r.FOE_LEASH-1.0))
	if e.hp<=e.max_hp*.5 and absf(r.p.x-start.x)>=175.0:
		x=clampf(r.p.x,maxf(20.0,e.home-r.FOE_LEASH+1.0),minf(r.width()-20.0,e.home+r.FOE_LEASH-1.0))
	var goal:=Vector2(x,r.floor_y_at(x))
	if absf(goal.y-start.y)>46.0 or absf(goal.x-start.x)<16.0: return Vector2.INF
	var prev:=start
	for i in range(1,21):
		var next:=point(start,goal,i/20.0)
		if not clear_step(r,prev,next): return Vector2.INF
		prev=next
	return goal

static func cancel(e:Dictionary)->void:
	if e.has("leap_goal") and e.boss_mode=="leap":
		e.boss_mode=""
		e.boss_cast=""
		e.boss_cast_timer=0.0
		e.wind=0.0
	e.erase("leap_goal")
	if e.has("leap_origin"):
		e.erase("leap_origin")
		e.erase("leap_age")
		e.falling=true
		e.motion_vy=0.0
		e.drop_y=NAN

static func begin(r,e:Dictionary)->void:
	# Geometry may have changed since the tell. Don't silently retarget.
	if not e.has("leap_goal") or e.rooted>0.0:
		cancel(e)
		return
	e.leap_origin=Vector2(e.x,e.y)
	e.leap_age=0.0

static func advance(r,e:Dictionary,dt:float)->bool:
	if not e.has("leap_origin"): return false
	# A frost-root interrupts an active leap just like a grab or stun.
	# Drop at the existing position, with no remaining offensive landing.
	if e.rooted>0.0:
		cancel(e)
		r.foe_air(e,e.x,dt,false)
		return true
	var start:Vector2=e.leap_origin
	var goal:Vector2=e.leap_goal
	var old_t:=clampf(float(e.leap_age)/DURATION,0.0,1.0)
	e.leap_age=minf(DURATION,float(e.leap_age)+dt)
	var new_t:=clampf(float(e.leap_age)/DURATION,0.0,1.0)
	var steps:=maxi(1,ceili((new_t-old_t)*20.0))
	for i in range(1,steps+1):
		var next:=point(start,goal,lerpf(old_t,new_t,float(i)/steps))
		if not clear_step(r,Vector2(e.x,e.y),next):
			cancel(e)
			return true
		e.x=next.x
		e.y=next.y
	if new_t>=1.0:
		e.erase("leap_origin")
		e.erase("leap_age")
		e.erase("leap_goal")
		e.boss_cast_timer=.46
		e.cooldown=maxf(e.cooldown,.90)
		r.audio_cue.emit("night_slam")
		if r.hp>0.0 and not r.combat_hit_blocked() and absf(r.p.x-goal.x)<=RADIUS and absf(r.p.y-goal.y)<=MAX_FEET_DELTA and r.clear_line(goal-Vector2(0,28),r.p-Vector2(0,30)):
			r.take_hit(e)
			if r.hp>0.0: r.stun_on_night_impact(STUN)
	return true
