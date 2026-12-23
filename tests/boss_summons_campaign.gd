extends SceneTree
# Drive the combat clock and ordinary inputs, not EliteCreeps.step().
const Run=preload("res://game/run_model.gd")
const Elite=preload("res://game/elite_creeps.gd")
const DT:=1.0/60.0
const FLOOR:=Run.FLOOR
var checks:=0
var failures:=0
var context:=""

func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=24: push_error(context+" — "+msg)

func boss_of(r)->Dictionary:
	for e in r.foes:
		if e.is_boss and not e.mini_boss: return e
	return {}

func child_of(r,id:int)->Dictionary:
	for e in r.foes:
		if e.get("elite_add",false) and e.elite_owner==id: return e
	return {}

func pose(r,where:Vector2)->void:
	r.p=where;r.v=Vector2.ZERO;r.grounded=true;r.climbing=false
	r.dropping_through=false

func duel(hero:int,stage:int,seed_value:int):
	var r=Run.new(true)
	r.start(hero,seed_value)
	r.stage=stage;r.enter_stage()
	# The first part of the map is not the subject of these tests. Open
	# its real lever where applicable so the boss court is reached legally.
	var path=r.world.crossing(stage)
	if path.bridge():
		pose(r,Vector2(path.left-56.0,FLOOR))
		ck(r.world_action()=="bridge" and r.interact_world(),"real bridge lever still opens")
	if stage==2:
		path.broken=0.0
		r._refresh_combat_geometry()
	var owner:=boss_of(r)
	ck(not owner.is_empty() and owner.hp==owner.max_hp and owner.elite_summons==0,"one ordinary encounter boss, no initialized helpers")
	r.foes.assign([owner])
	pose(r,Vector2(owner.x-192.0,owner.y))
	# Keep the fixture alive without disabling hit reactions, cooldowns or AI.
	r.max_hp=10000.0;r.hp=r.max_hp
	return r

func bounded_tick(r,stage:int,owner:Dictionary,engage:bool)->void:
	var axis:=0.0
	if engage and stage==1 and not r.night_controls_locked():
		# A neutral standoff keeps Seeker in the arena without halting its
		# autonomous chase. Archers and Butcher have turns/attacks of their own.
		var gap:float=r.p.x-owner.x
		if absf(gap)<145.0:
			axis=signf(gap)
			if absf(gap)<.01: axis=-1.0
		if r.p.x<owner.home-300.0: axis=1.0
		if r.p.x>owner.home+300.0: axis=-1.0
	r.advance(DT,axis,false)

func await_first(r,stage:int,owner:Dictionary)->Dictionary:
	var cue_time:=-1.0
	var warn_sighting:=false
	for _i in 660:
		var old:=child_of(r,owner.combat_id)
		if not old.is_empty():
			ck(warn_sighting and r.elapsed>=cue_time-.03,"real summon occurs only after its portal has warned")
			return old
		if r.elites.summons.has(owner.combat_id):
			var cue:Dictionary=r.elites.summons[owner.combat_id]
			if not warn_sighting:
				warn_sighting=true
				cue_time=float(cue.due)
				ck(r.elapsed>=3.0 and absf(cue_time-r.elapsed-Elite.SUMMON_WARNING)<=DT,"first summon respects startup and telegraph")
			var at:Vector2=cue.at
			ck(at.is_finite() and absf(at.y-r.floor_y_at(at.x))<.1,"the in-court portal is grounded")
		elif warn_sighting:
			# The due point may be blocked by movement, and a later
			# telegraph must arm from its own clock again.
			warn_sighting=false
		bounded_tick(r,stage,owner,true)
	ck(false,"actual AI begins and completes a first summon in normal combat")
	return {}

func rewards(r)->Array: return [r.shop.gold,r.xp,r.level,r.kills,r.skill_ranks.duplicate()]
func await_cleanup(r,id:int)->void:
	r.advance(DT,0,false)
	ck(child_of(r,id).is_empty() and not r.elites.summons.has(id),"owner death clears live/pending helpers")

