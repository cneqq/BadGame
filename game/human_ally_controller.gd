extends RefCounted
## Opt-in Human summon lifecycle and combat. One instance for a Human run.
## Does not add friendly bodies to RunModel.foes. Use spawn_from_cast() only
## when the form's first skill is legitimately available; tick() once before
## RunModel's normal dead-enemy processing. No asset or UI dependency.
const Human=preload("res://game/human_form_state.gd")
const Stats=preload("res://game/stats.gd")
const Motion=preload("res://game/human_ally_motion.gd")
const SOURCE := Human.SUMMON_DAMAGE_SOURCE
const MAX_SUBSTEP := 1.0/60.0
const MAX_ALLIES_SAFETY := 8
const ARCHETYPES := {"creature_moth":"dive","creature_ram":"charge",
	"creature_mole":"eruption","creature_bird":"feathers","creature_toad":"splash","marsh_fish":"dive","marsh_boar":"charge"}
# Provisional routing/combat geometry, not final balance.
const FOLLOW_DISTANCE := 58.0
const HERO_LEASH := 340.0
const ACQUIRE_DISTANCE := 265.0
const DASH_SPEED := 3.2
const MOLE_RADIUS := 30.0
const TOAD_RADIUS := 65.0
const FAN_ANGLES := [-.19,0.0,.19]

var _actors: Array[Dictionary]=[]
var _next_id := 1
var _stage := -1
var _run_id := 0
var _phase_id := 0

func reset() -> void:
	_actors.clear()
	_stage=-1
	_run_id=0
	_phase_id=0
	# IDs are never reused on this controller, even after a stage reset.

func snapshot() -> Array[Dictionary]:
	return _actors.duplicate(true)

static func _valid_tuning(t:Dictionary)->bool:
	for k in ["lifetime","hp_cost","mana_cost","health_scale","damage_scale","speed_scale"]:
		if not t.has(k) or not (t[k] is float or t[k] is int) or not is_finite(float(t[k])) or float(t[k])<=0.0: return false
	var cap:Variant=t.get("max_allies")
	return cap is int and cap>=1 and cap<=MAX_ALLIES_SAFETY

static func _template(archetype:String)->Dictionary:
	# Boss entries cannot sneak in through an altered stats table: require
	# an explicitly supported neutral archetype and return only base data.
	if archetype not in Human.SUMMON_ARCHETYPES or not ARCHETYPES.has(archetype): return {}
	# Match the marsh's ordinary base health and damage. Movement and
	# attack cadence are inherited from the authored regular templates.
	if archetype in ["marsh_fish","marsh_boar"]:
		var fish:=archetype=="marsh_fish"
		var e:Dictionary=Stats.NEUTRALS[0 if fish else 1].duplicate()
		e.sprite=archetype
		e.hp=240.0 if fish else 390.0
		e.damage_min=39.0
		e.damage_max=49.0
		e.hover=0.0
		e.range=145.0
		return e
	for e:Dictionary in Stats.NEUTRALS:
		if e.sprite==archetype: return e
	return {}

func _sync(r) -> void:
	var id:int=r.get_instance_id()
	var phase_id:int=r.phases.get_instance_id()
	if _run_id!=id or _stage!=r.stage or _phase_id!=phase_id:
		reset()
		_run_id=id
		_stage=r.stage
		_phase_id=phase_id

func spawn_from_cast(r,human:Human,tuning:Dictionary) -> bool:
	_sync(r)
	if r.state!="combat" or r.hp<=0.0 or r.phases.cinematic or not human.altered or not _valid_tuning(tuning): return false
	_prune()
	if _actors.size()>=int(tuning.max_allies): return false
	var archetype:=human.summon_archetype()
	var template:=_template(archetype)
	if template.is_empty(): return false
	var health:float=float(template.hp)*float(tuning.health_scale)
	var speed:float=float(template.speed)*float(tuning.speed_scale)
	var damage:float=(float(template.damage_min)+float(template.damage_max))*.5*float(tuning.damage_scale)
	if not is_finite(health) or not is_finite(speed) or not is_finite(damage): return false
	var flying:bool=float(template.hover)>0.0
	var foot:=Motion.spawn_position(r,flying)
	if not foot.is_finite(): return false
	# All gates, tuning, registry, placement and count checks precede payment.
	var paid:=human.cast_summon(r.hp,float(tuning.hp_cost),float(tuning.mana_cost))
	if paid.is_empty(): return false
	r.hp=paid.hp
	r.mana=human.usable_mana()  # View of the form's reserve, not another debit.
	_actors.append({"id":_next_id,"archetype":archetype,"hero_summon":true,"foot":foot,
		"hp":health,"max_hp":health,"remaining":float(tuning.lifetime),"speed":speed,
		"damage":damage,"range":float(template.range),"windup":float(template.windup),
		"recovery":float(template.recovery),"flying":flying,"attack":ARCHETYPES[archetype],
		"phase":"follow","target_id":-1,"aim":Vector2.ZERO,"timer":0.0,"cooldown":0.0,
		"facing":r.face,"hop":{},"ladder":Rect2(),"ladder_exit":0.0,"waypoint":Vector2.INF})
	_next_id+=1
	return true

