extends SceneTree
const Run = preload("res://game/run_model.gd")
const STEP := 1.0/60
var mistakes: Array[String] = []

func _initialize() -> void: call_deferred("run_fixtures")

func check(ok: bool, label: String) -> void:
	if not ok:
		mistakes.append(label)
		push_error(label)

func steps(r, frames: int) -> void:
	for i in range(frames): r.advance(STEP, 0.0, false)

func arrange(r, which: int) -> void:
	r.start(which, 44)
	var x := 150.0
	for candidate in range(90, floori(r.width()-520.0), 11):
		var origin := Vector2(candidate, Run.FLOOR-39.0)
		if r.clear_line(origin-Vector2(79.0,0),origin+Vector2(350.0,0)):
			x = candidate
			break
	r.p=Vector2(x,Run.FLOOR)
	r.grounded=true
	r.face=1

func arrange_foe(r, relative: Vector2, style: int = 0):
	var e: Dictionary = r.foes[style].duplicate()
	e.x=r.p.x+relative.x
	e.y=r.p.y+relative.y
	e.home=e.x
	e.home_y=e.y
	e.hover=0.0
	e.hp=1000.0
	e.max_hp=1000.0
	e.wind=98.0 # hold a telegraph if the test isolates one hit callback
	return e

func has_effect(r, kind: String) -> bool:
	for effect in r.effects:
		if effect.kind == kind: return true
	return false

func run_fixtures() -> void:
	var r=Run.new()
	arrange(r,0)
	var a=arrange_foe(r,Vector2(68,0))
	var outside=arrange_foe(r,Vector2(-76,0),1)
	r.foes.assign([a,outside])
	r.rng.seed=1234
	r.attack()
	var baseline: float=1000.0-a.hp
	a.hp=1000.0
	r.hit_cd=0.0
	r.ability(1)
	steps(r,23)
	check(a.hp==1000.0 and a.marked==0.0,"Mark deals no damage and applies no debuff during telegraph")
	steps(r,3)
	check(a.hp==822.0 and outside.hp==1000.0 and outside.marked==0.0,"Applying AoE is 178, doesn't affect enemy outside")
	check(is_equal_approx(a.marked,Run.MARK_DURATION) and has_effect(r,"blood_apply"),"Actually applies mark and status event")
	r.rng.seed=1234
	var last: float=a.hp
	r.attack()
	check(absf(last-a.hp-baseline*(1.0+Run.MARK_BONUS))<.001,"Identical basic hit gets actual +25% outgoing damage")
	check(r.effects[-1].boosted,"Damage event indicates boosted hit")
	r.cooldowns[1]=0.0
	var before_refresh: float=a.hp
	r.ability(1)
	steps(r,26)
	check(absf(before_refresh-a.hp-178.0)<.001 and a.marked<=4.0 and a.marked>3.95,"Reapplying Mark refreshes, never stacks or buffs its own hit")
	steps(r,248)
	r.rng.seed=1234
	last=a.hp
	r.attack()
	check(a.marked==0.0 and absf(last-a.hp-baseline)<.001 and not r.effects[-1].boosted,"Debuff expiry restores normal damage")

	arrange(r,1)
	var forward=arrange_foe(r,Vector2(235,0))
	var back=arrange_foe(r,Vector2(-67,0),1)
	# v6 picks by distance; the mixed-direction competition is tested in v6_targeting.
	r.foes.assign([forward])
	r.ability(0)
	check(r.archer_release>0 and r.arrows.is_empty() and r.frost_pending_id==forward.combat_id,"Frost chooses visible target, still plants before firing")
	steps(r,6)
	check(r.arrows.size()==1 and r.arrows[0].homing and r.arrows[0].target_id==forward.combat_id,"Real planted projectile carries stable target ID")
	var opening: float = r.arrows[0].vel.angle()
	forward.y-=76.0
	steps(r,7)
	check(r.arrows.size()==1 and r.arrows[0].vel.angle()<opening-.05,"Flight gently turns toward moving original target")
	steps(r,28)
	check(forward.hp==890.0 and forward.rooted>0.8 and back.rooted==0.0 and has_effect(r,"frost_hit"),"Homing projectile really hits moved target and roots, not another foe")
	check(is_equal_approx(forward.root_total,Run.FROST_ROOT),"Rank 1 root duration exact")
	forward.wind=0.0
	forward.y=Run.FLOOR
	var frozen_x: float=forward.x
	steps(r,22)
	check(is_equal_approx(forward.x,frozen_x) and forward.motion_vx==0.0,"Root prevents actual neutral chase")
	steps(r,80)
	check(forward.rooted==0.0 and absf(forward.x-frozen_x)>20.0,"Normal chase resumes after root expires")

	arrange(r,1)
	back=arrange_foe(r,Vector2(-67,0),1)
	r.foes.assign([back])
	r.ability(0)
	check(r.face==-1 and r.visual_attack_face==-1,"No forward candidate: target behind and face the shot correctly")
	steps(r,14)
	check(back.hp==890.0 and back.rooted>0.0,"Rear fallback actually lands")
	back.wind=0.0
	back.charge_timer=0.23
	var still_x: float=back.x
	r.advance(STEP,0.0,false)
	check(back.charge_timer==0.0 and back.x==still_x,"Root stops active charge")
	back.y=Run.FLOOR-58.0
	back.ladder_exit=Run.FLOOR
	r.advance(STEP,0.0,false)
	check(back.y==Run.FLOOR-58.0,"Root holds enemy halfway up ladder")
	back.ladder_exit=NAN
	back.falling=true
	back.motion_vy=0
	steps(r,8)
	check(back.x==still_x and back.y>Run.FLOOR-58.0,"Root never turns off gravity; horizontal motion stops in air")

	# Existing enemy attack logic remains live even on an immobilized neutral.
	r.start(1,64)
	a=arrange_foe(r,Vector2(33,0),2)
	r.foes.assign([a])
	a.style="dig"
	a.wind=0.01
	a.aim=-1
	a.rooted=0.70
	var health: float=r.hp
	r.advance(STEP,0.0,false)
	check(r.hp<health and a.rooted>0.0,"Immobilized foe still hits if already in melee range (not a stun)")

	r.start(1,64)
	var stone: Rect2=r.rocks()[0]
	r.p=Vector2(stone.position.x-70,Run.FLOOR)
	forward=arrange_foe(r,Vector2(stone.size.x+114,0))
	r.foes.assign([forward])
	r.ability(0)
	steps(r,6)
	check(r.arrows.size()==1 and not r.arrows[0].homing and r.arrows[0].root_seconds>0.0,"Enemy behind rock isn't acquired, but visible default frost arrow still launches")
	steps(r,48)
	check(r.arrows.is_empty() and forward.hp==1000.0 and forward.rooted==0.0,"Rock stops actual projectile and root")

	arrange(r,1)
	forward=arrange_foe(r,Vector2(180,0))
	r.foes.assign([forward])
	r.attack()
	steps(r,8)
	check(r.arrows.size()==1 and not r.arrows[0].homing and r.arrows[0].root_seconds==0.0,"Basic arrow still neither homes nor roots")
	steps(r,25)
	check(forward.hp<1000.0 and forward.rooted==0.0,"Normal projectile hits without status")
	print("BADGAME v5 COMBAT ACCEPTANCE: ",mistakes)
	quit(1 if not mistakes.is_empty() else 0)
