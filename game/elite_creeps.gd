extends RefCounted
## PvE-only extra modifiers. Independent random stream: choosing an affix
## cannot consume a campaign-layout or regular combat roll.
const KINDS := ["vampire","blast","shield","rage","summon"]
const LABEL := {"vampire":"Вампир","blast":"Взрывной","shield":"Щитоносец","rage":"Берсерк","summon":"Призыватель"}
const MAX_PER_STAGE := [1,2,2,2]
const GOLD_BONUS := 4
const XP_BONUS_SCALE := .35
const VAMP_FRACTION := .44
const VAMP_CAP := .065
const BLAST_WARNING := .82
const BLAST_RADIUS := 84.0
const BLAST_AFTER := .33
const SHIELD_PERIOD := 6.2
const SHIELD_ACTIVE := 1.55
const SHIELD_DAMAGE := .55
const RAGE_AT := .32
const RAGE_DAMAGE := 1.25
const RAGE_SPEED := 1.18
const SUMMON_WARNING := .66
const SUMMON_COOLDOWN := 4.1
const SUMMON_LIFE := 12.0
const SUMMON_CAP := 2
const SUMMON_GLOBAL_LIMIT := 2

var blasts:Array[Dictionary]=[]
var summons:Dictionary={}
var next_id:int=0

func assign(r)->void:
	blasts.clear()
	summons.clear()
	next_id=0
	var candidates:Array[Dictionary]=[]
	for e:Dictionary in r.foes:
		if e.is_boss and not e.mini_boss:
			e.elite_next_summon=r.elapsed+3.0
			e.elite_summons=0
		next_id=maxi(next_id,int(e.combat_id)+1)
		# Keep the quiet first encounter and boss corridors untouched.
		if not e.is_boss and e.combat_id>0 and e.x>=560.0: candidates.append(e)
	var stage:int=clampi(r.stage,0,MAX_PER_STAGE.size()-1)
	var bag:=KINDS.slice(0,4) if stage==0 else KINDS.duplicate()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([r.world.run_seed,stage,"badgame-neutral-elite-v1"])
	for _k in mini(candidates.size(),MAX_PER_STAGE[stage]):
		var e:Dictionary=candidates.pop_at(rng.randi_range(0,candidates.size()-1))
		var affix:String=bag.pop_at(rng.randi_range(0,bag.size()-1))
		appoint(e,affix,rng.randf_range(0.0,SHIELD_PERIOD))

static func appoint(e:Dictionary,affix:String,phase:float=0.0)->void:
	if e.get("is_boss",false) or e.get("elite_add",false) or not LABEL.has(affix) or not kind(e).is_empty(): return
	e.elite=affix
	e.elite_phase=phase
	e.elite_drain_fx=0.0
	e.elite_summons=0
	e.elite_next_summon=1.5+fposmod(phase,1.8)
	e.gold=int(e.gold)+GOLD_BONUS
	e.xp=int(e.xp)+maxi(1,roundi(float(e.xp)*XP_BONUS_SCALE))

static func kind(e:Dictionary)->String:
	if e.get("is_boss",false) or e.get("elite_add",false): return ""
	return str(e.get("elite",""))

static func shield(e:Dictionary,clock:float)->bool:
	return kind(e)=="shield" and float(e.hp)>0.0 and fposmod(clock+float(e.get("elite_phase",0.0)),SHIELD_PERIOD)<SHIELD_ACTIVE

static func raging(e:Dictionary)->bool:
	return kind(e)=="rage" and float(e.hp)>0.0 and float(e.hp)<=float(e.max_hp)*RAGE_AT

static func incoming(e:Dictionary,clock:float,damage:float)->float:
	return damage*SHIELD_DAMAGE if shield(e,clock) else damage

static func outgoing(e:Dictionary,damage:float)->float:
	return damage*RAGE_DAMAGE if raging(e) else damage

static func walk_scale(e:Dictionary)->float:
	return RAGE_SPEED if raging(e) else 1.0

