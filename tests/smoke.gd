extends SceneTree

const Run = preload("res://game/run_model.gd")
const Checkpoint = preload("res://game/run_checkpoint.gd")
const Arena = preload("res://game/arena.tscn")
var slot := Checkpoint.new()

func _init() -> void:
	slot.path = "user://test-%d.checkpoint" % OS.get_process_id()
	call_deferred("test_game")

func test_game() -> void:
	for hero in Run.STATS.HEROES.size():
		for mode in 3:
			test_route(hero,mode,54321+hero*10+mode)
	test_previous_layout_checkpoint()
	test_swamp_movement()
	test_human_and_balance()
	test_transformed_dash()
	test_damage()
	test_supports()
	test_economy()
	test_tool_choice()
	test_encounters()
	test_encounter_balance()
	test_creep_variants()
	test_moth_toad()
	test_hidden_halls()
	test_pull()
	test_battle_feedback()
	test_boss_hud()
	test_second_phases()
	test_shieldbearer()
	await test_sound()
	await test_menu()
	slot.clear()
	print("BadGame tests passed")
	quit()

func test_route(hero: int, mode: int, seed_value: int) -> void:
	var r := Run.new(true)
	r.difficulty = mode
	r.prepare_run(hero,seed_value)
	assert(r.begin_prepared_stage())
	assert(r.shop.gold==20)
	for stage in 4:
		assert(r.stage==stage and r.foes.size()>0)
		assert(r.combat_solids==r.rocks()+r.scaffolds()+r._escape_steps())
		assert(slot.save(r))
		var data=slot.read()
		if hero<4 and stage==0:
			for field in ["swamp","growth","hook_bonus","dive_ready"]: data.erase(field)
		var copy = slot.restore(data,false)
		assert(copy!=null and copy.stage==stage and copy.hero==hero and copy.difficulty==mode)
		assert(copy.world.run_seed==seed_value and copy.combat_solids==r.combat_solids)
		assert(copy.foes.size()==r.foes.size() and copy.gate_x()==r.gate_x())
		assert(copy.shop.snapshot()==r.shop.snapshot() and copy.active_passive_info()==r.active_passive_info())
		assert(copy.hp==r.hp and copy.mana==r.mana and copy.low_hp==r.low_hp)
		assert(copy.skill_ranks==r.skill_ranks and copy.xp==r.xp and copy.level==r.level)
		assert(copy.rng.randi()==r.rng.randi() and copy.cooldowns==r.cooldowns)
		assert(copy.ghost_trace._frames==r.ghost_trace._frames)
		r = copy
		r.jump()
		for tick in 12: r.advance(1.0/60,1.0,false)
		assert(r.p.is_finite() and r.p.x>130)
		if stage==3:
			r.ghost_trace.capture(r,true)
			assert(Run.GhostTrace._valid_prefix(r.ghost_trace._frames,roundi(r.elapsed*1000),3,r.hero))
			test_marsh(r)
			break
		r.p = Vector2(r.gate_x(),Run.FLOOR+(r.world.crossing(stage).depth() if stage==2 else 0))
		if stage>0: assert(not r.enter_gate())
		if stage==1: r.mine_boss_defeated = true
		if stage==2: r.boss_defeated = true
		r.gain_xp(77)
		r.hp -= 12
		r.cooldowns[0] = 2.5
		assert(r.enter_gate() and slot.save(r))
		var options := r.passive_draft_options()
		r = slot.restore(slot.read(),false)
		assert(r.has_passive_draft() and r.passive_draft_options()==options)
		assert(not r.begin_prepared_stage() and r.choose_passive(options[0].id))
		if stage==0:
			r.shop.add_gold(500)
			assert(r.buy("heart") and r.buy("health_potion") and r.buy("health_potion"))
			assert(r.buy("dash_sigil") and not r.buy("dash_sigil"))
		elif stage==1:
			assert(r.upgrade_item("heart"))
		else:
			assert(r.upgrade_item("heart",2,"alternate"))
		r.refresh_equipped_caps()
		assert(r.begin_prepared_stage())

