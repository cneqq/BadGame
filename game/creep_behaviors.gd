extends RefCounted
## Only the five ordinary species. Health, navigation, rewards, and elite
## modifiers stay with Run; this module owns a cast only from tell to impact.
const KINDS := {
	"creature_moth":["moth","bolt"], "creature_ram":["ram","charge"],
	"creature_mole":["mole","dig"], "creature_bird":["bird","bolt"],
	"creature_toad":["toad","slam"],
}
const Targets:=preload("res://game/human_ally_enemy.gd")
const MothDive := preload("res://game/moth_dive.gd")
const SpitPath := preload("res://game/poison_spit_path.gd")
const TELL := {"moth":.64,"ram":.65,"mole":.67,"bird":.62,"toad":.84}
const MOVE := {"moth":.34,"ram":.34,"mole":.30}
const IMPACT_RADII := {"mole":42.0,"toad":51.0}
const MOTH_MIN_RUN:=27.0
const MOLE_BACK:=34.0
const MOLE_FOOT:=17.0 # Same horizontal footprint as Run.foe_slide.
const STOMP_RADIUS := 88.0
const WIDE_FAN := [-.42,-.21,0.0,.21,.42]
const FEATHER_SPEED := 390.0
const FEATHER_LIFE := 1.05
const FAN := [-.19,0.0,.19]
const POOL_TIME := 2.4
const POOL_DELAY := .20
const POOL_STEP := .65
const POOL_TICKS := 3
const MAX_POOLS := 12
const POLLEN_RADIUS := 57.0
const LEAP_RADIUS := 72.0
const LEAP_HEIGHT := 78.0

static func mode(e: Dictionary) -> String:
	if e.get("is_boss",false): return ""
	var spec: Array=KINDS.get(e.get("sprite",""),[])
	return spec[0] if not spec.is_empty() and e.get("style","")==spec[1] else ""

static func session(e:Dictionary) -> Dictionary:
	return e.get("creep_cast",{})

static func _ratio(cast:Dictionary) -> float:
	return clampf(float(cast.get("age",0.0))/maxf(.001,float(cast.get("duration",1.0))),0.0,1.0)

static func hover_bonus(e:Dictionary) -> float:
	var a:=session(e)
	if a.get("kind")!="moth" or a.get("phase")!="tell": return 0.0
	return float(a.route.rise)*smoothstep(0.0,1.0,_ratio(a))

static func _spot(r,e:Dictionary,x:float) -> Vector2:
	# Ground creeps lock a readable footprint on their current level. A
	# ladder and switch in floor remains the ordinary navigation's job.
	var rail_map=r.foe_support(e)
	var safe_x := clampf(x,maxf(19.0,e.home-r.FOE_LEASH),minf(r.width()-19.0,e.home+r.FOE_LEASH))
	if rail_map!=null:
		var deck:Rect2=rail_map
		safe_x=clampf(safe_x,deck.position.x+7.0,deck.end.x-7.0)
		return Vector2(safe_x,deck.position.y)
	return Vector2(safe_x,r.floor_y_at(safe_x))

static func _mole_safe(r,e:Dictionary,spot:Vector2) -> bool:
	var start:=Vector2(e.x,e.y)
	if spot.x<19.0 or spot.x>r.width()-19.0: return false
	var lane:int=r.support_id(start.x,start.y)
	if lane<0 or r.support_id(spot.x,spot.y)!=lane: return false
	if lane<r.combat_solids.size():
		var deck:Rect2=r.combat_solids[lane]
		if spot.x-MOLE_FOOT<deck.position.x or spot.x+MOLE_FOOT>deck.end.x: return false
	# Match solid-body clearance at the footprint, in addition to the burrow ray.
	for rock:Rect2 in r.rocks():
		if spot.x+MOLE_FOOT>rock.position.x and spot.x-MOLE_FOOT<rock.end.x and spot.y>rock.position.y+.06 and spot.y-45.0<rock.end.y:
			return false
	return r.clear_line(start-Vector2(0,18),spot-Vector2(0,18))

