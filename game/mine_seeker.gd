extends RefCounted
## The shaft guardian uses grounded movement, telegraphed specials and a
## close-range blade strike. He recovers more quickly below 45% health.
const SPEC := {"name":"Сикер","sprite":"hunter","source":"Mine Guardian",
	"hp":850.0,"mana":0.0,"damage_min":24.0,"damage_max":29.0,"xp":75,"gold":60,
	"speed":112.0,"range":101.0,"h":105.0,"hover":0.0,"style":"seeker_boss","windup":.59,"recovery":1.52}
const FURY_HP:=.45
const FURY_WINDUP:=.50
const FURY_REST:=1.00
const SWING_ART:=.31
const TELL:=Color("#f08e6b")
const ENRAGED:=Color("#ff6857")

static func enraged(e:Dictionary)->bool:
	return float(e.hp)<=float(e.max_hp)*FURY_HP

# Both attacks commit to a spot or direction before the warning starts.
# The hero version of Seeker does not use this state machine.
const RUNE_RANGE := 256.0
const RUNE_RADIUS := 41.0
const RUNE_HEIGHT := 44.0
const RUNE_TELL := .81
const RUNE_CD := 7.0
const DASH_RANGE := 228.0
const DASH_MIN := 83.0
const DASH_SPEED := 486.0
const DASH_TELL := .54
const DASH_CD := 4.65
const DASH_REACH := 27.0
const FOOT_STEP := 7.0

static func cancel(e:Dictionary)->void:
	e.erase("mine_cast")
	e.wind=0.0
	e.boss_mode="slash"
	e.cooldown=maxf(e.cooldown,.55)

# Move at most one small footstep. foe_slide enforces rocks, gaps, map bounds
# and leash. Don't charge off a deck or over a cliff just because its Y snapped.
static func step_on_surface(r,e:Dictionary,dx:float,dt:float)->bool:
	var before:=Vector2(e.x,e.y)
	var travel_before:float=e.get("walk_distance",0.0)
	var blocked:bool=r.foe_slide(e,dx,dt)
	if absf(e.y-before.y)>12.0 or (absf(e.y-r.floor_y_at(e.x))>.08 and r.foe_support(e)==null):
		e.x=before.x
		e.y=before.y
		e.walk_distance=travel_before
		e.motion_vx=0.0
		return false
	return not blocked and absf(e.x-before.x)>.01

# Preview the same solver used at release. The world might change during the tell,
# so actual movement rechecks it rather than teleporting to the preview endpoint.
static func reachable(r,e:Dictionary,target:float)->float:
	var probe:=e.duplicate()
	for i in range(ceili(DASH_RANGE/FOOT_STEP)+1):
		var dx:=clampf(target-float(probe.x),-FOOT_STEP,FOOT_STEP)
		if absf(dx)<.01 or not step_on_surface(r,probe,dx,absf(dx)/DASH_SPEED): break
	return probe.x

static func done(e:Dictionary)->void:
	e.erase("mine_cast")
	e.wind=0.0
	e.boss_cast_timer=SWING_ART
	e.cooldown=FURY_REST if enraged(e) else e.recovery
	e.boss_cast_count+=1

static func special(r,e:Dictionary,dt:float,line:bool)->bool:
	if not e.has("mine_cast"):
		if not e.alert or e.rooted>0 or e.wind>0 or e.cooldown>0: return false
		var reborn: bool = e.get("reborn",false)
		var distance:=absf(r.p.x-e.x)
		var retreating:bool=(r.p.x-e.x)*r.v.x>0 and r.elapsed<e.get("pursue_until",0.0)
		var reach:=385.0 if retreating else RUNE_RANGE
		if distance>reach or absf(r.p.y-e.y)>RUNE_HEIGHT or not line: return false
		var rune:bool=r.elapsed>=float(e.get("rune_ready",0.0)) and r.rupture_left<=0.0 and (distance>e.range or int(e.boss_cast_count)%3==1)
		var dash:bool=distance>=(38.0 if reborn else DASH_MIN) and distance<=DASH_RANGE+12 and r.elapsed>=float(e.get("dash_ready",0.0))
		var direction:int=1 if r.p.x>=e.x else -1
		var end:float=e.x
		if dash and (reborn or not rune or e.get("last_special","")=="rupture"):
			end=reachable(r,e,e.x+direction*minf(distance+38.0,DASH_RANGE))
			dash=absf(end-e.x)>=maxf(38.0 if reborn else DASH_MIN,distance-18.0)
			if dash: rune=false
		if not rune and not dash: return false
		var kind:="rupture" if rune else "blood_dash"
		e.boss_mode=kind
		e.last_special=kind
		e.aim=direction
		e.facing=direction
		e.aim_point=r.p # Feet at cast start; never updated during windup.
		e.windup=RUNE_TELL if rune else DASH_TELL
		e.wind=e.windup
		e.mine_cast={"end":end,"moving":false,"hit":false,"last":Vector2(e.x,e.y)}
		if rune: e.rune_ready=r.elapsed+RUNE_CD
		else: e.dash_ready=r.elapsed+(2.2 if reborn else DASH_CD)
		return true
	var cast:Dictionary=e.mine_cast
	if Vector2(e.x,e.y).distance_squared_to(cast.last)>1.0:
		cancel(e) # Displaced by another ability: never charge back to an old endpoint.
		return true
	if not cast.moving:
		e.wind=maxf(0.0,e.wind-r.attack_clock(dt))
		if e.wind>0: return true
		r.audio_cue.emit("mark" if e.boss_mode=="rupture" else "swing")
		if e.boss_mode=="rupture":
			# One existing status: staying still avoids its movement damage.
			var offset:Vector2=r.p-Vector2(e.aim_point)
			if absf(offset.x)<=RUNE_RADIUS and absf(offset.y)<RUNE_HEIGHT and line and not r.combat_hit_blocked() and r.hp>0 and r.state=="combat":
				r.rupture_left=4.0
				r.take_hit(e)
			done(e)
			return true
		cast.moving=true
	var travel:=minf(DASH_SPEED*(1.55 if e.get("reborn",false) else 1.0)*dt*(.6 if e.chill>0 else 1.0),absf(float(cast.end)-float(e.x)))
	while travel>.001:
		var step:=minf(FOOT_STEP,travel)
		var old:=Vector2(e.x,e.y)
		var allowed:=step_on_surface(r,e,step*float(e.aim),step/DASH_SPEED)
		var now:=Vector2(e.x,e.y)
		cast.last=now
		var near:=old if old.is_equal_approx(now) else Geometry2D.get_closest_point_to_segment(r.p,old,now)
		if not cast.hit and absf(r.p.x-near.x)<=DASH_REACH and absf(r.p.y-near.y)<40.0 and r.clear_line(near-Vector2(0,35),r.p-Vector2(0,30)):
			cast.hit=true
			r.take_hit(e)
		travel-=step
		if not allowed or absf(float(cast.end)-float(e.x))<.01:
			done(e)
			break
	return true