func cast(r,human:Human,tuning:Dictionary) -> bool:
	return spawn_from_cast(r,human,tuning)

func _prune()->void:
	for i in range(_actors.size()-1,-1,-1):
		if float(_actors[i].hp)<=0.0 or float(_actors[i].remaining)<=0.0: _actors.remove_at(i)

## Future hostile attack dispatch may use this hook; currently existing foes
## still aim their own attacks at the hero. An ally is not a damage shield.
func receive_hit(id:int,damage:float)->bool:
	if not is_finite(damage) or damage<=0.0: return false
	for a:Dictionary in _actors:
		if a.id!=id or a.hp<=0.0: continue
		a.hp=maxf(0.0,float(a.hp)-damage)
		_prune()
		return true
	return false

static func _hostile(r,e:Dictionary)->bool:
	if not is_finite(float(e.hp)) or e.hp<=0.0 or e.get("peaceful",false) or e.get("hero_summon",false) or e.get("mirror",false): return false
	var cast_state:Dictionary=e.get("creep_cast",{})
	if cast_state.get("kind")=="mole" and cast_state.get("phase")=="move": return false
	return not r.phases.protected(r,e)

static func _eligible(r,a:Dictionary,e:Dictionary)->bool:
	if not _hostile(r,e): return false
	var target:Vector2=r.foe_center(e)
	if target.distance_to(r.p-Vector2(0,30))>HERO_LEASH: return false
	return target.distance_to(Motion.center(a.foot))<=ACQUIRE_DISTANCE

static func _find(r,a:Dictionary):
	var best=null
	var score:=INF
	var origin:=Motion.center(a.foot)
	for e:Dictionary in r.foes:
		if not _eligible(r,a,e): continue
		var point:Vector2=r.foe_center(e)
		var d:=origin.distance_to(point)
		# Prefer a visible nearby threat, but a blocked target may be approached.
		if not r.clear_line(origin,point): d+=ACQUIRE_DISTANCE*.25
		if d<score or (is_equal_approx(d,score) and best!=null and int(e.combat_id)<int(best.combat_id)):
			score=d
			best=e
	return best

static func _target(r,a:Dictionary):
	for e:Dictionary in r.foes:
		if e.combat_id==a.target_id and _hostile(r,e): return e
	return null

static func _harm(r,e:Dictionary,amount:float,dir:Vector2)->bool:
	if not _hostile(r,e) or amount<=0.0: return false
	var hp_before:=float(e.hp)
	r.harm(e,amount,false,SOURCE,dir)
	# harm() marks every non-loot_blast kill as slain_by_hero. A follower's
	# killing blow is not a personal kill: clear that metadata synchronously
	# before the regular death/XP/gold/passive loop, without a second death path.
	if e.hp<=0.0 and str(e.get("slain_by_kind",""))==SOURCE:
		e.slain_by_hero=false
		e.erase("pending_mark_burst")
	return float(e.hp)<hp_before

static func _hit_distance(r,e:Dictionary)->float:
	return Motion.HALF+r.arrow_target_radius(e)

static func _release_point(r,a:Dictionary,radius:float,area:bool)->void:
	var origin:=Motion.center(a.foot)
	var point:Vector2=a.aim
	if origin.distance_to(point)>float(a.range)+1.0 or not r.clear_line(origin,point): return
	if area:
		for e:Dictionary in r.foes:
			if not _hostile(r,e): continue
			var target:Vector2=r.foe_center(e)
			if target.distance_to(point)<=radius+r.arrow_target_radius(e) and r.clear_line(point,target) and r.clear_line(origin,target):
				_harm(r,e,a.damage,(target-origin).normalized())
	else:
		var e=_target(r,a)
		if e==null: return
		var target:Vector2=r.foe_center(e)
		if target.distance_to(point)<=radius+r.arrow_target_radius(e) and r.clear_line(origin,target):
			_harm(r,e,a.damage,(target-origin).normalized())

# First intersection along a feather's ray; a wall and any earlier target
# physically stop the feather. A foe receives at most one feather per volley.
static func _ray_entry(origin:Vector2,delta:Vector2,center:Vector2,radius:float)->float:
	var offset:=origin-center
	var c:=offset.length_squared()-radius*radius
	if c<=0.0: return 0.0
	var along:=offset.dot(delta)
	var length2:=delta.length_squared()
	var disc:=along*along-length2*c
	if length2<=.000001 or disc<0.0: return INF
	var t:=(-along-sqrt(disc))/length2
	return t if t>=0.0 and t<=1.0 else INF