func add_reward_and_exit(hero:int,stage:int,seed_value:int)->void:
	context="stage %d hero %d seed %d"%[stage,hero,seed_value]
	var r=duel(hero,stage,seed_value)
	var owner:=boss_of(r)
	var first:=await_first(r,stage,owner)
	if first.is_empty(): return
	var first_cast_at:float=r.elapsed
	ck(first.style=="dig" and not first.is_boss and not first.mini_boss and first.combat_id!=owner.combat_id and first.gold==0 and first.xp==0,"normal one-owner minion, no economy")
	for _i in 12: bounded_tick(r,stage,owner,true)
	var before:=rewards(r)
	var saved_hp:float=r.hp
	var saved_mana:float=r.mana
	var old_id:int=first.combat_id
	r.harm(first,100000.0,true,"butcher_cleave" if hero==2 else "attack")
	r.advance(DT,0,false)
	ck(rewards(r)==before and child_of(r,owner.combat_id).is_empty(),"killed helper grants no coins, XP, rank or kills")
	ck(r.hp<=saved_hp+r.hp_regen()*DT+.03 and r.mana<=saved_mana+r.mana_regen()*DT+.03,"killed helper grants no kill, lifesteal or ability-damage sustain")
	ck(not r.gate_open() and not r.final_boss_defeated,"a helper kill is not a boss defeat")
	# Stay near while allowing real pursuit; unlike the first cast, second
	# interval is relative to the real successful trigger, not total time.
	var second:Dictionary={}
	for i in 740:
		bounded_tick(r,stage,owner,true)
		second=child_of(r,owner.combat_id)
		if not second.is_empty(): break
	ck(not second.is_empty() and second.combat_id!=old_id and owner.elite_summons==2,"no more than one live helper per boss; recast has a new ID")
	if not second.is_empty():
		ck(r.elapsed-first_cast_at>=8.0+Elite.SUMMON_WARNING-2.0*DT,"second successful spawn respects eight-second cooldown plus telegraph")
	before=rewards(r)
	r.harm(owner,100000.0)
	await_cleanup(r,owner.combat_id)
	ck(r.kills==int(before[3])+1 and r.shop.gold==int(before[0])+int(owner.gold),"boss grants exactly its own single kill and coins")
	var once:=rewards(r)
	ck(r.state=="won" if stage==3 else r.gate_open(),"boss kill alone opens the portal or wins immediately")
	if stage<3:
		var goal:float=r.gate_x()-50.0
		pose(r,Vector2(owner.home+12.0,owner.home_y))
		for _i in 250:
			if r.p.x>=goal: break
			r.advance(DT,1.0,false)
		ck(r.near_gate() and r.enter_gate() and r.pending_stage==stage+1,"walk all the way to exit and use portal with no extra objective")
	ck(rewards(r)==once,"cleanup and transition don't duplicate reward")

func timeout_cap()->void:
	context="normal boss returns and hard cap"
	var r=duel(1,2,411)
	var owner:=boss_of(r)
	var first:=await_first(r,2,owner)
	if first.is_empty(): return
	var original_x:float=first.x
	# Keep the player within the actual engage ring and keep advancing the
	# game clock. A helper must not wait for fake movement or mint loot.
	var observed_chase:=false
	var observed_attack:=false
	for _i in 840:
		r.advance(DT,0,false)
		var add:=child_of(r,owner.combat_id)
		if not add.is_empty() and add.combat_id==first.combat_id:
			observed_chase=observed_chase or absf(original_x-float(add.x))>8.0
			observed_attack=observed_attack or add.has("creep_cast")
	ck(observed_chase and observed_attack,"real helper approaches player and starts its own mole attack")
	var second:=child_of(r,owner.combat_id)
	ck(not second.is_empty() and second.combat_id!=first.combat_id and owner.elite_summons==2,"living helper expires and receives one replacement")
	for _i in 1440: r.advance(DT,0,false)
	ck(child_of(r,owner.combat_id).is_empty() and owner.elite_summons==2 and r.elites.summons.is_empty(),"ordinary simulation cannot grow a third summon")
	r=duel(1,2,73)
	owner=boss_of(r)
	first=await_first(r,2,owner)
	if first.is_empty(): return
	pose(r,Vector2(owner.home-Run.FOE_RETURN_TRIGGER-45.0,FLOOR))
	r.advance(DT,0,false)
	ck(owner.returning and child_of(r,owner.combat_id).is_empty(),"breaking the owner's leash also despawns helper")

func miss_and_chase(hero:int)->void:
	context="Pudge miss and pursuit hero %d"%hero
	var r=duel(hero,3,73)
	var boss:=boss_of(r)
	var home:float=boss.x
	boss.cooldown=0.0
	pose(r,Vector2(home-260.0,FLOOR))
	var jumped:=false
	var original:float=r.hp
	var retreat_started:=-1.0
	var old_x:=float(boss.x)
	var max_speed:=0.0
	for i in 220:
		for b:Dictionary in r.bolts:
			if b.kind=="night_chain" and b.phase=="out" and not jumped and absf(b.pos.x-r.p.x)<111.0:
				r.jump();jumped=true
		var axis:=0.0
		if jumped and r.grounded and not r.night_controls_locked(): axis=-1.0 if r.p.x>home-410.0 else 0.0
		old_x=float(boss.x)
		r.advance(DT,axis,false)
		if boss.boss_cast_count==1 and r.bolts.is_empty() and float(boss.x)<old_x-.01:
			if retreat_started<0.0: retreat_started=r.elapsed
			if not boss.falling: max_speed=maxf(max_speed,absf(float(boss.x)-old_x)/DT)
		if retreat_started>=0.0 and r.elapsed>retreat_started+.27: break
	ck(jumped and r.hp==original and not r.night_hook_latched and r.night_stun_left==0.0,"the real outbound hook can miss without damage or stun")
	ck(retreat_started>=0.0 and boss.x<home-20.0 and max_speed>boss.speed*1.5,"after a miss the boss actually pursues rather than recasting in place")

func _initialize()->void:
	for hero in 3:
		for stage in [1,2,3]:
			for seed_value in [73,411]: add_reward_and_exit(hero,stage,seed_value)
		miss_and_chase(hero)
	timeout_cap()
	print("Boss summons, rewards, portals, and pursuit: %d checks; %d failures."%[checks,failures])
	quit(1 if failures else 0)
