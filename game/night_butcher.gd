extends RefCounted
## PvE final boss. Latching stuns during the pull; only a completed pull
## extends that stun by one second and starts the two-second cleaver flurry.
const Leap = preload("res://game/night_leap.gd")
const SEEK_TIME := .48
const SEEK_TURN_RATE := 1.42 # radians/second, never reverses after a dodge
const HOOK_CAST_RANGE := 475.0
const HOOK_TRAVEL := 555.0
const SPEC := {"name":"Ночной мясник","sprite":"boss_night_butcher","source":"Original Boss",
	"hp":4000.0,"mana":0.0,"damage_min":28.0,"damage_max":35.0,"xp":115,"x":0.0,
	"speed":88.0,"range":HOOK_CAST_RANGE,"h":116.0,"hover":0.0,"style":"night_butcher","windup":0.78,"recovery":1.20}
const RADII := {"slam":101.0,"mist":117.0,"knife":112.0,"hook_swing":116.0}
const CAST_TIME := {"chain":.55,"seeking_chain":.69,"leap":.57,"slam":.62,"mist":.80,"knife":.31,"hook_swing":.37}
const LABEL := {"chain":"Цепной захват","seeking_chain":"Ищущий крюк","leap":"Прыжок мясника","slam":"Раскол земли","mist":"Мёртвый туман","knife":"Удар ножом","hook_swing":"Удар крюком"}
const COLORS := {"chain":Color("#ffc78f"),"seeking_chain":Color("#e591ff"),"leap":Color("#ffac66"),"slam":Color("#ff9d71"),"mist":Color("#bbdf7b"),"knife":Color("#ffd098"),"hook_swing":Color("#ffc78f")}
const MIST_LIFE := 1.55
const REEL_TIME := 0.30
const STUN_TIME := 1.0
const RAPID_WINDUP := .16
const RAPID_LIFE := 2.0
const RAPID_STRIKES := 3
const RAPID_PERIOD := RAPID_LIFE/float(RAPID_STRIKES)
const RAPID_RANGE := 102.0
const RAPID_HEIGHT := 58.0
const STANDOFF := 60.0
const HOOK_SPEED := 595.0
const RETURN_SPEED := 1100.0
# Chain socket measured from the exact release/recovery sprites; frame cells
# are 192×176 and the feet pivot in the painted atlas is (96,158).
const GRIP := [Vector2(115,109),Vector2(107,108),Vector2(99,107),Vector2(91,106),Vector2(83,106),Vector2(77,106),Vector2(72,107),Vector2(70,108)]

static func hook_hand(r,e:Dictionary,frame:int)->Vector2:
	var offset:Vector2=(GRIP[clampi(frame,0,7)]-Vector2(96,158))*(float(e.h)/137.0)
	offset.x*=float(e.aim)
	return Vector2(e.x,e.y-r.foe_hover(e))+offset

static func release(r,e:Dictionary)->void:
	var mode:String=e.boss_mode
	e.boss_cast=mode
	if mode in ["chain","seeking_chain"]:
		e.pursue_until=r.elapsed+3.8
		e.chain_count=int(e.get("chain_count",0))+1
	e.boss_cast_count+=1
	e.boss_cast_timer=0.46
	e.cooldown=1.5 if mode=="slam" else (2.12 if mode=="mist" else 1.72)
	r.audio_cue.emit("swing" if mode in ["knife","hook_swing","leap"] else ("night_chain" if mode=="seeking_chain" else "night_"+mode))
	if mode in ["knife","hook_swing"]:
		e.cooldown=.64
		var forward:float=(r.p.x-e.x)*e.aim
		if forward>=-10 and forward<=RADII[mode] and absf(r.p.y-e.y)<RAPID_HEIGHT and r.clear_line(r.foe_center(e),r.p-Vector2(0,30)):
			r.take_hit(e)
		return
	match mode:
		"chain","seeking_chain":
			var origin:Vector2=hook_hand(r,e,0)
			var direction:Vector2=origin.direction_to(e.aim_point)
			if direction.length_squared()<.001: direction=Vector2(e.aim,0)
			e.hook_phase="out"
			e.hook_frame=0
			r.bolts.append({"pos":origin,"vel":direction*HOOK_SPEED,"life":HOOK_TRAVEL/HOOK_SPEED,"source":e,"kind":"night_chain","origin":origin,"phase":"out","clock":0.0,"seeking":mode=="seeking_chain"})
		"leap":
			Leap.begin(r,e)
		"slam":
			if absf(r.p.x-e.x)<=RADII.slam and absf(r.p.y-e.y)<35 and r.clear_line(r.foe_center(e),r.p-Vector2(0,30)):
				r.take_hit(e)
		"mist":
			e.mist_life=MIST_LIFE
			e.mist_tick=0.0

