extends SceneTree
# Controlled encounter positions keep this a short combat/flow smoke. Separate
# world_traversal and topology fixtures exercise continuous level traversal.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var failed:Array[String]=[]

func check(condition:bool,what:String)->void:
	if not condition: failed.append(what);push_error(what)

func place_at_open_encounter(r,e:Dictionary)->bool:
	for step in [-65.0,65.0,-96.0,96.0,-36.0,36.0,0.0]:
		var at:=Vector2(e.x+step,e.y)
		var blocked:=false
		for stone in r.rocks():
			if at.y>stone.position.y+.05 and at.y-55<stone.end.y and at.x+19>stone.position.x and at.x-19<stone.end.x:
				blocked=true;break
		if blocked or not r.clear_line(at-Vector2(0,35),r.foe_center(e)): continue
		var supported:bool = at.y>=Run.FLOOR-.05
		for deck in r.scaffolds()+r.rocks():
			if absf(at.y-deck.position.y)<.06 and at.x>=deck.position.x and at.x<=deck.end.x:
				supported=true;break
		if not supported: continue
		r.p=at
		r.v=Vector2.ZERO
		r.climbing=false
		r.grounded=true
		return true
	return false

func use_supplies(r)->void:
	for id in ["field_tonic","health_potion"]:
		var slot: int = r.shop.consumables.find(id)
		var missing:float = r.max_hp-r.hp
		if slot>=0 and (missing>=180.0 or (id=="field_tonic" and missing>=112.0 and r.max_mana-r.mana>=70)):
			r.use_item(slot)
			return

func engage(r,e:Dictionary)->void:
	if not r.foes.has(e): return
	place_at_open_encounter(r,e)
	# Stage IV boss now has 25% more HP. Give that duel proportionate time
	# while preserving the previous deadlines for every other encounter.
	var max_ticks:=4125 if e.style=="night_butcher" else 1650
	for i in range(max_ticks):
		if not r.foes.has(e) or r.state!="combat": break
		if i in [490,980]: place_at_open_encounter(r,e)
		var dx:float=e.x-r.p.x
		r.face=1 if dx>=0 else -1
		var axis:=signf(dx) if absf(dx)>87 or not r.clear_line(r.p-Vector2(0,35),r.foe_center(e)) else 0.0
		if r.grounded:
			if e.is_boss and e.wind>.17 and e.wind<.24: r.jump()
			elif axis!=0:
				for rock in r.rocks():
					var edge:float=rock.position.x if axis>0 else rock.end.x
					var d:float=(edge-r.p.x)*axis
					if d>0.0 and d<33.0 and r.p.y>rock.position.y+4.0: r.jump()
		use_supplies(r)
		if absf(dx)<230: r.ability(1)
		if absf(dx)<150: r.ability(0)
		r.advance(STEP,axis,true)

func campaign(seed_value:int,hero:int=0)->void:
	var r=Run.new()
	r.prepare_run(hero,seed_value)
	check(r.buy("edge") and r.begin_prepared_stage(),"Prepare with earned starting-purse item")
	for i in range(4):
		for enemy in r.foes.duplicate(): engage(r,enemy)
		check(r.kills==r.total() and r.hp>0.0,"All real foes defeated at stage %d on seed %d: %d / %d, HP %.2f" % [i,seed_value,r.kills,r.total(),r.hp])
		print("V6 campaign seed ",seed_value," stage ",i," defeated ",r.kills," HP ",snappedf(r.hp,.1)," gold ",r.shop.gold," bags ",r.shop.equipment," / ",r.shop.consumables)
		if i<3:
			r.p=Vector2(r.gate_x(),Run.FLOOR)
			check(r.enter_gate(),"Clear opens next prep")
			check(PassiveFixture.on_model(r),"Choose a real passive before preparing")
			if i==0:
				check(r.buy("heart"),"Earned gold buys heart")
				for potion in range(3): check(r.buy("health_potion"),"Earned gold stocks healing")
				for potion in range(2): check(r.buy("field_tonic"),"Separate second consumable slot")
			elif i==1:
				check(r.upgrade_item("heart") and r.upgrade_item("edge"),"Both owned passives upgrade for ice")
				# Use the actual inter-cave shop, including the restock allowed in v16.
				for j in range(3): r.buy("health_potion");r.buy("field_tonic")
			else:
				check(r.boss_defeated and not r.final_boss_defeated,"Ice win opens preparation, not end credits")
				check(r.upgrade_item("heart") and r.upgrade_item("edge"),"Late shop prepares both passives for the stronger final boss")
				for j in range(3): r.buy("health_potion");r.buy("field_tonic")
			check(r.begin_prepared_stage(),"Start prep-approved next stage")
	check(r.state=="won" and r.boss_defeated and r.final_boss_defeated,"Campaign concludes with actual boss's defeat on seed %d" % seed_value)

func _initialize():
	for seed_value in [27,64]: campaign(seed_value)
	campaign(64,1)
	campaign(64,2)
	print("BADGAME v6 campaign acceptance: ",failed)
	quit(1 if not failed.is_empty() else 0)
