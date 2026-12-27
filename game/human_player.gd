extends "res://game/human_form_state.gd"
const Allies=preload("res://game/human_ally_controller.gd")
var allies:=Allies.new()
var pose:=0
var action_left:=0.0
var switch_fx:=0.0
var notice:=""
var note_left:=0.0
var hurt_delay:={}
const TUNE:={"max_allies":2,"hp_cost":35.0,"mana_cost":65.0,"lifetime":22.0,"health_scale":.6,"damage_scale":1.5,"speed_scale":1.6}

func room() -> void:
	clear_room_targets()
	allies.reset()
	hurt_delay.clear()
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
		if kick:
			var hit:=kick_hit(e.combat_id,.65+.12*(r.skill_ranks[1]-1),4.0)
			if not e.is_boss: e.stun=maxf(e.get("stun",0.0),hit.stun_seconds)
		elif not move.area:
			damage=fist_hit_damage(damage,r.p.x,e.x,e.facing,e.combat_id,1.35,2.4 if r.passives.has("weak_spot") else 2.0)
		r.harm(e,damage,true,move.kind)
		if not move.area: break
	r.loot.melee(r,origin,r.face,15,reach,70)

func skill(r,i:int) -> void:
	if r.gear_dash.active(): return
	if i==0:
		var rec:Dictionary=switch_form(r.hp,r.normal_cap(),.25,.12)
		if rec.is_empty(): return
		r.max_hp=rec.max_hp
		r.hp=rec.hp
		r.mana=usable_mana()
		r.cooldowns[0]=switch_left
		switch_fx=.55
		r.audio_cue.emit("swing")
	elif not altered:
		cancel_attack()
		swing(r,true)
		r.cooldowns[1]=4.0 if r.passives.has("quick_kick") else 5.0
	else:
		var tuning:=TUNE.duplicate()
		tuning.damage_scale+=.25*(r.skill_ranks[1]-1)
		if r.passives.has("bond"): tuning.lifetime+=8
		if not allies.cast(r,self,tuning):
			notice="Сначала убей обычного врага" if summon_archetype()=="" else "Призыв требует 35 HP и 65 маны · до 2 союзников"
			note_left=2
			return
		cancel_attack()
		pose=7
		action_left=.48
		r.cooldowns[1]=7
		r.audio_cue.emit("swing")

func step(r,dt:float,striking:bool) -> void:
	tick(dt)
	action_left=maxf(0,action_left-dt)
	switch_fx=maxf(0,switch_fx-dt)
	note_left=maxf(0,note_left-dt)
	if altered: restore_mana(maxf(0,r.mana-usable_mana()))
	r.mana=usable_mana()
	if r.night_controls_locked() or r.diving or r.gear_dash.active(): cancel_attack()
	elif not striking and _held>=0: swing(r,false)
	allies.tick(r,dt)
	for a in allies.snapshot():
		if r.elapsed<hurt_delay.get(a.id,0.0): continue
		for e in r.foes:
			if e.hp<=0 or not e.alert or e.get("peaceful",false): continue
			var target:Vector2=a.foot-Vector2(0,24)
			if r.foe_center(e).distance_to(target)<62 and r.clear_line(r.foe_center(e),target):
				allies.receive_hit(a.id,e.damage_min)
				hurt_delay[a.id]=r.elapsed+.95
				break
