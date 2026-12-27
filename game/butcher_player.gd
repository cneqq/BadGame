extends RefCounted
## Player-owned melee/cast timeline; independent of the night boss and its projectiles.
const ATTACK_TIME := .32
const ATTACK_CONTACT := ATTACK_TIME * 4.0/12.0
const HOOK_FRAME := .61/14.0
const HOOK_RELEASE := HOOK_FRAME*6.0
const HOOK_RANGE := 360.0
const OUT_SPEED := 770.0
const REEL_SPEED := 850.0
const RETURN_SPEED := 1080.0
const STANDOFF := 44.0
const RIG_PIVOT := Vector2(226,448)
const RIG_SCALE := 81.0/339.0
const GRIP := [Vector2(160.34,321.27),Vector2(150.51,321.56),Vector2(141.52,321.55),Vector2(130.05,321.14),
	Vector2(120.98,320.49),Vector2(111.52,315.25),Vector2(273.34,289.11),Vector2(253.75,304.61),Vector2(240.75,311.45),
	Vector2(217.33,319.71),Vector2(208.95,321.16),Vector2(190.61,322.46),Vector2(180.78,322.57),Vector2(160.34,321.27)]
var action := ""
var clock := 0.0
var committed := false
var direction := 1
var aim := Vector2.RIGHT
var power_rank := 1
var recovered_at := -1.0
var chain := {}

func reset() -> void:
	action=""
	clock=0.0
	committed=false
	recovered_at=-1.0
	chain.clear()

func hook_frame() -> int:
	if action!="hook": return -1
	if recovered_at>=0.0: return 13
	return clampi(floori((clock+.000001)/HOOK_FRAME),0,12)

func hand(r, frame:int=-1) -> Vector2:
	var index:=clampi(hook_frame() if frame<0 else frame,0,13)
	var d:Vector2=(GRIP[index]-RIG_PIVOT)*RIG_SCALE
	return Vector2(r.p)+Vector2(d.x*direction,d.y)

func begin(r,kind:String,rank:int=1) -> void:
	reset()
	action=kind
	direction=r.face
	power_rank=rank
	r.visual_attack_grounded=r.grounded
	r.show_attack(HOOK_FRAME*14.0 if kind=="hook" else ATTACK_TIME,kind)
	r.attack_anim=ATTACK_TIME
	if kind=="hook":
		# A little vertical assistance at commit only. Facing and direction are locked:
		# a target can walk out of the line, or another can intercept.
		aim=Vector2(direction,0)
		var origin:=hand(r,6)
		var best:=INF
		var best_id:=2147483647
		for e in r.foes:
			if e.hp<=0.0: continue
			var offset:Vector2=r.foe_center(e)-origin
			var forward:=offset.x*direction
			var dist:=offset.length()
			if forward<1.0 or dist>HOOK_RANGE or absf(offset.y)>minf(72.0,24.0+.36*forward): continue
			if not r.clear_line(origin,origin+offset): continue
			if dist<best-.001 or (absf(dist-best)<=.001 and int(e.combat_id)<best_id):
				aim=offset/dist
				best=dist
				best_id=e.combat_id
	else:
		r.audio_cue.emit("swing")

func strike(r) -> void:
	var special:=action=="cleave"
	var factor:=2.0 if r.hook_bonus and not special else 1.0
	if not special: r.hook_bonus=false
	var origin:Vector2=r.p-Vector2(0,37)
	var bonus:float=r.shop.bonus("damage")
	for e in r.foes:
		var center:Vector2=r.foe_center(e)
		var forward:float=(float(e.x)-r.p.x)*direction
		if e.hp<=0.0 or forward < -9.0 or forward > (127.0 if special else 88.0): continue
		if absf(center.y-origin.y)>(70.0 if special else 57.0) or not r.clear_line(origin,center): continue
		var damage:float=r.butcher_cleave_damage(power_rank) if special else r.rng.randf_range(r.stats().damage_min,r.stats().damage_max)
		r.harm(e,(damage+bonus+(0 if special else 4*(r.level-1)))*factor,true,"butcher_cleave" if special else "")
	r.loot.melee(r,origin,direction,9.0,127.0 if special else 88.0,70.0 if special else 57.0)

func holding(e:Dictionary) -> bool:
	return chain.get("phase","")=="reel" and chain.get("target_id",-1)==e.combat_id

