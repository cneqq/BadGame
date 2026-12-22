extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
# Same seeded combat, enemies, and controls within each pair. The three
# formations cover a compressed pack and two less convenient crossfires.
const Run = preload("res://game/run_model.gd")
const ROSTER := ["creature_toad","creature_ram","creature_moth","creature_mole","creature_bird"]
const CASES := [
	{"seed":42,"x":[203.0,244.0,285.0,326.0]},
	{"seed":27,"x":[239.0,304.0,423.0,375.0,529.0]},
	{"seed":64,"x":[221.0,283.0,370.0,317.0,76.0]},
]

func _initialize() -> void:
	var all_clear:=true
	var gear_contract:=true
	var faster:=0
	var bare_time:=0.0
	var gear_time:=0.0
	var bare_loss:=0.0
	var gear_loss:=0.0
	for study in CASES:
		var naked:=encounter(study,false)
		var geared:=encounter(study,true)
		all_clear=all_clear and naked.cleared and geared.cleared
		gear_contract=gear_contract and is_equal_approx(geared.max_hp-naked.max_hp,150.0) \
			and is_equal_approx(geared.damage_bonus-naked.damage_bonus,14.0)
		bare_time+=naked.time
		gear_time+=geared.time
		bare_loss+=naked.loss_fraction
		gear_loss+=geared.loss_fraction
		if geared.time<naked.time: faster+=1
		print("v5 Cave seed ",study.seed," same inputs: ",naked," / ",geared)
	# Life-steal can saturate the final HP bar, so use normalized missing HP
	# across the group rather than demanding gear add more than its +150.
	# Auto ranks can dominate the time for an individual pack; verify benefit
	# over varied formations instead of forcing a single time/HP threshold.
	var good := all_clear and gear_contract and faster>=2 and gear_time<bare_time*.97 \
		and gear_loss<bare_loss*.80
	if not good: push_error("Cave gear did not improve speed/survival across the paired encounters")
	print("v5 Cave pairs: faster ",faster,"/",CASES.size(),", aggregate time ",bare_time," -> ",gear_time,
		"; normalized missing health ",bare_loss," -> ",gear_loss,"; exact +150 HP/+14 damage ",gear_contract)
	quit(0 if good else 1)

func encounter(study:Dictionary,equipped:bool) -> Dictionary:
	var failed:={"cleared":false,"time":99.0,"loss_fraction":1.0,"max_hp":0.0,"damage_bonus":0.0}
	var r=Run.new()
	r.start(0,study.seed)
	r.foes.clear()
	r.p.x=r.gate_x()
	if not r.enter_gate() or not PassiveFixture.on_model(r): return failed
	if equipped:
		r.shop.add_gold(60) # Simulate first-stage loot; buy through the normal shop.
		if not r.buy("heart") or not r.buy("edge"): return failed
	if not r.begin_prepared_stage(): return failed
	var selected: Array[Dictionary] = []
	for i in range(study.x.size()):
		for foe in r.foes:
			if foe.sprite==ROSTER[i]:
				foe.x=study.x[i]
				foe.home=foe.x
				foe.y=r.floor_y_at(foe.x)
				foe.home_y=foe.y
				selected.append(foe)
				break
	if selected.size()!=study.x.size(): return failed
	r.foes.assign(selected)
	for _i in range(2500):
		var target: Dictionary = r.foes[0]
		for foe in r.foes:
			if absf(r.p.x-foe.x)<absf(r.p.x-target.x): target=foe
		r.face=1 if target.x>=r.p.x else -1
		var axis: float = r.face if absf(r.p.x-target.x)>77.0 else 0.0
		r.ability(0)
		r.ability(1)
		r.advance(1.0/60,axis,true)
		if r.foes.is_empty() or r.state=="lost":break
	return {"cleared":r.foes.is_empty(),"time":snappedf(r.elapsed,.01),
		"loss_fraction":clampf(1.0-r.hp/r.max_hp,0.0,1.0),
		"max_hp":r.max_hp,"damage_bonus":r.shop.bonus("damage")}