func test_marsh(r) -> void:
	r.final_boss_defeated=true
	r.advance(.016,0,false)
	assert(r.swamp and r.state=="combat" and slot.save(r))
	var saved=slot.restore(slot.read(),false)
	assert(saved and saved.swamp and saved.hp==r.hp and saved.swamp.decks==r.swamp.decks)
	assert(saved.hall.door==r.hall.door and saved.encounter.foot==r.encounter.foot and saved.encounter.kind==r.encounter.kind)
	var marsh_start:Vector2=r.p
	r.p=r.encounter.foot
	assert(r.world_action()=="encounter")
	assert(r.encounter.choose(r,0) and not r.encounter.choose(r,0))
	r.p=r.hall.door
	assert(r.world_action()=="hall")
	r.hall.start()
	var bank_gold:int=r.shop.gold
	for mark in r.hall.marks:
		r.hall.feet=r.hall.platforms[mark]
		r.hall.step(r,0,0)
	r.hall.feet=r.hall.platforms.back()
	r.hall.step(r,0,0)
	r.hall.step(r,0,0)
	assert(r.hall.complete and r.shop.gold==bank_gold+r.hall.gold)
	r.p=marsh_start
	r.tools.held="harpoon"
	r.tools.ready_at=0
	r.face=1
	r.foes[0].x=r.p.x+180
	r.foes[0].y=r.p.y
	r.tools.use(r)
	assert(r.tools.active())
	var before:float=r.p.x
	r.move(.016,0,0)
	assert(r.p.x>before)
	r=saved
	# Movement only: isolate reachability from combat balance.
	for frame in 2600:
		r.immunity=2
		if r.grounded: r.jump()
		r.advance(1./60,1,false)
		if r.swamp.scene>0: break
	assert(r.swamp.scene>0 and not r.swamp.water._return_started)
	finish_marsh_dialogue(r,150)
	for frame in 1300:
		r.immunity=2
		if r.grounded: r.jump()
		r.advance(1./60,-1,false)
		if r.swamp.story.phase==r.swamp.story.Phase.SEEKER: break
	assert(r.swamp.water._return_started and r.foes.size()==1)
	assert(r.foes[0].swamp_mutant=="seeker" and r.swamp.locked())
	var start:Vector2=r.p
	var scene_cam:float=r.swamp.camera_target(r)
	assert(absf(r.foes[0].x-scene_cam-480.0)<440.0 and absf(r.p.x-scene_cam-480.0)<440.0)
	for frame in 30: r.advance(1./60,1,true)
	assert(r.p==start and r.arrows.is_empty())
	finish_marsh_dialogue(r,42)
	assert(not r.swamp.locked())
	r.harm(r.foes[0],99999)
	for frame in 2: r.advance(1./60,0,false)
	assert(r.foes.size()==2 and r.swamp.locked())
	var falling_y:float=r.foes[0].y
	for frame in 35: r.advance(1./60,0,false)
	assert(r.foes[0].y>falling_y and r.bolts.is_empty())
	finish_marsh_dialogue(r,40)
	assert(not r.swamp.locked())
	r.harm(r.foes.back(),99999)
	r.advance(.016,0,false)
	assert(r.state=="combat" and r.foes.size()==1)
	r.harm(r.foes.back(),99999)
	for frame in 160: r.advance(1./60,0,false)
	assert(r.state=="won")

func finish_marsh_dialogue(r,frames:int)->void:
	for frame in frames: r.advance(1./60,0,false)
	assert(r.swamp.dialogue_ready())
	var p:Vector2=r.p
	var line:int=r.swamp.line_index
	r.advance(.1,1,true)
	assert(r.p==p and r.swamp.line_index==line and r.swamp.dialogue_ready())
	while r.swamp.dialogue_ready(): r.swamp.advance_dialogue()
	r.advance(1./60,0,false)

func test_previous_layout_checkpoint() -> void:
	var r := Run.new(true)
	r.prepare_run(2,1234)
	assert(r.begin_prepared_stage())
	r.shop.add_gold(50)
	assert(slot.save(r))
	var data := slot.read()
	assert(not data.frames.is_empty())
	var current := slot.restore(data,false)
	assert(current!=null and current.ghost_trace._recording)
	# Simulate a checkpoint written before the stage geometry changed.
	data.map[0] = int(data.map[0]) ^ 1
	var old := slot.restore(data,false)
	assert(old!=null and old.world.run_seed==1234 and old.hero==r.hero)
	assert(old.shop.snapshot()==r.shop.snapshot() and old.hp==r.hp)
	assert(not old.ghost_trace._recording and old.ghost_trace._frames.is_empty())

func test_swamp_movement() -> void:
	var r := Run.new(true)
	r.start(1,123)
	r.stage=3
	r.swamp=r.Chapter.new()
	r.swamp.enter(r)
	r.foes.clear()
	r.fury=1.0
	r.slow=1.0
	var start := r.p
	r.move(1.0/60,1.0,0.0)
	assert(is_equal_approx(r.p.x-start.x,r.player_run_speed()/60.0))
	r.shop.add_gold(r.ShopNext.DASH_PRICE)
	assert(r.shop.buy(r.ShopNext.DASH_SIGIL))
	start=r.p
	assert(not r.press_gear_dash(1))
	assert(r.press_gear_dash(1))
	for step in 24:
		r.move(1.0/60,0.0,0.0)
		if not r.gear_dash.active(): break
	assert(not r.gear_dash.active())
	assert(is_equal_approx(r.p.x-start.x,r.GearDash.DISTANCE) and r.dash_resolved_guard)
	r.move(1.0/60,0.0,0.0)
	assert(not r.dash_resolved_guard and not r.dash_contact_frame)
	r.gear_dash.reset()
	assert(not r.press_gear_dash(1))
	assert(r.press_gear_dash(1))
	r.night_stun_left=.5
	start=r.p
	r.move(1.0/60,0.0,0.0)
	assert(r.p==start and not r.gear_dash.active() and not r.dash_resolved_guard)

func test_transformed_dash() -> void:
	var r:=Run.new(true)
	r.start(4,123)
	for altered in [false,true]:
		r.gear_dash.reset()
		if altered: r.ability(1)
		assert(not r.press_gear_dash(1))
		assert(r.press_gear_dash(1))
		var moved:=0.0
		for i in 17:
			var dx:float=r.gear_dash.request_dx(.01)
			r.gear_dash.finish_step(dx,dx)
			moved+=dx
		assert(r.gear_dash.active()!=altered)
		if altered: assert(is_equal_approx(moved,156.0))

func test_human_and_balance() -> void:
	var r:=Run.new(true)
	r.prepare_run(4,123)
	assert(r.begin_prepared_stage())
	var health:=r.max_hp
	r.ability(1)
	assert(r.human.altered and r.mana==300 and is_equal_approx(r.hp,health*.7))
	r.press_attack()
	for i in 90: r.advance(1./60,0,true)
	r.advance(.016,0,false)
	assert(r.arrows.size()==1 and is_equal_approx(r.mana,150))
	r.harm(r.foes[0],9999)
	r.advance(.016,0,false)
	assert(slot.save(r))
	var saved=slot.restore(slot.read(),false)
	assert(saved and saved.human.altered and saved.mana==r.mana)
	saved.ability(0)
	assert(saved.human.allies.snapshot().size()==1)
	r.start(1,123)
	r.ability(1)
	assert(r.archer_burst.size()==1 and r.archer_burst[0].x==250)
	r.start(2,123)
	assert(r.max_hp==950)
	r.hp=500
	r.harm(r.foes[0],9999)
	r.advance(.016,0,false)
	assert(r.max_hp==955 and r.hp>547)
	r.start(0,123)
	r.finish_dive()
	r.dive_stun=0
	r.jump()
	assert(not r.can_prime_dive())
	r.press_attack()
	assert(not r.diving and r.hit_cd>0)