static func _mole_plan(r,e:Dictionary) -> Dictionary:
	var feet:Vector2=Targets.feet(r,e)
	var facing:float=1.0 if Targets.facing(r,e)>=0 else -1.0
	var back_x:=feet.x-facing*MOLE_BACK
	var back:=_spot(r,e,back_x)
	if absf(back.x-back_x)<.06 and _mole_safe(r,e,back): return {"spot":back,"rear":true}
	# Fall back to the old marked lane, or stay on the original footing if
	# that route is blocked too. An unsafe/restricted target never teleports.
	var front:=_spot(r,e,feet.x)
	if _mole_safe(r,e,front): return {"spot":front,"rear":false}
	var origin:=Vector2(e.x,e.y)
	if _mole_safe(r,e,origin): return {"spot":origin,"rear":false}
	return {}

static func begin(r, e:Dictionary, target:Vector2,followup:=false) -> bool:
	var kind:=mode(e)
	if kind.is_empty(): return false
	if e.rooted>0.0: return true
	var aim := 1.0 if Targets.feet(r,e).x>=e.x else -1.0
	e.aim=int(aim)
	e.facing=int(aim)
	e.windup=maxf(e.windup,float(TELL[kind]))
	e.wind=e.windup
	e.aim_point=target
	var spot:=_spot(r,e,Targets.feet(r,e).x)
	var rear:=false
	if kind=="mole":
		var plan:=_mole_plan(r,e)
		if plan.is_empty():
			e.wind=0.0
			e.cooldown=maxf(e.cooldown,e.recovery)
			return true
		spot=plan.spot
		rear=plan.rear
	if kind=="ram":
		var reach:=float(430 if r.stage==0 else 470)*float(MOVE.ram)
		spot=_spot(r,e,e.x+aim*reach)
	var dive:Dictionary={}
	if kind=="moth":
		if r.difficulty==r.Challenge.HARD: spot=_spot(r,e,Targets.aimed(r,e,r.foe_center(e),340).x)
		# Directly underneath a moth shouldn't quietly turn its attack into
		# a vertical drop. Select a side once, with enough space to telegraph.
		if absf(spot.x-e.x)<MOTH_MIN_RUN:
			spot=_spot(r,e,e.x+aim*MOTH_MIN_RUN)
			if absf(spot.x-e.x)<MOTH_MIN_RUN-.06: spot=_spot(r,e,e.x-aim*MOTH_MIN_RUN)
		if absf(spot.x-e.x)>=MOTH_MIN_RUN-.06: dive=MothDive.plan(r,e,spot,target)
		if dive.is_empty():
			e.wind=0.0
			e.cooldown=maxf(e.cooldown,e.windup+float(MOVE.moth)+float(e.recovery))
			return true
		spot=dive.feet
	e.creep_cast={"kind":kind,"phase":"tell","age":0.0,"duration":e.windup,
		"start":Vector2(e.x,e.y),"spot":spot,"aim":target,"spent":false,
		"terrain":absf(e.y-r.floor_y_at(e.x))<=.08,"rear":rear}
	# Count successful preparations only. A missed charge retry is the same attack.
	var alternate:bool=int(e.get("attack_count",0))%2==1
	var variant:=int(e.get("attack_count",0))%3
	if not followup: e.attack_count=int(e.get("attack_count",0))+1
	var action:Dictionary=e.creep_cast
	if kind=="ram" and alternate and absf(Targets.feet(r,e).x-e.x)<=STOMP_RADIUS:
		action.kind="stomp"
		action.spot=action.start
		action.duration=.84
	elif kind=="mole":
		action.radius=64.0 if alternate else IMPACT_RADII.mole
		if alternate: action.duration=.82
	elif kind=="bird":
		action.angles=WIDE_FAN if alternate else FAN
		if alternate: action.duration=.78
	e.wind=action.duration
	if kind=="moth":
		action.route=dive
		action.double_dive=variant==1 and not followup
		action.pollen=variant==2 and not followup
		if followup: action.duration=.58
		if action.pollen: action.duration=.8
		e.wind=action.duration
	if kind=="toad":
		var cast:Dictionary=action
		var origin:Vector2=r.foe_center(e)+Vector2(aim*7.0,-6.0)
		var floor:float=r.floor_y_at(spot.x)
		var aim_y:=floor
		if Targets.grounded(r,e) and absf(spot.x-Targets.feet(r,e).x)<.12: aim_y=minf(floor,Targets.feet(r,e).y)
		cast.origin=origin
		# Aim slightly into the surface, then report first actual collision.
		cast.target=Vector2(spot.x,aim_y+.4)
		if variant==1 and _can_leap(r,e,spot):
			cast.kind="leap"
			cast.duration=.86
		else:
			cast.triple=variant!=0
			if cast.triple: cast.duration=1.02
			_plan_spit(r,cast)
		e.wind=cast.duration
	return true