static func _feathers(r,a:Dictionary)->void:
	var origin:=Motion.center(a.foot)
	var aim:Vector2=(a.aim-origin).normalized()
	if aim.is_zero_approx(): aim=Vector2(a.facing,0)
	var hit:Dictionary={}
	for angle:float in FAN_ANGLES:
		var delta:=aim.rotated(angle)*float(a.range)
		var limit:float=r.segment_limit(origin,origin+delta)
		var nearest:=INF
		var target=null
		for e:Dictionary in r.foes:
			if not _hostile(r,e): continue
			var at:=_ray_entry(origin,delta,r.foe_center(e),r.arrow_target_radius(e))
			if at>=limit or at==INF: continue
			if at<nearest or (is_equal_approx(at,nearest) and target!=null and int(e.combat_id)<int(target.combat_id)):
				nearest=at
				target=e
		if target!=null and not hit.has(target.combat_id):
			hit[target.combat_id]=true
			_harm(r,target,a.damage,delta.normalized())

static func _finish(a:Dictionary)->void:
	a.phase="recover"
	a.cooldown=float(a.recovery)
	a.target_id=-1
	a.timer=0.0

static func _release(r,a:Dictionary)->void:
	match a.attack:
		"charge","dive":
			a.phase="rush"
			a.timer=float(a.range)/maxf(1.0,float(a.speed)*DASH_SPEED)
		"eruption":
			_release_point(r,a,MOLE_RADIUS,false)
			_finish(a)
		"splash":
			_release_point(r,a,TOAD_RADIUS,true)
			_finish(a)
		"feathers":
			_feathers(r,a)
			_finish(a)

static func _rush(r,a:Dictionary,dt:float)->void:
	var from:=Motion.center(a.foot)
	var point:Vector2=a.aim+Vector2(0,Motion.HEIGHT*.5)
	var moving:=Motion.move(r,a,point,dt,DASH_SPEED,false)
	var to:=Motion.center(a.foot)
	var e=_target(r,a)
	if e!=null:
		var target:Vector2=r.foe_center(e)
		var contact:=Geometry2D.get_closest_point_to_segment(target,from,to)
		if contact.distance_to(target)<=_hit_distance(r,e) and r.clear_line(contact,target):
			_harm(r,e,a.damage,(target-contact).normalized())
			_finish(a)
			return
	a.timer-=dt
	if not moving or from.distance_squared_to(to)<.00001 or a.timer<=0.0: _finish(a)

static func _follow_goal(r,a:Dictionary)->Vector2:
	var goal:Vector2=r.p-Vector2(r.face*FOLLOW_DISTANCE,48.0 if a.flying else 0.0)
	goal.x=clampf(goal.x,Motion.HALF+1.0,r.width()-Motion.HALF-1.0)
	return goal

func _step(r,a:Dictionary,dt:float)->void:
	a.remaining=maxf(0.0,float(a.remaining)-dt)
	if a.remaining<=0.0 or a.hp<=0.0: return
	if not Motion.body_clear(r,a.foot,a.ladder):
		a.hp=0.0
		return
	a.cooldown=maxf(0.0,float(a.cooldown)-dt)
	var leash:bool=Motion.center(a.foot).distance_to(r.p-Vector2(0,30))>HERO_LEASH
	if leash:
		if a.phase in ["windup","rush"]: _finish(a)
		a.phase="return"
		a.target_id=-1
		Motion.move(r,a,_follow_goal(r,a),dt)
		return
	if a.phase=="windup":
		a.timer-=dt
		if a.timer<=0.0: _release(r,a)
		return
	if a.phase=="rush":
		_rush(r,a,dt)
		return
	# Recovering allies retreat toward their owner, then reacquire normally.
	if a.cooldown>0.0:
		a.phase="recover"
		Motion.move(r,a,_follow_goal(r,a),dt)
		return
	var e=_find(r,a)
	if e==null:
		a.phase="follow"
		a.target_id=-1
		Motion.move(r,a,_follow_goal(r,a),dt)
		return
	a.target_id=e.combat_id
	var target:Vector2=r.foe_center(e)
	var origin:=Motion.center(a.foot)
	var delta:=target-origin
	if absf(delta.x)>.01: a.facing=1 if delta.x>0 else -1
	if not Motion.advancing(a) and delta.length()<=float(a.range) and r.clear_line(origin,target):
		a.phase="windup"
		a.aim=target
		a.timer=float(a.windup)
		return
	a.phase="approach"
	var goal:=target+Vector2(0,Motion.HEIGHT*.5) if a.flying else Vector2(e.x,e.y)
	Motion.move(r,a,goal,dt)

func tick(r,dt:float)->void:
	_sync(r)
	if r.state!="combat" or r.hp<=0.0:
		_actors.clear()
		return
	if r.phases.cinematic or not is_finite(dt) or dt<=0.0: return
	# No attack/hit resolution spanning an entire paused/stalled frame.
	var left:=minf(dt,.25)
	if dt>left:
		for a:Dictionary in _actors: a.remaining=maxf(0.0,float(a.remaining)-(dt-left))
	while left>.000001 and not _actors.is_empty():
		var step:=minf(MAX_SUBSTEP,left)
		for a:Dictionary in _actors: _step(r,a,step)
		_prune()
		left-=step