# First entry into a circle on a swept segment, not the closest centre in the array.
func entry(a:Vector2, segment:Vector2, center:Vector2, radius:float) -> float:
	var rel:=a-center
	var c:=rel.length_squared()-radius*radius
	if c<=0: return 0.0
	var length2:=segment.length_squared()
	if length2<.000001: return INF
	var dot:=rel.dot(segment)
	var disc:=dot*dot-length2*c
	if disc<0: return INF
	var t:=(-dot-sqrt(disc))/length2
	return t if t>=0 and t<=1.0 else INF

func retract() -> void:
	chain.phase="return"
	chain.target_id=-1

func tick_chain(r,dt:float) -> void:
	var socket:=hand(r)
	match String(chain.phase):
		"out":
			var last:Vector2=chain.pos
			var travel:=minf(float(chain.remaining),OUT_SPEED*dt)
			var delta:=aim*travel
			var wall:float=r.segment_limit(last,last+delta)
			var first:=INF
			var found=null
			for e in r.foes:
				if e.hp<=0.0: continue
				var center:Vector2=r.foe_center(e)
				var t:=entry(last,delta,center,21.0*float(e.body_scale))
				if t==INF or t>wall or (wall<1.0 and t>=wall-.00001): continue
				if not r.clear_line(last,center) or not r.clear_line(socket,center): continue
				if t<first or (t==first and (found==null or int(e.combat_id)<int(found.combat_id))):
					found=e
					first=t
			chain.pos=last+delta*wall
			chain.remaining=float(chain.remaining)-travel
			if found!=null:
				chain.pos=r.foe_center(found)
				r.hook_bonus=true
				r.harm(found,r.butcher_hook_damage(power_rank),true,"butcher_hook")
				if r.passives.has("swift_chain"):
					r.cooldowns[0]=maxf(0.0,r.cooldowns[0]-r.Passives.SWIFT_CHAIN_REFUND)
				if found.hp<=0.0:
					retract()
				else:
					chain.phase="reel"
					chain.target_id=found.combat_id
					chain.reel_left=.50
					found.charge_timer=0.0
					found.wind=0.0
					found.ladder_exit=NAN
					found.cooldown=maxf(found.cooldown,.20)
			elif wall<1.0 or chain.remaining<=.001:
				retract()
		"reel":
			var e=r.foe_for_arrow(chain.target_id)
			if e==null or not r.clear_line(socket,r.foe_center(e)):
				retract()
				return
			var dx:float=r.p.x-float(e.x)
			var want:=signf(dx)*minf(maxf(0.0,absf(dx)-STANDOFF),dt*REEL_SPEED)
			# Test the whole moving body (including the feet) before stepping its
			# horizontal centre; a chest-high line alone can miss a low rock.
			var feet:float=e.y-r.foe_hover(e)
			var x0:float=e.x
			var dest:=x0+want
			for solid in r.combat_solids:
				if feet<=solid.position.y+.06 or feet-45.0>=solid.end.y-.06: continue
				if want>0 and x0+17.0<=solid.position.x+.06: dest=minf(dest,solid.position.x-17.0)
				if want<0 and x0-17.0>=solid.end.x-.06: dest=maxf(dest,solid.end.x+17.0)
			var blocked:bool=r.foe_slide(e,dest-x0,dt) or absf((dest-x0)-want)>.06
			if e.y<r.floor_y_at(e.x)-.06 and r.foe_support(e)==null and not e.falling:
				e.falling=true
				e.motion_vy=0.0
				e.drop_y=NAN
			chain.pos=r.foe_center(e)
			chain.reel_left=float(chain.reel_left)-dt
			if blocked or absf(r.p.x-e.x)<=STANDOFF+.06 or chain.reel_left<=0.0: retract()
		"return":
			chain.pos=Vector2(chain.pos).move_toward(socket,RETURN_SPEED*dt)
			if Vector2(chain.pos).distance_squared_to(socket)<=.01 and clock+.000001>=13*HOOK_FRAME:
				chain.clear()
				recovered_at=clock

func tick(r,dt:float) -> void:
	if action=="": return
	var old:=clock
	clock+=dt
	if action!="hook":
		if not committed and clock+.000001>=ATTACK_CONTACT:
			committed=true
			strike(r)
		if clock+.000001>=ATTACK_TIME: reset()
		return
	if not committed and clock+.000001>=HOOK_RELEASE:
		committed=true
		var origin:=hand(r,6)
		chain={"phase":"out","pos":origin,"remaining":HOOK_RANGE,"target_id":-1}
		r.audio_cue.emit("night_chain")
	if not chain.is_empty():
		tick_chain(r,minf(dt,maxf(0.0,clock-maxf(old,HOOK_RELEASE))))
	if recovered_at>=0.0 and clock-recovered_at+.000001>=HOOK_FRAME: reset()