func test_damage() -> void:
	var r := Run.new(true)
	r.start(0,1234)
	var foe: Dictionary = r.foes[0]
	var hp: float = foe.hp
	r.harm(foe,10)
	assert(foe.hp<hp)
	r.prepare_run(0,1234)
	assert(r.begin_prepared_stage() and slot.save(r))
	assert(DirAccess.rename_absolute(slot.path,slot.path+".prev")==OK)
	assert(slot.read().seed==1234)
	slot.clear()
	var file := FileAccess.open(slot.path,FileAccess.WRITE)
	file.store_buffer(PackedByteArray([1,2,3]))
	file.close()
	assert(slot.read().is_empty())
	slot.clear()

func test_supports() -> void:
	var r := Run.new(true)
	r.start(0,1234)
	r.stage = 1
	r.enter_stage()
	var lift = r._mine_lift
	lift.present = true
	lift.docked_top = true
	lift.x = r.p.x
	lift.y = 220.0
	r.p.y = lift.y-1
	r.grounded = false
	r.v.y = 100
	r.move(0.02,0,0)
	assert(r.grounded and r.p.y==lift.y and not r.combat_solids.has(lift.deck()))
	r.stage = 2
	r.enter_stage()
	var deck := Rect2(100,220,60,8)
	r._ice_bridge.enter({"rect":deck})
	r._refresh_combat_geometry()
	assert(r.combat_solids.has(deck))
	r.p = Vector2(130,220)
	r._update_ice_bridge()
	r.elapsed += 2.0
	r._update_ice_bridge()
	assert(not r.combat_solids.has(deck) and not r.grounded)

func test_economy() -> void:
	var r := Run.new(true)
	r.start(0,100)
	r.p.x = r.world.cabin(0)
	assert(r.interact_world() and r.merchant_shop)
	r.shop.add_gold(204)
	assert(r.buy("edge") and r.shop.gold==154)
	assert(r.upgrade_item("edge",1) and r.shop.gold==89)
	assert(not r.upgrade_item("edge",1) and not r.upgrade_item("edge",2))
	r.shop.add_gold(1)
	assert(r.upgrade_item("edge",2,"alternate"))
	assert(r.shop.gold==0 and r.shop.net_worth()==205 and r.shop.item_branch("edge")=="alternate")
	r.shop.add_gold(205)
	assert(not r.upgrade_item("edge",2) and r.shop.gold==205)
	assert(r.buy("dash_sigil") and r.shop.gold==0 and r.shop.net_worth()==410)
	r.shop.add_gold(500)
	for id in Run.FieldTools.IDS: assert(not r.shop.can_buy(id) and not r.buy(id))
	assert(r.shop.gold==500)

func test_tool_choice() -> void:
	var r := Run.new(true)
	for seed_value in 5:
		r.start(0,seed_value)
		var found := []
		for stage in 4:
			r.stage = stage
			r.enter_stage()
			if r.tools.offer=="": continue
			assert(not found.has(r.tools.offer))
			found.append(r.tools.offer)
			r.p = r.tools.site
			assert(r.world_action()=="take_tool")
		assert(found.size()==3)
	r.prepare_run(0,2)
	assert(r.begin_prepared_stage() and slot.save(r))
	assert(not r.tools.take(r))
	r.p = r.tools.site
	var offered: String = r.tools.offer
	assert(r.interact_world() and r.tools.held==offered and not r.tools.take(r))
	assert(slot.remember_tool(r) and not slot.remember_tool(r))
	r = slot.restore(slot.read(),false)
	assert(r.tools.held==offered and r.p.x==130 and r.tools.offer=="")
	for stage in range(1,4):
		r.stage = stage
		r.enter_stage()
		assert(r.tools.offer=="" and r.tools.held==offered)
	r.start(0,2)
	assert(r.tools.held=="" and r.tools.offer==offered)
	slot.clear()

func test_hidden_halls() -> void:
	var r:=Run.new(true)
	for seed_id in [1,9,99,126]:
		r.start(0,seed_id)
		for s in 4:
			r.stage=s
			r.enter_stage()
			var h:=r.hall
			assert(h.door.is_finite())
			r.p=h.door
			r.grounded=true
			assert(r.world_action()=="hall")
			var gold:int=r.shop.gold
			h.start()
			h.feet=h.platforms.back()
			h.step(r,.016,0)
			assert(not h.complete)
			for index in h.marks:
				h.feet=h.platforms[index]
				h.step(r,.016,0)
			h.start()
			assert(h.collected==7)
			for visit in 2:
				h.feet=h.platforms.back()
				h.step(r,.016,0)
				assert(h.complete and r.shop.gold==gold+24+s*4)
				h.start()