# Called after common leash/grounding logic. It does not replace navigation for
# other creatures, nor can the boss pull a player through solid geometry.
static func rapid_age(r,e:Dictionary)->float:
	return r.attack_clock(r.elapsed-float(e.rapid_started_at)) if e.has("rapid_started_at") else -1.0

static func rapid_phase(age:float)->float:
	var cycle:=floori((age+.000001)/RAPID_PERIOD)
	return maxf(0.0,age-cycle*RAPID_PERIOD)

static func rapid(r,e:Dictionary,dt:float)->bool:
	var age:=rapid_age(r,e)
	if age<0.0: return false
	if age+.000001>=RAPID_LIFE:
		e.erase("rapid_started_at")
		e.cooldown=maxf(float(e.cooldown),.8)
		e.boss_mode=""
		return true
	# Swing 3 times (1.5/s), facing the landing spot. After the first second
	# the player can dodge, and only the active contact window can deal damage.
	var clock:=rapid_phase(age)
	if clock+.000001>=RAPID_WINDUP and clock-r.attack_clock(dt)+.000001<RAPID_WINDUP:
		var forward:float=(r.p.x-e.x)*e.aim
		r.audio_cue.emit("swing")
		if forward>=-6.0 and forward<=RAPID_RANGE and absf(r.p.y-e.y)<=RAPID_HEIGHT and r.clear_line(r.foe_center(e),r.p-Vector2(0,30)):
			r.take_hit(e)
	return true

