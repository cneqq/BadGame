extends SceneTree
# Pair the same real cave encounter, same seed and basic input, with and without shopping.
const Run = preload("res://game/run_model.gd")

func _initialize() -> void:
	var naked := encounter(false)
	var geared := encounter(true)
	print("v5 Cave group encounter, same controls: no gear ", naked, "; bought gear ",geared)
	# Kill healing scales with max HP. Comparing just the two final percentages
	# loses the extra health pool bought at camp and saturates at full health.
	# Require all three benefits: faster clear, 200+ actual HP in hand, and
	# substantially less missing health. Never accept a dead or wounded control as 0.
	var good: bool = naked.cleared and geared.cleared and geared.time<naked.time*.9 \
		and geared.hp>=naked.hp+200.0 and geared.missing<=naked.missing*.70
	if not good: push_error("Purchased gear is not meaningfully stronger for the same cave fight")
	quit(0 if good else 1)

func encounter(equipped: bool) -> Dictionary:
	var r=Run.new()
	r.start(0,42)
	r.foes.clear()
	r.p.x=r.gate_x()
	if not r.enter_gate(): return {"cleared":false,"time":99.0,"hp_fraction":0.0}
	if equipped:
		r.shop.add_gold(60) # Same seed, simulate earnings. Purchase through the actual combat model.
		if not r.buy("heart") or not r.buy("edge"): return {"cleared":false,"time":99.0,"hp_fraction":0.0}
	if not r.begin_prepared_stage(): return {"cleared":false,"time":99.0,"hp_fraction":0.0}
	var selected: Array[Dictionary] = []
	for kind in ["slam","charge","bolt","dig"]:
		for foe in r.foes:
			if foe.style==kind:
				selected.append(foe)
				break
	if selected.size()!=4: return {"cleared":false,"time":99.0,"hp_fraction":0.0}
	for i in range(selected.size()):
		var foe := selected[i]
		foe.x=203.0+i*41
		foe.home=foe.x
		foe.y=Run.FLOOR
		foe.home_y=Run.FLOOR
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
	return {"cleared":r.foes.is_empty(),"time":snappedf(r.elapsed,.01),"hp_fraction":snappedf(r.hp/r.max_hp,.01),"hp":r.hp,"missing":r.max_hp-r.hp}