func test_moth_toad() -> void:
	var r := Run.new(true)
	r.start(0,123)
	for scenario in ["double","pollen","leap","immune","escape","triple"]:
		var moth:bool=scenario in ["double","pollen"]
		var kind:="moth" if moth else "toad"
		var e:Dictionary=r.foes.filter(func(f): return Run.CreepActions.mode(f)==kind)[0].duplicate(true)
		e.x=270.0
		e.home=e.x
		e.y=r.floor_y_at(e.x)
		e.attack_count=2 if scenario in ["pollen","triple"] else 1
		e.returning=false
		e.falling=false
		r.p=Vector2(350,r.floor_y_at(350))
		r.immunity=0
		r.night_stun_left=0
		r.creep_pools.clear()
		r.bolts.clear()
		var hp:float=r.hp
		assert(Run.CreepActions.begin(r,e,r.p-Vector2(0,30)))
		assert(Run.CreepActions.advance(r,e,1.2))
		if scenario=="triple":
			assert(r.bolts.size()==3)
			for b in r.bolts: assert(Run.CreepActions.spit(r,b,.5))
			assert(r.creep_pools.size()==3)
			assert(r.creep_pools[0].pos.x<r.creep_pools[1].pos.x and r.creep_pools[1].pos.x<r.creep_pools[2].pos.x)
			continue
		if not moth:
			assert(e.creep_cast.kind=="leap" and not Run.CreepContact.solid(e))
			if scenario=="immune": r.immunity=1
			if scenario=="escape": r.p.x+=90
			assert(Run.CreepActions.advance(r,e,.24) and r.foe_hover(e)>70)
			assert(Run.CreepActions.advance(r,e,.25))
			assert((r.hp<hp)==(scenario=="leap") and (r.night_stun_left>0)==(scenario=="leap"))
			assert(Run.CreepContact.solid(e))
			continue
		assert(Run.CreepActions.advance(r,e,.36))
		assert(Run.CreepActions.advance(r,e,.36))
		if scenario=="double":
			assert(e.creep_cast.phase=="tell" and not e.creep_cast.double_dive)
			for dt in [.6,.36,.36]: assert(Run.CreepActions.advance(r,e,dt))
			assert(not e.has("creep_cast") and e.attack_count==2)
		else:
			assert(r.creep_pools.size()==1)
			r.immunity=0
			r.p.x+=100
			hp=r.hp
			Run.CreepActions.tick_pools(r,.34)
			assert(r.hp==hp and r.creep_pools[0].ticks==0)
			r.p.x-=100
			for i in 3:
				r.immunity=0
				hp=r.hp
				Run.CreepActions.tick_pools(r,.66)
				assert(r.hp<hp)
			Run.CreepActions.tick_pools(r,.5)
			assert(r.creep_pools.is_empty())

func test_creep_variants() -> void:
	var r := Run.new(true)
	r.start(0,123)
	for kind in ["ram","bird","mole"]:
		var e:Dictionary=r.foes.filter(func(f): return Run.CreepActions.mode(f)==kind)[0]
		e.x=350.0
		e.home=e.x
		e.y=r.floor_y_at(e.x)
		e.returning=false
		e.falling=false
		for i in 4:
			r.p=Vector2(390,e.y)
			r.immunity=0
			var hp:float=r.hp
			assert(Run.CreepActions.begin(r,e,r.p-Vector2(0,30)))
			var cast:Dictionary=e.creep_cast
			if kind=="bird":
				r.bolts.clear()
				assert(Run.CreepActions.advance(r,e,2))
				assert(r.bolts.size()==(3 if i%2==0 else 5))
				var hits:=0
				for b in r.bolts:
					r.immunity=0
					var before:float=r.hp
					r.p=b.pos+Vector2(0,30)
					Run.CreepActions.feather(r,b,.01)
					if r.hp<before: hits+=1
				assert(hits==1)
			elif kind=="ram":
				if i%2==0:
					assert(cast.kind=="ram")
					Run.CreepActions.cancel(r,e)
					continue
				assert(cast.kind=="stomp")
				if i==3: r.p.y-=40
				assert(Run.CreepActions.advance(r,e,2))
				assert((r.hp<hp)==(i==1))
			else:
				assert(cast.radius==(42.0 if i%2==0 else 64.0))
				r.p=cast.spot+Vector2(cast.radius+(1 if i>=2 else -1),0)
				assert(Run.CreepActions._ground_has(r,cast.spot,cast.radius,cast.terrain)==(i<2))
				Run.CreepActions.cancel(r,e)