func after_hit(r,e:Dictionary,damage:float)->void:
	# Player HP has already been clamped; overkill and blocked hits aren't
	# counted. Old projectiles do not heal removed, dead or despawned owners.
	if damage<=0.0 or kind(e)!="vampire" or float(e.hp)<=0.0 or not r.foes.has(e): return
	var healed:=minf(float(e.max_hp)-float(e.hp),minf(damage*VAMP_FRACTION,float(e.max_hp)*VAMP_CAP))
	if healed<=.001: return
	e.hp=float(e.hp)+healed
	e.elite_drain_fx=float(r.elapsed)+.55

func on_drop(r,e:Dictionary)->void:
	summons.erase(e.combat_id)
	if kind(e)!="blast" or not e.get("slain_by_hero",false): return
	var amount:=clampf(1.40*(float(e.damage_min)+float(e.damage_max))*.5,19.0,78.0)
	var due:=float(r.elapsed)+BLAST_WARNING
	blasts.append({"at":r.foe_center(e),"due":due,"end":due+BLAST_AFTER,"damage":amount,"spent":false})

func _blasts(r)->void:
	for i in range(blasts.size()-1,-1,-1):
		var b:=blasts[i]
		var clock:float=r.elapsed
		if clock+0.000001>=b.due and not b.spent:
			b.spent=true
			var point:Vector2=r.p-Vector2(0,30)
			var origin:Vector2=b.at
			if origin.distance_to(point)<=BLAST_RADIUS and r.clear_line(origin,point):
				r.take_hit({"style":"elite_blast","mana":0.0,"hp":0.0,"damage_min":b.damage,"damage_max":b.damage})
		if clock>=b.end: blasts.remove_at(i)

func expired(r,e:Dictionary)->bool:
	var owner=r.foe_for_arrow(int(e.elite_owner))
	return owner==null or owner.returning or r.elapsed>=e.elite_expire

func _clear_adds(r)->void:
	for i in range(r.foes.size()-1,-1,-1):
		var e:Dictionary=r.foes[i]
		if e.get("elite_add",false) and expired(r,e):
			# No loot or on-kill sustain for dissipating adds.
			r.foes.remove_at(i)

func _summon_point(r,e:Dictionary)->Vector2:
	var stand=r.foe_support(e)
	if e.falling or not is_nan(float(e.ladder_exit)): return Vector2(INF,INF)
	var from:Vector2=r.foe_center(e)
	var look:int=e.facing
	for dx in [72.0*look,-72.0*look,108.0*look,-108.0*look]:
		var x:=float(e.x)+float(dx)
		if x<40.0 or x>float(r.width())-40.0: continue
		var y:float=r.floor_y_at(x)
		if stand!=null:
			if x<stand.position.x+22.0 or x>stand.end.x-22.0: continue
			y=stand.position.y
		var at:=Vector2(x,y)
		if at.distance_to(r.p)<44.0 or not r.clear_line(from,at-Vector2(0,27)): continue
		if not _space_clear(r,at): continue
		return at
	return Vector2(INF,INF)

static func _space_clear(r,at:Vector2)->bool:
	for rock:Rect2 in r.rocks():
		if rock.intersects(Rect2(at-Vector2(15,48),Vector2(30,47))): return false
	for peer:Dictionary in r.foes:
		if peer.hp>0.0 and Vector2(peer.x,peer.y).distance_to(at)<34.0: return false
	return true