static func tick(r,e:Dictionary,dt:float)->void:
	if e.returning or not e.alert:
		Leap.cancel(e)
		e.erase("rapid_started_at")
		e.wind=0.0
		e.mist_life=0.0
		if e.falling: return
		if not e.rooted>0.0:
			if not r.foe_return_route(e,dt) and absf(e.x-e.home)>3.0:
				e.facing=1 if e.home>e.x else -1
				r.foe_walk(e,e.home,dt)
		return
	if Leap.advance(r,e,dt) or rapid(r,e,dt): return
	# The casting hand stays extended until the hook is physically back.
	if not String(e.get("hook_phase","")).is_empty(): return
	if float(e.get("mist_life",0.0))>0.0:
		e.mist_life=maxf(0.0,e.mist_life-dt)
		e.mist_tick=maxf(0.0,e.mist_tick-dt)
		if e.mist_tick<=0.0:
			e.mist_tick=.72
			if absf(r.p.x-e.x)<=RADII.mist and absf(r.p.y-e.y)<75 and r.clear_line(r.foe_center(e),r.p-Vector2(0,30)): r.take_hit(e)
		return
	if e.wind>0.0:
		if r.difficulty==r.Challenge.HARD and e.wind>.20 and float(e.get("turn_lock",0.0))<=0 and e.boss_mode in ["chain","knife","hook_swing"]:
			e.aim=1 if r.p.x>=e.x else -1
			e.aim_point=r.aimed_point(r.foe_center(e),HOOK_SPEED)
		e.wind=maxf(0.0,e.wind-r.attack_clock(dt))
		if e.wind<=0.0: release(r,e)
		return
	var dx:float=r.p.x-e.x
	if absf(dx)>1.0: e.facing=1 if dx>0 else -1
	var line:bool=r.clear_line(r.foe_center(e),r.p-Vector2(0,30))
	var mode:=""
	var pursuing:bool=r.elapsed<float(e.get("pursue_until",0.0))
	if e.cooldown<=0.0 and absf(r.p.y-e.y)<142.0 and line:
		var hunt: bool = e.hp<=e.max_hp*.5 and absf(dx)>=175.0
		var normal_leap: bool = absf(dx)>=60.0 and absf(dx)<=245.0 and (pursuing or int(e.boss_cast_count)%3==1)
		if e.rooted<=0.0 and r.elapsed>=float(e.get("leap_after",0.0)) and (hunt or normal_leap):
			var landing:=Leap.destination(r,e)
			if landing.is_finite():
				mode="leap"
				e.leap_goal=landing
				e.leap_after=r.elapsed+(3.8 if hunt else 6.5)
		if mode.is_empty() and absf(dx)<=115.0:
			mode=["knife","hook_swing","slam","knife","mist","hook_swing"][int(e.boss_cast_count)%6]
		elif mode.is_empty() and pursuing and dx*r.v.x>0 and absf(dx)>=200 and absf(dx)<=e.range:
			mode="chain"
		elif mode.is_empty() and not pursuing and absf(dx)<=e.range and (int(e.boss_cast_count)%3==0 or absf(dx)>285.0):
			mode="chain" if int(e.get("chain_count",0))%2==0 else "seeking_chain"
	if not mode.is_empty():
		e.boss_mode=mode
		e.windup=CAST_TIME[mode]
		e.wind=e.windup
		e.aim=e.facing
		e.aim_point=r.p-Vector2(0,30)
		if mode=="chain": e.aim_point.x+=clampf(r.v.x*.22,-64,64)
		return
	if e.rooted>0.0 or e.boss_cast_timer>0.0: return
	if absf(r.p.y-e.y)>34.0 and (r.grounded or r.climbing) and r.foe_change_tier(e,r.p.x,r.p.y,dt): return
	if absf(dx)>69.0: r.foe_walk(e,r.p.x,dt,2.35 if pursuing else 1.0)

# Only this boss owns this state. The original cast remains perfectly straight;
# a returning hook is visual only, never damages or catches a second time.
static func retract(r,bolt:Dictionary)->void:
	var e:Dictionary=bolt.source
	if bolt.phase=="reel": r.end_night_reel(false)
	bolt.phase="return"
	bolt.clock=0.0
	e.hook_phase="return"

static func remove(r,bolt:Dictionary,arrived:bool=false)->bool:
	if bolt.phase=="reel": r.end_night_reel(arrived)
	bolt.source.hook_phase=""
	return true

static func reel_x(r,wanted:float)->bool:
	var start_x:float=r.p.x
	var end_x:float=clampf(wanted,r.PLAYER_HALF,r.width()-r.PLAYER_HALF)
	# Body sweep, not just a ray: a short rock below the hook still blocks feet.
	for rock in r.rocks():
		if r.p.y<=rock.position.y+.01 or r.p.y-r.PLAYER_HEIGHT>=rock.end.y: continue
		if end_x>start_x and start_x+r.PLAYER_HALF<=rock.position.x+0.01:
			end_x=minf(end_x,rock.position.x-r.PLAYER_HALF)
		elif end_x<start_x and start_x-r.PLAYER_HALF>=rock.end.x-0.01:
			end_x=maxf(end_x,rock.end.x+r.PLAYER_HALF)
	r.p.x=end_x
	return absf(end_x-wanted)>.05

