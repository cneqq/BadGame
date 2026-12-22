extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60
var errors:Array[String]=[]

func check(condition:bool,what:String)->void:
	if not condition: errors.append(what);push_error(what)

func camp_gate(r) -> bool:
	# Leave gate mechanics live, isolate boss integration from prior combat/ladders.
	if r.stage==1:
		r.harm(r.foes.back(),10000.0)
		r.advance(STEP,0.0,false)
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	return r.enter_gate() and PassiveFixture.on_model(r)

func _initialize():
	var r=Run.new()
	r.prepare_run(0,27)
	check(r.buy("edge") and r.begin_prepared_stage(),"Choose Hunter and buy starting edge before plain")
	check(not r.upgrade_item("edge"),"No item enhancement inside combat")
	check(camp_gate(r) and r.pending_stage==1 and r.stage==0 and not r.upgrade_item("edge"),"Plain opens original buying camp, not upgrade-only")
	r.shop.add_gold(68)
	check(r.buy("heart") and r.buy("health_potion") and r.buy("health_potion"),"Prepare actual cave loadout")
	check(r.begin_prepared_stage() and r.stage==1 and not r.boss_defeated,"Cave is second stage and doesn't trigger unlock")
	r.gain_xp(470)
	check(camp_gate(r) and r.pending_stage==2 and r.stage==1 and r.state=="preparing","Cave gate opens ice staging without starting it")
	r.shop.add_gold(76)
	var cash0:int=r.shop.gold
	check(not r.buy("well") and not r.upgrade_item("well") and not r.upgrade_item("health_potion") and r.shop.gold==cash0,"Late camp rejects new gear and unowned or consumable upgrades")
	var hp0:float=r.hp
	check(r.upgrade_item("heart") and r.shop.bonus("max_hp")==225 and r.hp==hp0+75.0 and r.max_hp==r.stats().hp+225.0,"Tier II HP ratio and cap change once")
	var cash1:int=r.shop.gold
	check(not r.upgrade_item("heart") and r.shop.gold==cash1,"Repeat II purchase doesn't debit twice")
	check(r.upgrade_item("edge") and r.shop.bonus("damage")==21 and r.begin_prepared_stage() and r.stage==2,"Upgrade damage and enter actual third stage")
	check(r.foes.size()==9 and r.foes[-1].is_boss and r.foes[-1].style=="archer_boss" and r.foes[-1].sprite=="archer" and r.foes[-1].hp==1649,"Ice world contains eight neutrals and one full boss at the end")
	var boss:Dictionary=r.foes[-1]
	check(boss.x>r.width()-1100.0 and not r.near_gate() and not r.boss_defeated,"Boss far at the end; no shortcut or unlock")
	r.foes.clear()
	r.advance(STEP,0.0,false)
	check(r.state=="combat" and not r.boss_defeated,"No false victory if list empties without actual boss death")
	r.foes.append(boss)
	r.p=Vector2(boss.x-275.0,Run.FLOOR)
	r.grounded=true
	var aim_bolts:=0
	var fan_bolts:=0
	var seen_aim:=false
	var seen_fan:=false
	hp0=r.hp
	for i in range(440):
		r.advance(STEP,0.0,false)
		seen_aim=seen_aim or (boss.wind>0.0 and boss.boss_mode=="aim")
		seen_fan=seen_fan or (boss.wind>0.0 and boss.boss_mode=="volley")
		var aim_live:=0
		var fan_live:=0
		for bolt in r.bolts:
			if bolt.kind!="ice_boss": continue
			if bolt.volley: fan_live+=1
			else: aim_live+=1
		aim_bolts=maxi(aim_bolts,aim_live)
		fan_bolts=maxi(fan_bolts,fan_live)
		if aim_bolts==1 and fan_bolts==3 and r.hp<hp0: break
	check(seen_aim and seen_fan and aim_bolts==1 and fan_bolts==3 and r.hp<hp0,"Actual telegraphed aimed and fan shots damage a stationary hero")
	check(r.slow==0.0 and r.state=="combat","Boss hits don't force stun or immobilize")
	var ticks:=0
	while r.state=="combat" and not r.boss_defeated and ticks<1300:
		var dx:float=boss.x-r.p.x
		r.face=1 if dx>=0 else -1
		var input_axis:=signf(dx) if absf(dx)>69 else 0.0
		if boss.wind<.24 and boss.wind>.18 and absf(dx)<240 and r.grounded: r.jump()
		if absf(dx)<240 and r.grounded: r.ability(1)
		if absf(dx)<150: r.ability(0)
		if r.hp < r.max_hp-180:
			var slot: int = r.shop.consumables.find("health_potion")
			if slot>=0: r.use_item(slot)
		r.advance(STEP,input_axis,true)
		ticks+=1
	check(r.state=="combat" and r.boss_defeated and r.gate_open() and boss.hp==0.0 and r.hp>0 and r.foes.is_empty(),"A bought, upgraded Hunter defeats boss with real hits, unlocking through true victory")
	var ending_hp:float=r.hp
	r.prepare_run(0,27)
	check(not r.boss_defeated,"New run clears per-run defeat flag")
	print("BADGAME v5 third stage / boss: ",errors,"; duel steps ",ticks," / remaining HP ",ending_hp)
	quit(1 if not errors.is_empty() else 0)
