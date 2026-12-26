extends SceneTree

const Run = preload("res://game/run_model.gd")
const Checkpoint = preload("res://game/run_checkpoint.gd")
const Arena = preload("res://game/arena.tscn")
var slot := Checkpoint.new()

func _init() -> void:
	slot.path = "user://test-%d.checkpoint" % OS.get_process_id()
	call_deferred("test_game")

func test_game() -> void:
	for hero in 3:
		for mode in 3:
			test_route(hero,mode,54321+hero*10+mode)
	test_damage()
	test_supports()
	test_economy()
	test_tool_choice()
	test_pull()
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
		var copy = slot.restore(slot.read(),false)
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
			assert(Run.GhostTrace._valid_frames(r.ghost_trace._frames,roundi(r.elapsed*1000)))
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

func test_menu() -> void:
	var view = Arena.instantiate()
	view.checkpoint = slot
	root.add_child(view)
	view.soundscape.set_muted(true)
	view.set_physics_process(false)
	view.challenge.file = slot.path+".cfg"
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
	DirAccess.remove_absolute(view.challenge.file)
	view.queue_free()
	await process_frame
