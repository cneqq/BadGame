extends "res://game/human_form_state.gd"
const Allies=preload("res://game/human_ally_controller.gd")
var allies:=Allies.new()
var pose:=0
var action_left:=0.0
var switch_fx:=0.0
var notice:=""
var note_left:=0.0
const TUNE:={"max_allies":2,"hp_cost":35.0,"mana_cost":65.0,"lifetime":22.0,"health_scale":.6,"damage_scale":1.5,"speed_scale":1.6}

func room() -> void:
	clear_room_targets()
	allies.reset()
	cancel_attack()
	action_left=0
	switch_fx=0

func base(r) -> float:
	return r.rng.randf_range(r.stats().damage_min,r.stats().damage_max)+4*(r.level-1)+r.shop.bonus("damage")

func charge_limit(r) -> float:
	return 1.05 if r.passives.has("quick_charge") else 1.35

func swing(r,kick:bool) -> void:
	var move:Dictionary=release_attack(base(r),.17,charge_limit(r)) if not kick else {"kind":"kick","damage":base(r)*1.25,"area":false,"ranged":false}
	if move.is_empty(): return
	pose=7 if kick else 6
	action_left=.26
	r.hit_cd=.43/r.basic_attack_rate()
	r.audio_cue.emit("swing")
	if move.ranged:
		r.shoot(move.damage,0,0,"snap")
		r.mana=usable_mana()
		return
	var origin:Vector2=r.p-Vector2(0,37)
	var reach:=146.0 if move.area else 94.0
	var targets:Array[Dictionary]=[]
	for e in r.foes:
		var dx:float=(e.x-r.p.x)*r.face
		if e.hp>0 and dx>=-15 and dx<=reach and absf(r.foe_center(e).y-origin.y)<70 and r.clear_line(origin,r.foe_center(e)): targets.append(e)
	targets.sort_custom(func(a,b): return absf(a.x-r.p.x)<absf(b.x-r.p.x))
	for e in targets:
		var damage:float=move.damage
		if not kick and not move.area:
			damage=fist_hit_damage(damage,r.p.x,e.x,e.facing,e.combat_id,1.35,2.4 if r.passives.has("weak_spot") else 2.0)
		var hp_before:float=e.hp
		r.harm(e,damage,true,move.kind)
		# Stun only a living target actually damaged by the kick. Use the
		# game's existing dive-stun path, including boss interruption,
		# rather than bypassing invulnerable/cinematic boss phases.
		if kick and e.hp>0 and e.hp<hp_before:
			var hit:=kick_hit(e.combat_id,.65+.12*(r.skill_ranks[0]-1),4.0)
			e.stun=maxf(e.get("stun",0.0),hit.stun_seconds)
			e.wind=0.0
			e.charge_timer=0.0
			e.erase("rapid_started_at")
		if not move.area: break
	r.loot.melee(r,origin,r.face,15,reach,70)

func skill(r,i:int) -> void:
	if r.gear_dash.active() or r.phases.cinematic or (r.swamp and r.swamp.locked()): return
	if i==1:
		var rec:Dictionary=switch_form(r.hp,r.normal_cap(),.25,.12)
		if rec.is_empty(): return
		r.max_hp=rec.max_hp
		r.hp=rec.hp
		r.mana=usable_mana()
		r.cooldowns[1]=switch_left
		switch_fx=.55
		r.audio_cue.emit("swing")
	elif not altered:
		cancel_attack()
		swing(r,true)
		r.cooldowns[0]=4.0 if r.passives.has("quick_kick") else 5.0
	else:
		var tuning:=TUNE.duplicate()
		tuning.damage_scale+=.25*(r.skill_ranks[0]-1)
		if r.passives.has("bond"): tuning.lifetime+=8
		if not allies.cast(r,self,tuning):
			notice="Сначала убей обычного врага" if summon_archetype()=="" else "Призыв требует 35 HP и 65 маны · до 2 союзников"
			note_left=2
			return
		cancel_attack()
		pose=7
		action_left=.48
		r.cooldowns[0]=7
		r.audio_cue.emit("swing")

## Explicit release for a completed pointer or keyboard gesture. A canceled
## gesture calls cancel_attack instead. Still usable by deterministic headless
## callers that model the held flag rather than an actual physical pointer.
func release(r) -> void:
	if r.hero!=r.STATS.HUMAN or r.state!="combat" or r.hp<=0 or r.phases.cinematic or (r.swamp and r.swamp.locked()) or r.night_controls_locked() or r.diving or r.gear_dash.active():
		cancel_attack()
	elif _held>=0:
		swing(r,false)

func step(r,dt:float,striking:bool) -> void:
	tick(dt)
	action_left=maxf(0,action_left-dt)
	switch_fx=maxf(0,switch_fx-dt)
	note_left=maxf(0,note_left-dt)
	if altered: restore_mana(maxf(0,r.mana-usable_mana()))
	r.mana=usable_mana()
	if r.night_controls_locked() or r.diving or r.gear_dash.active(): cancel_attack()
	elif not striking and _held>=0: release(r)
	allies.tick(r,dt)