func _spawn(r,owner:Dictionary,at:Vector2)->void:
	var e:=owner.duplicate()
	for k in e.keys():
		if str(k).begins_with("creep_") or str(k).begins_with("elite") or k=="slain_by_hero": e.erase(k)
	for key in ["reborn","mine_cast","mirror","blood_ticks_left","pending_mark_burst","stun","leap_goal","leap_origin"]:
		e.erase(key)
	e.is_boss=false
	e.mini_boss=false
	e.body_scale=.86
	e.elite_add=true
	e.elite_owner=owner.combat_id
	e.elite_expire=float(r.elapsed)+SUMMON_LIFE
	e.combat_id=next_id
	next_id+=1
	e.sprite="creature_mole"
	e.name="Прислужник"
	e.style="dig"
	e.h=46.0
	e.range=69.0
	e.hover=0.0
	e.hp=clampf(float(owner.max_hp)*.24,32.0,140.0)
	e.max_hp=e.hp
	e.damage_min=clampf(float(owner.damage_min)*.41,7.0,27.0)
	e.damage_max=clampf(float(owner.damage_max)*.46,9.0,34.0)
	e.speed=clampf(float(owner.speed)*1.03,76.0,110.0)
	e.x=at.x
	e.y=at.y
	e.home=at.x
	e.home_y=at.y
	e.low=maxf(18.0,at.x-150.0)
	e.high=minf(r.width()-18.0,at.x+150.0)
	e.mana=0.0
	e.max_mana=0.0
	e.gold=0
	e.xp=0
	e.wind=0.0
	e.windup=.59
	e.charge_timer=0.0
	e.charge_hit=false
	e.alert=true
	e.aggro_time=1.9
	e.returning=false
	e.rooted=0.0
	e.chill=0.0
	e.marked=0.0
	e.mark_bonus=0.0
	e.flash=0.0
	e.cooldown=.90
	e.recovery=1.65
	e.motion_vx=0.0
	e.motion_vy=0.0
	e.falling=false
	e.landing_pause=0.0
	e.drop_y=NAN
	e.ladder_exit=NAN
	r.foes.append(e)

func _summons(r)->void:
	var add_count:=0
	var owners_with_active:Dictionary={}
	for e:Dictionary in r.foes:
		if not e.get("elite_add",false): continue
		add_count+=1
		owners_with_active[e.elite_owner]=true
	# Spawn after the normal foe loop, and outside the iteration creating plans.
	for id in summons.keys():
		var cue:Dictionary=summons[id]
		var source=r.foe_for_arrow(int(id))
		if source==null or source.returning or source.rooted>0.0 or source.falling:
			summons.erase(id)
		elif r.elapsed>=cue.due:
			summons.erase(id)
			if add_count>=SUMMON_GLOBAL_LIMIT or owners_with_active.has(id) or Vector2(cue.at).distance_to(r.p)<34.0 or not _space_clear(r,cue.at):
				# A ruined portal still costs a brief recovery, not an instant retry.
				source.elite_next_summon=float(r.elapsed)+SUMMON_COOLDOWN*.6
				continue
			_spawn(r,source,cue.at)
			add_count+=1
			owners_with_active[id]=true
			source.elite_summons=int(source.elite_summons)+1
			source.elite_next_summon=float(r.elapsed)+(8.0 if source.is_boss else SUMMON_COOLDOWN)
	if add_count+summons.size()>=SUMMON_GLOBAL_LIMIT: return
	for e:Dictionary in r.foes:
		var boss:bool=e.get("is_boss",false) and not e.get("mini_boss",false)
		if e.get("mirror",false) or e.get("reborn",false): continue
		if (not boss and kind(e)!="summon") or not e.alert or e.returning or e.rooted>0.0 or e.hp<=0.0: continue
		if absf(float(e.x)-r.p.x)>(530.0 if boss else 258.0) or absf(float(e.y)-r.p.y)>82.0: continue
		if r.elapsed<float(e.elite_next_summon) or e.elite_summons>=SUMMON_CAP: continue
		if owners_with_active.has(e.combat_id) or summons.has(e.combat_id): continue
		var at:=_summon_point(r,e)
		if not at.is_finite(): continue
		summons[e.combat_id]={"at":at,"due":float(r.elapsed)+SUMMON_WARNING}
		if add_count+summons.size()>=SUMMON_GLOBAL_LIMIT: break

func step(r)->void:
	_clear_adds(r)
	_blasts(r)
	if r.hp>0.0: _summons(r)