func test_encounter_balance() -> void:
	var r := Run.new(true)
	r.difficulty=Run.Challenge.HARD
	r.start(0,123)
	r.stage=3
	r.enter_stage()
	var event := r.encounter
	r.p=event.foot
	r.grounded=true
	event.kind=Run.Encounter.Kind.CHESTS
	r.hp=r.max_hp-13
	r.mana=r.max_mana-7
	assert(event.options(r)[1][1]=="+7 маны" and event.options(r)[2][1]=="+13 здоровья")
	var gold: int=r.shop.gold
	assert(event.options(r)[0][1]=="+41 золота" and event.choose(r,0))
	assert(r.shop.gold==gold+41 and not event.choose(r,0))
	r.enter_stage()
	event=r.encounter
	r.p=event.foot
	r.grounded=true
	event.kind=Run.Encounter.Kind.WAVES
	assert(event.payout(r)==79 and event.choose(r,0))
	gold=r.shop.gold
	r.p.x+=500
	event.step(r)
	assert(event.return_by>r.elapsed and not event.complete)
	r.elapsed+=1.9
	r.p=event.foot
	event.step(r)
	assert(event.return_by<0 and event.wave==1 and event.fighters.size()==1)
	r.p.x+=500
	event.step(r)
	r.elapsed+=2.1
	event.step(r)
	assert(event.complete and event.fighters.is_empty() and r.shop.gold==gold)

	var human_run := Run.new(true)
	human_run.start(Run.STATS.HUMAN,123)
	var human_event := Run.Encounter.new()
	human_event.foot=human_run.p
	human_event.kind=Run.Encounter.Kind.CHESTS
	assert(not human_event.unavailable(human_run,1).is_empty())
	assert(not human_event.choose(human_run,1) and not human_event.complete and human_run.mana==0)
	human_run.tools.held="lamp"
	human_event.kind=Run.Encounter.Kind.VAULT
	gold=human_run.shop.gold
	assert(human_event.options(human_run)[0][1]=="+45 золота")
	assert(human_event.choose(human_run,0) and human_run.shop.gold==gold+45)
	assert(human_run.human.usable_mana()==0 and human_run.mana==0)
	human_run.mana_well.present=true
	human_run.mana_well.foot=human_run.p
	assert(human_run.mana_well.status(human_run)==Run.ManaWell.NO_FORM)
	assert(not human_run.mana_well.use(human_run) and human_run.mana_well.used_at<0.0)

	human_run.human.altered=true
	human_run.human.restore_mana(25.0)
	human_run.mana=human_run.human.usable_mana()
	human_event.complete=false
	human_event.kind=Run.Encounter.Kind.CHESTS
	assert(human_event.options(human_run)[1][1]=="+120 маны")
	assert(human_event.choose(human_run,1) and not human_event.choose(human_run,1))
	assert(human_run.human.usable_mana()==145 and human_run.mana==145)
	human_event.complete=false
	human_event.kind=Run.Encounter.Kind.VAULT
	assert(human_event.choose(human_run,0))
	assert(human_run.human.usable_mana()==human_run.max_mana and human_run.mana==human_run.max_mana)

	human_run.human._mana=50.0
	human_run.mana=human_run.human.usable_mana()
	assert(human_run.mana_well.use(human_run))
	assert(human_run.human.usable_mana()==human_run.max_mana and human_run.mana==human_run.max_mana)
	assert(not human_run.mana_well.use(human_run))

	for which in [Run.STATS.HUMAN,Run.STATS.SHIELDBEARER]:
		var damage_run := Run.new(true)
		damage_run.start(which,123)
		var inventory:Variant=damage_run.shop
		inventory.add_gold(205)
		assert(inventory.buy("well") and inventory.upgrade("well"))
		assert(inventory.upgrade("well",3,2,Run.ShopNext.ALTERNATE))
		if which==Run.STATS.HUMAN:
			damage_run.human.altered=true
			damage_run.human.restore_mana(50.0)
		damage_run.mana=50.0
		var target:Dictionary=damage_run.foes.front()
		damage_run.harm(target,30.0,false,"snap" if which==Run.STATS.HUMAN else "attack")
		assert(damage_run.mana==50.0)
		var before:float=target.hp
		var source:String=Run.HumanPlayer.SUMMON_DAMAGE_SOURCE if which==Run.STATS.HUMAN else "shield_bash"
		damage_run.harm(target,50.0,false,source)
		var refunded:=50.0+(before-float(target.hp))*.2
		assert(refunded>50.0 and is_equal_approx(damage_run.mana,refunded))
		if which==Run.STATS.HUMAN:
			assert(is_equal_approx(damage_run.human.usable_mana(),refunded))
			damage_run.human.altered=false
			damage_run.mana=0.0
			damage_run.harm(target,30.0,false,source)
			assert(damage_run.mana==0.0 and is_equal_approx(damage_run.human._mana,refunded))

func test_encounters() -> void:
	var r := Run.new(true)
	r.start(0,123)
	var kinds := []
	for stage in 4:
		r.stage=stage
		r.enter_stage()
		assert(r.encounter.kind not in kinds and r.encounter.foot.is_finite())
		kinds.append(r.encounter.kind)
	for kind in Run.Encounter.TITLES.size():
		r.prepare_run(0,123)
		assert(r.begin_prepared_stage())
		var event := r.encounter
		event.kind=kind
		r.p=event.foot
		r.grounded=true
		assert(r.world_action()=="encounter")
		if kind==Run.Encounter.Kind.FORGE:
			assert(event.choose(r,0) and r.shop.gold==Run.START_GOLD+30)
			assert(not event.choose(r,0))
			r.prepare_run(0,123)
			assert(r.begin_prepared_stage())
			event=r.encounter
			event.kind=kind
			r.p=event.foot
			r.grounded=true
			r.shop.add_gold(30)
			assert(r.shop.buy("edge"))
		if kind==Run.Encounter.Kind.VAULT:
			assert(not event.choose(r,0))
			r.tools.held="hook"
		if kind==Run.Encounter.Kind.MERCHANT:
			assert(not event.choose(r,0))
			r.shop.add_gold(105)
		var gold: int = r.shop.gold
		assert(event.choose(r,0) and not event.choose(r,0))
		match kind:
			Run.Encounter.Kind.ALTAR:
				assert(r.cursed and r.max_hp<r.stats().hp)
			Run.Encounter.Kind.MERCHANT:
				assert(r.blessing=="armor" and r.shop.gold==gold-105)
			Run.Encounter.Kind.FORGE:
				assert(r.shop.item_tier("edge")==2 and r.shop.gold==gold)
			Run.Encounter.Kind.CHESTS:
				assert(r.shop.gold==gold+55 and not event.choose(r,1))
			Run.Encounter.Kind.VAULT:
				assert(r.shop.gold==gold+45)
			_:
				for wave in (3 if kind==Run.Encounter.Kind.WAVES else 1):
					assert(event.fighters.size()==wave+1)
					for enemy in event.fighters: r.harm(enemy,9999)
					r.advance(.016,0,false)
					r.elapsed+=1.4
					event.step(r)
				assert(event.complete and r.shop.gold==gold+(75 if kind==Run.Encounter.Kind.WAVES else 65))
		assert(slot.save(r))
		var restored=slot.restore(slot.read(),false)
		assert(restored!=null and restored.blessing==r.blessing and restored.cursed==r.cursed)