static func _plan_spit(r,a:Dictionary) -> void:
	a.shots=[]
	for dx in ([-110.0,0.0,110.0] if a.triple else [0.0]):
		var target:Vector2=a.target
		if dx!=0:
			target.x=clampf(target.x+dx,1,r.width()-1)
			target.y=r.floor_y_at(target.x)+.4
			for deck:Rect2 in r.combat_solids:
				if absf(deck.position.y-a.target.y)<2 and target.x>=deck.position.x and target.x<=deck.end.x:
					target.y=deck.position.y+.4
		a.shots.append({"target":target,"preview":SpitPath.trace(r,a.origin,target,0,1)})

static func _can_leap(r,e:Dictionary,spot:Vector2) -> bool:
	if not _mole_safe(r,e,spot): return false
	var start:=Vector2(e.x,e.y)
	var prev:=start
	for i in range(1,13):
		var t:=i/12.0
		var point:=start.lerp(spot,t)-Vector2(0,LEAP_HEIGHT*sin(PI*t))
		for dx in [-16,0,16]:
			var head:=point+Vector2(dx,-54)
			if not r.clear_line(prev+Vector2(dx,-54),head) or not r.clear_line(head,point+Vector2(dx,-2)): return false
		prev=point
	return true

# One readable second attempt, never a loop. A collision, frozen cast or
# target who left the lane gets ordinary recovery instead. An immune player
# still counts as a contacted target; repeated attempts are for clean misses.
static func _ram_retry(r,e:Dictionary,a:Dictionary) -> bool:
	if a.spent or a.get("retry",false): return false
	var gap:float=Targets.feet(r,e).x-e.x
	if absf(gap)<33.0 or absf(gap)>float(e.range)+24.0 or absf(Targets.feet(r,e).y-e.y)>42.0: return false
	if not r.clear_line(r.foe_center(e),Targets.point(r,e)): return false
	var aim:=int(signf(gap))
	var reach:=float(430 if r.stage==0 else 470)*float(MOVE.ram)
	var spot:=_spot(r,e,e.x+aim*reach)
	if absf(spot.x-e.x)<33.0: return false
	e.facing=aim
	e.aim=aim
	a.aim=Targets.point(r,e)
	a.phase="tell"
	a.age=0.0
	a.duration=e.windup
	a.start=Vector2(e.x,e.y)
	a.spot=spot
	a.terrain=absf(e.y-r.floor_y_at(e.x))<=.08
	a.retry=true
	e.wind=e.windup
	e.charge_timer=0.0
	return true

static func _fall_if_unsupported(r,e:Dictionary,direction:float) -> void:
	if e.y<r.floor_y_at(e.x)-.06 and r.foe_support(e)==null:
		e.falling=true
		e.motion_vy=0.0
		e.drop_y=NAN
		e.drop_dir=direction

static func _end(r,e:Dictionary) -> void:
	var returning_flyer:bool=session(e).get("phase")=="recall"
	e.erase("creep_cast")
	e.wind=0.0
	e.charge_timer=0.0
	if not returning_flyer: e.cooldown=maxf(e.cooldown,e.recovery)
	_fall_if_unsupported(r,e,e.aim)

static func cancel(r,e:Dictionary) -> void:
	if not session(e).is_empty(): _end(r,e)