static func projectile(r,bolt:Dictionary,dt:float)->bool:
	var e:Dictionary=bolt.source
	if r.hp<=0 or float(e.hp)<=0 or e.returning or not r.foes.has(e): return remove(r,bolt)
	var hand:Vector2=hook_hand(r,e,int(e.hook_frame))
	var chest:Vector2=r.p-Vector2(0,30)
	bolt.clock+=dt
	match String(bolt.phase):
		"out":
			e.hook_frame=clampi(floori(bolt.clock*16.0),0,2)
			var last:Vector2=bolt.pos
			var travel_dt:=minf(dt,maxf(0.0,bolt.life))
			var seek_dt:=minf(travel_dt,maxf(0.0,SEEK_TIME-(float(bolt.clock)-dt)))
			if bolt.get("seeking",false) and seek_dt>0.0 and r.clear_line(last,chest) and r.clear_line(hand,chest):
				var velocity:Vector2=bolt.vel
				var turn:=velocity.angle_to(chest-last)
				bolt.vel=velocity.rotated(clampf(turn,-SEEK_TURN_RATE*seek_dt,SEEK_TURN_RATE*seek_dt))
			var end:Vector2=last+bolt.vel*travel_dt
			var limit:float=r.segment_limit(last,end)
			bolt.pos=last.lerp(end,limit)
			bolt.life-=dt
			if bolt.get("seeking",false) and not r.clear_line(hand,bolt.pos):
				retract(r,bolt)
				return false
			var nearest:Vector2=last if last.distance_squared_to(bolt.pos)<.001 else Geometry2D.get_closest_point_to_segment(chest,last,bolt.pos)
			if chest.distance_to(nearest)<24.0 and r.clear_line(last,chest) and r.clear_line(hand,chest):
				if r.combat_hit_blocked() or r.night_hook_latched:
					retract(r,bolt)
				else:
					r.take_hit(e)
					if r.hp<=0.0: return remove(r,bolt)
					# Keep short pulls brisk but don't fling the hero in a
					# single jump merely because the hook now travels farther.
					var reel_time:=maxf(REEL_TIME,(absf(r.p.x-e.x)-STANDOFF)/RETURN_SPEED)
					r.begin_night_reel(reel_time)
					bolt.phase="reel"
					bolt.clock=0.0
					bolt.reel_time=reel_time
					bolt.pos=chest
					e.hook_phase="reel"
					e.hook_frame=3
			elif limit<1.0 or bolt.life<=0.0 or bolt.pos.y>r.FLOOR:
				retract(r,bolt)
		"reel":
			if not r.clear_line(hand,chest):
				retract(r,bolt)
				return false
			# Override voluntary motion for the time it takes to retract.
			# Falling and platform/ground support continue through Run.move.
			var dx:float=float(e.x)-r.p.x
			var spare:float=maxf(0.0,absf(dx)-STANDOFF)
			var reel_time:float=bolt.reel_time
			var portion:float=clampf(dt/maxf(.00001,reel_time-(float(bolt.clock)-dt)),0.0,1.0)
			var blocked:bool=reel_x(r,r.p.x+signf(dx)*spare*portion)
			bolt.pos=r.p-Vector2(0,30)
			e.hook_frame=clampi(3+floori(bolt.clock/reel_time*4),3,6)
			if blocked or not r.clear_line(hand,bolt.pos):
				retract(r,bolt)
			elif absf(e.x-r.p.x)<=STANDOFF+.05 and absf(r.p.y-e.y)<=RAPID_HEIGHT:
				# The hero and hook reach the boss together. Retain one
				# second of stun and start the cleaver flurry on arrival.
				e.rapid_started_at=r.elapsed
				if absf(r.p.x-e.x)>1.0: e.aim=1 if r.p.x>e.x else -1
				e.facing=e.aim
				return remove(r,bolt,true)
			elif bolt.clock>=reel_time-.00001:
				retract(r,bolt)
		"return":
			e.hook_frame=6
			hand=hook_hand(r,e,6)
			bolt.pos=Vector2(bolt.pos).move_toward(hand,RETURN_SPEED*dt)
			if bolt.pos.distance_squared_to(hand)<=1.0: return remove(r,bolt)
	return false