func test_pull() -> void:
	var r := Run.new(true)
	r.start(0,100)
	var enemy: Dictionary = r.foes[0]
	r.foes.clear()
	r.tools.held = Run.FieldTools.HARPOON
	assert(r.tools.use(r)!="" and r.tools.ready_at==0)
	enemy.x = 320.0
	enemy.y = r.p.y
	enemy.hover = 0.0
	r.foes.append(enemy)
	var wall := Rect2(205,r.p.y-140,24,140)
	r.rocks().append(wall)
	r._refresh_combat_geometry()
	assert(r.tools.use(r)!="" and r.tools.ready_at==0)
	r.rocks().erase(wall)
	r._refresh_combat_geometry()
	assert(r.tools.use(r)=="" and r.tools.active())
	for frame in 24: r.move(1.0/60,0,0)
	assert(r.p.x>240 and r.p.x<enemy.x and enemy.x==320 and not r.tools.active())
	r.tools.use(r)
	assert(not r.tools.active() and r.tools.ready_at==5)
	r.start(0,100)
	r.tools.held = Run.FieldTools.HOOK
	r.foes.clear()
	var deck := Rect2(200,r.p.y-118,160,8)
	r.world.scaffolds(0).append(deck)
	r.rocks().append(wall)
	r._refresh_combat_geometry()
	assert(r.tools.use(r)!="" and r.tools.ready_at==0)
	r.rocks().erase(wall)
	r._refresh_combat_geometry()
	r.tools.preview(r)
	assert(r.tools.aim.is_finite())
	assert(r.tools.use(r)=="" and r.tools.active())
	for frame in 40: r.move(1.0/60,0,0)
	assert(r.grounded and r.p.y==deck.position.y and r.p.x>=deck.position.x)

func test_battle_feedback() -> void:
	var r := Run.new(true)
	var fx := preload("res://game/battle_ink.gd").new()
	r.impact_cue.connect(fx.strike)
	r.start(0,100)
	var foe: Dictionary = r.foes[0]
	foe.x = r.p.x+55
	foe.facing = -1
	foe.y = r.p.y
	foe.hover = 0.0
	r.passives._owned.append("third_cut")
	r.passives._landed_swings = 2
	r.attack()
	assert(r.effects.any(func(e): return e.get("critical",false)))
	assert(fx.hold(.017) and fx.hold(.017) and not fx.hold(.017))
	assert(fx.offset(0)==Vector2.ZERO and fx.offset(2).length()>fx.offset(1).length())
	r.harm(foe,99999)
	r.advance(.016,0,false)
	assert(r.effects.any(func(e): return e.kind=="dissolve"))
	assert(not r.foes.has(foe))
	fx.tick(1.0)
	assert(fx.offset(2)==Vector2.ZERO)

func test_shieldbearer() -> void:
	var r := Run.new(true)
	r.start(Run.STATS.SHIELDBEARER,100)
	var unlocks := preload("res://game/hero_unlocks.gd").new()
	unlocks.save_path = "user://shield-unlock-%d.cfg" % OS.get_process_id()
	assert(not unlocks.available(r.hero) and not unlocks.record_mine_victory(r))
	r.stage=1
	r.mine_boss_defeated=true
	assert(unlocks.record_mine_victory(r))
	unlocks.shieldbearer_unlocked=false
	unlocks.load_saved()
	assert(unlocks.available(r.hero))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(unlocks.save_path))
	r.stage=0
	var foe: Dictionary = r.foes[0]
	foe.x=r.p.x+54
	foe.y=r.p.y
	foe.hover=0
	var health: float = foe.hp
	r.ability(0)
	assert(foe.hp<health and foe.stun>0 and r.cooldowns[0]>0)
	health=foe.hp
	r.ability(0)
	assert(foe.hp==health)
	r.ability(1)
	assert(r.shield_guarding())
	health=r.hp
	r._apply_incoming(100.0,foe)
	assert(is_equal_approx(health-r.hp,60.0))
	health=r.hp
	r._apply_incoming(100.0,{})
	assert(is_equal_approx(health-r.hp,100.0))
	r.cooldowns[1]=Run.SHIELD_GUARD_COOLDOWN-Run.SHIELD_GUARD_TIME-.01
	assert(not r.shield_guarding())
	assert(Run.GhostTrace._allowed_slot(r.hero,0))

func test_boss_hud() -> void:
	var model := Run.new(true)
	model.start(0,100)
	var hud := preload("res://game/battle_ink.gd").new()
	var visible := Rect2(model.p-Vector2(100,160),Vector2(400,200))
	var boss: Dictionary = model.foes[0]
	boss.is_boss=true
	boss.mini_boss=false
	boss.x=model.p.x+80.0
	boss.y=model.p.y
	hud.enter()
	hud.track_boss(model,visible,.016)
	assert(hud.boss==boss and hud.boss_intro==hud.BOSS_INTRO_TIME)
	boss.hp=boss.max_hp*.5
	hud.track_boss(model,visible,.016)
	assert(hud.boss_ratio(boss)==.5 and hud.boss_trail>.5)
	hud.track_boss(model,visible,1.0)
	assert(hud.boss_trail==.5)
	hud.track_boss(model,Rect2(),.016)
	assert(hud.boss.is_empty())
	hud.track_boss(model,visible,.016)
	assert(hud.boss==boss and hud.boss_intro==0)
	boss.hp=0.0
	hud.track_boss(model,visible,.016)
	assert(hud.boss.is_empty())