static func advance(r, e:Dictionary, dt:float) -> bool:
	var a:=session(e)
	if a.is_empty(): return false
	if e.rooted>0.0 or e.returning or e.falling or not is_nan(float(e.ladder_exit)):
		cancel(r,e)
		return false
	var kind:String=a.kind
	a.age=minf(float(a.age)+(r.attack_clock(dt) if a.phase=="tell" else dt),float(a.duration))
	var t:=_ratio(a)
	if a.phase=="tell":
		e.wind=maxf(0.0,float(a.duration)-a.age)
		if r.difficulty==r.Challenge.HARD and e.wind>.20:
			if kind=="ram":
				var dir:int=1 if Targets.feet(r,e).x>=e.x else -1
				if dir!=e.aim and absf(Targets.feet(r,e).x-e.x)>12:
					e.aim=dir
					e.facing=dir
					a.spot=_spot(r,e,e.x+dir*(430 if r.stage==0 else 470)*MOVE.ram)
			elif kind=="mole":
				var plan:=_mole_plan(r,e)
				if not plan.is_empty(): a.spot=plan.spot
			elif kind=="bird":
				a.aim=Targets.aimed(r,e,r.foe_center(e),390)
			elif kind=="toad":
				var x:float=Targets.aimed(r,e,a.origin,380).x
				var y:float=r.floor_y_at(x)
				for deck:Rect2 in r.combat_solids:
					if absf(deck.position.y-Targets.feet(r,e).y)<2 and x>=deck.position.x and x<=deck.end.x: y=deck.position.y
				a.target=Vector2(x,y+.4)
				_plan_spit(r,a)
		if kind=="moth":
			var origin:Vector2=a.start
			var wave:=sin(t*TAU)*(13.0+5.0*sin(t*PI))
			var orbit:=_spot(r,e,origin.x-float(e.aim)*wave)
			_move_x(r,e,orbit.x,dt)
			if e.falling:
				_end(r,e)
				return true
		if t<1.0: return true
		if kind=="moth":
			if absf(e.x-Vector2(a.route.from).x)>.12 or MothDive.limit(r,a.route.origin,a.route.from)<1.0:
				_end(r,e)
				return true
			a.phase="move"
			a.age=0.0
			a.duration=MOVE.moth
			a.dive_center=a.route.from
			return true
		if kind=="bird":
			_bird(r,e,a.aim,a.angles)
			_end(r,e)
			return true
		if kind=="stomp":
			for dx in [-65,0,65]:
				_effect(r,"creep_dust",Vector2(a.spot)+Vector2(dx,0),.38)
			if _ground_has(r,a.spot,STOMP_RADIUS,a.terrain,e): Targets.hit(r,e,e)
			_end(r,e)
			return true
		if kind=="leap":
			a.phase="move"
			a.age=0.0
			a.duration=.48
			return true
		if kind=="toad":
			# Released projectiles outlive an interrupted cast.
			a.phase="flight"
			a.age=0.0
			a.duration=SpitPath.DURATION
			for shot in a.shots:
				r.bolts.append({"kind":"creep_spit","pos":a.origin,"source":e,
					"vel":Vector2(shot.target)-Vector2(a.origin),"origin":a.origin,
					"target":shot.target,"age":0.0})
				Targets.stamp(r.bolts.back(),e)
			return true
		a.phase="move"
		a.age=0.0
		a.duration=MOVE[kind]
		a.start=Vector2(e.x,e.y)
		a.last=r.foe_center(e)
		if kind=="ram": e.charge_timer=a.duration
		return true

	if a.phase=="flight":
		if t>=1.0: _end(r,e)
		return true

	if kind=="leap":
		e.x=lerpf(a.start.x,a.spot.x,t)
		var baseline:=lerpf(a.start.y,a.spot.y,t)
		e.y=r.floor_y_at(e.x) if a.terrain else baseline
		a.lift=e.y-baseline+LEAP_HEIGHT*sin(PI*t)
		if t>=1:
			_effect(r,"creep_spit_splash",a.spot,.30)
			if _ground_has(r,a.spot,LEAP_RADIUS,a.terrain,e):
				var before:float=r.hp
				Targets.hit(r,e,e)
				if Targets.id(e)==0 and r.hp<before: r.stun_on_night_impact(.38)
			_end(r,e)
		return true
	if kind=="moth": return _advance_moth(r,e,a,t,dt)

	var start:Vector2=a.start
	var spot:Vector2=a.spot
	var at:=lerpf(start.x,spot.x,t)
	var blocked:=_move_x(r,e,at,dt)
	if kind=="ram": e.charge_timer=maxf(.0001,float(a.duration)-float(a.age))
	if blocked or e.falling:
		if kind in ["ram","mole"]: _effect(r,"creep_dust",Vector2(e.x,e.y),.33)
		_end(r,e)
		return true
	if kind=="ram":
		var center:Vector2=r.foe_center(e)
		var prev:Vector2=a.last
		var goal:Vector2=Targets.point(r,e)
		if not a.spent and _sweep_has(r,prev,center,goal,33.0):
			a.spent=true
			Targets.hit(r,e,e)
		a.last=center
	if t<1.0: return true
	if kind=="ram" and _ram_retry(r,e,a): return true
	if kind=="mole" and absf(e.x-spot.x)<=2.0 and absf(e.y-spot.y)<=2.5 and _mole_safe(r,e,spot):
		_effect(r,"creep_dust",spot,.46)
		if _ground_has(r,spot,a.radius,a.terrain,e):
			Targets.hit(r,e,e)
	_end(r,e)
	return true