func test_second_phases() -> void:
	var r := Run.new(true)
	r.start(0,123)
	r.stage=1
	r.enter_stage()
	var boss: Dictionary = r.foes.filter(func(e): return e.style=="seeker_boss")[0]
	# Reproduce triggering the second phase near the east portal on mobile.
	r.p=Vector2(r.gate_x(),boss.y)
	var gold: int = r.shop.gold
	r.harm(boss,99999)
	r.advance(.016,0,false)
	assert(r.phases.cinematic and not r.gate_open() and r.shop.gold==gold)
	var x := r.p.x
	for i in 270:
		if r.phases.dialogue_ready():
			var age:float=r.phases.age
			var line:int=r.phases.phase_line
			var time:=r.elapsed
			r.advance(.1,1.0,true)
			assert(r.elapsed==time)
			assert(r.p.x==x and r.phases.age==age and r.phases.phase_line==line)
			r.phases.advance_dialogue()
		r.advance(1.0/60,0,false)
		if not r.phases.cinematic: break
	var frame:Vector2=r.phases.seeker_frame(r)
	assert(r.p.x-frame.x>250.0 and r.p.x-frame.x<700.0)
	assert(r.p.y+frame.y<370.0 and not r.near_gate())
	assert(not r.phases.cinematic and r.p.x==x and r.p.y>Run.FLOOR+150)
	assert(is_equal_approx(r.p.y,r.floor_y_at(x)) and r.phases.protected(r,boss))
	r.harm(boss,99999)
	assert(boss.hp>0)
	for e in r.foes:
		if e.get("elite_owner",-1)==boss.combat_id: r.harm(e,99999)
	assert(not r.phases.protected(r,boss))
	r.phases.next_wave=r.elapsed
	r.phases.step(r,.016)
	assert(r.phases.protected(r,boss))
	for e in r.foes:
		if e.get("elite_owner",-1)==boss.combat_id: r.harm(e,99999)
	var shaft=r.world.crossing(1)
	shaft.target=r.p
	shaft.rock_at=shaft.WARNING
	r.immunity=0
	var before := r.hp
	shaft.step(r,shaft.FALL_TIME)
	assert(r.hp<before and r.night_stun_left>0 and shaft.next_rock<2.0)
	r.harm(boss,99999)
	r.advance(.016,0,false)
	assert(r.mine_boss_defeated and r.shop.gold==gold+boss.gold)
	r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
	assert(r.enter_gate())
	r.stage=2
	r.enter_stage()
	var path=r.world.crossing(2)
	path.broken=2.0
	boss=r.foes.filter(func(e): return e.style=="archer_boss")[0]
	r.p=Vector2(boss.x-140,boss.y)
	r.harm(boss,99999)
	r.advance(.016,0,false)
	var copy: Dictionary = r.phases.mirror
	assert(not copy.is_empty())
	var health: float = boss.hp
	r.harm(copy,99999)
	assert(copy.hp==health and boss.hp==health)
	assert(r.phases.cinematic)
	finish_boss_interlude(r)
	var ice_frame:Vector2=r.phases.archer_frame(r)
	assert(r.p.y+ice_frame.y<370.0 and not r.near_gate())
	assert(path.span()>1100 and is_equal_approx(boss.x+copy.x,path.left*2+path.span()))
	var old_x: float = boss.x
	var reflected_x: float = copy.x
	boss.wind=0
	r.phases.swap_at=r.elapsed
	r.phases.step(r,.016)
	assert(is_equal_approx(boss.x,reflected_x) and is_equal_approx(copy.x,old_x))
	r.immunity=0
	var lane := {"pos":r.p-Vector2(0,100),"vel":Vector2.DOWN*575,"floor_y":r.p.y,"source":boss,"cast":{"spent":false}}
	assert(r.DrowBoss.tick_arrow(r,lane,.15) and r.chill_left>0)
	boss.boss_mode="aim"
	boss.aim_point=r.p
	var first := r.bolts.size()
	r.fire_boss_bow(boss,r.foe_center(boss))
	assert(r.bolts.size()==first+2 and r.bolts[first].vel.x==-r.bolts[first+1].vel.x)
	r.harm(boss,99999)
	r.advance(.016,0,false)
	assert(r.boss_defeated and not r.foes.has(copy))
	r.stage=3
	r.enter_stage()
	boss=r.foes.filter(func(e): return e.style=="night_butcher")[0]
	r.p=Vector2(boss.x-300,boss.y)
	boss.hp=boss.max_hp*.5
	r.advance(.016,0.0,false)
	assert(r.phases.cinematic and boss.hunt_started)
	finish_boss_interlude(r)
	r.advance(.016,0.0,false)
	assert(not r.phases.cinematic)
	boss.alert=true
	boss.cooldown=0.0
	r.Night.tick(r,boss,.016)
	assert(boss.boss_mode=="leap" and is_equal_approx(boss.leap_goal.x,r.p.x))
	r.immunity=0.0
	r.Night.Leap.begin(r,boss)
	health=r.hp
	r.Night.Leap.advance(r,boss,.66)
	assert(r.hp<health and r.night_stun_left>0)
	boss.wind=0
	boss.facing=1
	r.p.x=boss.x-50
	health=boss.hp
	r.harm(boss,100)
	assert(is_equal_approx(health-boss.hp,145))