static func _advance_moth(r,e:Dictionary,a:Dictionary,t:float,dt:float) -> bool:
	if a.phase=="recall":
		var from:Vector2=a.recall_from
		var blocked:=MothDive.fly(r,e,a,from.lerp(a.route.origin,t),dt)
		if blocked or t>=1.0:
			_end(r,e)
			if not blocked and a.double_dive and not e.falling and absf(Targets.feet(r,e).x-e.x)<=e.range+60:
				begin(r,e,Targets.point(r,e),true)
		return true
	var last:Vector2=a.dive_center
	var from:Vector2=a.route.from
	var want:=from.lerp(a.route.to,t)
	var stopped:=MothDive.fly(r,e,a,want,dt)
	var goal:Vector2=Targets.point(r,e)
	if not a.spent and _sweep_has(r,last,a.dive_center,goal,30.0):
		a.spent=true
		Targets.hit(r,e,e)
	if t<1.0 and not stopped: return true
	if a.pollen and not stopped:
		while r.creep_pools.size()>=MAX_POOLS: r.creep_pools.pop_front()
		r.creep_pools.append({"pollen":true,"pos":a.dive_center,"life":POOL_TIME,"ticks":0,"next":.32,
			"hit":{"style":"pollen","damage_min":e.damage_min*.32,"damage_max":e.damage_max*.32}})
		Targets.stamp(r.creep_pools.back(),e)
	# Return to the launch side without another damaging sweep. Recovery
	# is concurrent with recall, exactly as with the old moth dive.
	a.phase="recall"
	a.age=0.0
	a.duration=.34
	a.recall_from=a.dive_center
	e.cooldown=maxf(e.cooldown,e.recovery)
	return true

static func _move_x(r,e:Dictionary,at:float,dt:float,track_ground:bool=true) -> bool:
	var dx:float=at-e.x
	if absf(dx)>.01 and r.foe_slide(e,dx,dt): return true
	if track_ground: _fall_if_unsupported(r,e,signf(dx))
	return e.falling

static func _sweep_has(r,a:Vector2,b:Vector2,goal:Vector2,radius:float) -> bool:
	var nearest:=a if a.distance_squared_to(b)<.00001 else Geometry2D.get_closest_point_to_segment(goal,a,b)
	return nearest.distance_to(goal)<=radius and r.clear_line(nearest,goal)

static func _ground_has(r,spot:Vector2,radius:float,terrain:bool,target:Dictionary={}) -> bool:
	var feet:Vector2=Targets.feet(r,target)
	if not feet.is_finite(): return false
	if absf(feet.x-spot.x)>radius: return false
	var contact:float=r.floor_y_at(feet.x) if terrain else spot.y
	if absf(contact-spot.y)>28.0 or absf(feet.y-contact)>13.0: return false
	return r.clear_line(spot-Vector2(0,12),feet-Vector2(0,26))

static func _effect(r,kind:String,at:Vector2,life:float) -> void:
	r.effects.append({"kind":kind,"pos":at,"life":life,"amount":0})