func finish_boss_interlude(r:Run) -> void:
	var count:=0
	var pos:=r.p
	for frame in 100:
		r.advance(1.0/60,0.0,false)
		if r.phases.dialogue_ready():
			var age:float=r.phases.age
			r.advance(.2,1.0,true)
			assert(r.p==pos and r.phases.age==age)
			r.phases.advance_dialogue()
			count+=1
		if not r.phases.cinematic: break
	assert(count==2 and not r.phases.cinematic)

func test_sound() -> void:
	var sound := preload("res://game/soundscape.gd").new()
	root.add_child(sound)
	var score := sound.score
	var r := Run.new(true)
	r.start(0,100)
	for track in score.TRACKS: assert(track.loop and track.get_length()>30)
	sound.mix_run(r,true,1.2)
	var first := score.selected
	assert(score.players[first].stream==score.TRACKS[0] and score.players[first].playing)
	sound.mix_run(r,false,.01)
	assert(score.players[first].stream_paused)
	r.stage = 2
	r.enter_stage()
	var boss: Dictionary = r.foes.filter(func(e): return e.is_boss and not e.mini_boss)[0]
	r.p = Vector2(boss.x-115,boss.y)
	sound.mix_run(r,true,.3)
	assert(score.players[score.selected].stream==score.TRACKS[score.BOSS])
	assert(score.blend[0]>0 and score.blend[1]>0)
	r.foes.erase(boss)
	sound.mix_run(r,true,1.2)
	assert(score.players[score.selected].stream==score.TRACKS[2])
	assert(score.bpm(5.4)==70 and score.bpm(0)==140 and score.bpm(3)>70)
	r.timed_room.phase="active"
	r.timed_room.started = r.elapsed
	sound.mix_run(r,true,.01)
	assert(score.pulse.playing and score.next_beat>r.elapsed+.8)
	r.elapsed+=5
	sound.mix_run(r,true,.01)
	assert(score.next_beat-r.elapsed<.5)
	r.timed_room.phase="success"
	sound.mix_run(r,true,.01)
	assert(not score.pulse.playing)
	sound.set_muted(true)
	assert(score.players[score.selected].stream_paused)
	sound.set_muted(false)
	score.music = 0
	sound.mix_run(r,true,.01)
	assert(score.selected==-1 and sound.bed.playing)
	sound.queue_free()
	await create_timer(.14).timeout

func test_menu() -> void:
	var view = Arena.instantiate()
	view.checkpoint = slot
	root.add_child(view)
	view.soundscape.set_muted(true)
	view.set_physics_process(false)
	view.appearance.save_path = slot.path+".prefs"
	view.open_overlay("audio")
	view.pointer_down(1,view.SHAKE_OPTIONS[0].get_center())
	view.pointer_down(2,view.MUSIC_VOLUME.get_center())
	view.pointer_up(2,view.MUSIC_VOLUME.get_center())
	var settings := preload("res://game/ui_prefs.gd").new()
	settings.save_path = view.appearance.save_path
	settings.load_saved()
	assert(settings.shake==0 and settings.music==.5)
	DirAccess.remove_absolute(settings.save_path)
	view.back()
	view.soundscape.set_muted(true)
	view.challenge.file = slot.path+".cfg"
	assert(view.hero_unlocks.available(4))
	view.hero_unlocks.shieldbearer_unlocked=true
	view.begin(0,100)
	view.model.p.x = view.model.world.cabin(0)
	view.use_world_action()
	view.model.shop.add_gold(185)
	view.pointer_down(1,Vector2(128,235))
	assert(view.shop_preview_id=="edge")
	for i in [0,1,2,3]:
		view.pointer_down(1,view.ShopTree.action_rect(i).get_center())
	assert(view.model.shop.item_branch("edge")=="standard" and view.model.shop.gold==0)
	view.back()
	view.start_prepared()
	view.begin(0,2)
	view.model.p = view.model.tools.site
	var offered: String = view.model.tools.offer
	view.pointer_down(2,view.hud_action_rect("loot").get_center())
	assert(offered!="" and view.model.tools.held==offered and slot.read().tool==offered)
	assert(view.at(view.ToolInk.button(view).get_center())=="tool")
	view.model.tools.held="hook"
	var tool_box: Rect2=view.ToolInk.button(view)
	assert(tool_box.get_center().x>view.control_area().get_center().x)
	for key in view.CONTROLS: assert(not tool_box.intersects(view.hud_control_rect(key)))
	assert(not tool_box.intersects(view.hud_action_rect("loot")))
	view.begin(0,123)
	view.model.p=view.model.encounter.foot
	view.model.encounter.kind=Run.Encounter.Kind.CHESTS
	view.pointer_down(3,view.hud_action_rect("loot").get_center())
	assert(view.overlay=="encounter")
	view.pointer_down(4,view.EncounterInk.choice(0,3,true).get_center())
	assert(view.overlay=="" and view.model.shop.gold==75)
	view.begin(0,123456)
	assert(view.checkpoint_ok)
	view.menu()
	view.open_overlay("heroes")
	assert(view.overlay=="resume")
	await process_frame
	view.pointer_down(1,view.NEW_RUN.get_center())
	assert(view.overlay=="heroes" and not slot.read().is_empty())
	view.back()
	view.open_overlay("heroes")
	view.pointer_down(2,view.RESUME_RUN.get_center())
	assert(view.model.state=="combat" and view.model.world.run_seed==123456)
	view.model.hp = 0
	view._physics_process(1.0/60)
	assert(view.model.state=="lost" and slot.read().is_empty())
	view.outcome.advance(.6)
	var button: Vector2 = view.outcome_button_rect(2).get_center()
	view.pointer_down(1,button)
	view.pointer_up(1,button)
	assert(view.model.state=="menu")
	DirAccess.remove_absolute(view.challenge.file)
	view.queue_free()
	await process_frame