static func _bird(r,e:Dictionary,target:Vector2,angles:Array) -> void:
	# Each feather is drawn/blocked independently. The whole cast shares
	# one damage receipt, so overlapping projectiles never burst-hit.
	var origin:Vector2=r.foe_center(e)
	var dir:=(target-origin).normalized()
	if dir.is_zero_approx(): dir=Vector2(e.aim,0)
	var volley := {"spent":false}
	for angle in angles:
		r.bolts.append({"kind":"creep_feather","pos":origin,"vel":dir.rotated(angle)*FEATHER_SPEED,
			"source":e,"life":FEATHER_LIFE,"volley":volley})
		Targets.stamp(r.bolts.back(),e)

static func feather(r,bolt:Dictionary,dt:float) -> bool:
	var tail:Vector2=bolt.pos
	var head:Vector2=tail+Vector2(bolt.vel)*minf(dt,bolt.life)
	bolt.life-=dt
	var wall:float=r.segment_limit(tail,head)
	var end:=tail.lerp(head,wall)
	bolt.pos=end
	var goal := Targets.point(r,bolt)
	if not goal.is_finite(): return true
	if _sweep_has(r,tail,end,goal,18.0):
		if not bolt.volley.spent:
			bolt.volley.spent=true
			Targets.hit(r,bolt.source,bolt)
		return true
	return wall<1.0 or bolt.life<=0.0 or end.y>r.floor_y_at(end.x) or end.x<0.0 or end.x>r.width()

static func spit(r,bolt:Dictionary,dt:float) -> bool:
	var before:=float(bolt.age)/SpitPath.DURATION
	bolt.age=minf(SpitPath.DURATION,float(bolt.age)+dt)
	var after:=float(bolt.age)/SpitPath.DURATION
	var contact:=SpitPath.trace(r,bolt.origin,bolt.target,before,after)
	bolt.pos=contact.pos
	bolt.vel=contact.vel
	if contact.blocked:
		_effect(r,"creep_spit_splash",contact.pos,.30)
		if contact.land: _add_pool(r,bolt.source,contact.pos,contact.terrain,contact.support,bolt)
		return true
	return after>=1.0

static func _add_pool(r,e:Dictionary,spot:Vector2,terrain:bool,support:Rect2=Rect2(),target:Dictionary={}) -> void:
	# Each spit in the same volley leaves an independent pool.
	while r.creep_pools.size()>=MAX_POOLS: r.creep_pools.pop_front()
	var bounds:=Vector2(spot.x-IMPACT_RADII.toad,spot.x+IMPACT_RADII.toad)
	bounds.x=maxf(bounds.x,0.0)
	bounds.y=minf(bounds.y,r.width())
	if not terrain and support.has_area():
		bounds.x=maxf(bounds.x,support.position.x)
		bounds.y=minf(bounds.y,support.end.x)
	r.creep_pools.append({"owner":e.combat_id,"pos":spot,"terrain":terrain,"life":POOL_TIME,
		"bounds":bounds,"next":POOL_DELAY,"ticks":0,
		"hit":{"style":"poison","damage_min":e.damage_min*.43,"damage_max":e.damage_max*.43}})
	Targets.stamp(r.creep_pools.back(),target)

static func tick_pools(r,dt:float) -> void:
	for i in range(r.creep_pools.size()-1,-1,-1):
		var pool:Dictionary=r.creep_pools[i]
		pool.life-=dt
		if pool.life<=0.0:
			r.creep_pools.remove_at(i)
			continue
		pool.next=maxf(0.0,pool.next-dt)
		if pool.get("pollen",false):
			var center:=Targets.point(r,pool)
			if center.is_finite() and pool.next<=0 and pool.ticks<POOL_TICKS and center.distance_to(pool.pos)<=POLLEN_RADIUS and r.clear_line(pool.pos,center):
				pool.ticks+=1
				pool.next=POOL_STEP
				Targets.hit(r,pool.hit,pool)
			continue
		var bounds:Vector2=pool.bounds
		if pool.next<=.00001 and pool.ticks < POOL_TICKS and Targets.feet(r,pool).x>=bounds.x and Targets.feet(r,pool).x<=bounds.y and _ground_has(r,pool.pos,float(IMPACT_RADII.toad),pool.terrain,pool):
			pool.ticks+=1
			pool.next=POOL_STEP
			Targets.hit(r,pool.hit,pool)
