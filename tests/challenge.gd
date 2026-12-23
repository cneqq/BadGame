extends SceneTree
const Arena=preload("res://game/arena.tscn")
const Mode=preload("res://game/challenge.gd")
func _initialize(): call_deferred("check_modes")
func check_modes():
	var v=Arena.instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.soundscape.set_muted(true)
	v.hero_unlocks.butcher_unlocked=true
	var cfg=Mode.new()
	cfg.file="user://challenge-test-%d.cfg"%OS.get_process_id()
	v.challenge=cfg
	assert(cfg.selected==1)
	for mode in 3:
		v.menu()
		v.open_overlay("settings")
		v.pointer_down(1,v.difficulty_rect(mode).get_center())
		await process_frame
		assert(cfg.selected==mode)
		v.begin(0)
		var r=v.model
		assert(r.difficulty==mode)
		assert(r.hp==(496 if mode==2 else 620))
		assert(r.shop.gold==20)
		r.reward(100)
		assert(r.shop.gold==(95 if mode==2 else 120))
		r.shop.add_gold(500)
		var wealth:int=r.shop.gold
		for id in ["edge","boots"]: assert(r.shop.buy(id))
		assert(r.shop.buy("heart")==(mode==0))
		assert(r.shop.upgrade("edge"))
		assert(r.shop.buy("health_potion") and r.shop.net_worth()==wealth)
		assert(r.hazard_damage(250)==(100 if mode==0 else 250))
		assert(r.hide_guide({"wind":.9,"windup":1.0})==(mode!=0))
		assert(r.hide_guide({"wind":.2,"windup":1.0})==(mode==2))
		assert(is_equal_approx(r.attack_clock(1),[1.0/1.3,1.0,1.2][mode]))
		r.move(.016,1,0)
		assert(is_equal_approx(r.v.x,295*(.85 if mode==2 else 1.0)))
		r.jump()
		r.grounded=true
		r.jump()
		assert(r.grounded==(mode==2))
		r.hp=12
		r.hp=99
		r._apply_incoming(10,{"style":"test"})
		assert(r.hp==(88 if mode==2 else 89))
		r.elapsed=359+mode
		r.run_kills=5+mode
		r.state="combat"
		r.stage=3
		r.enter_stage()
		r.foes.clear()
		r.final_boss_defeated=true
		v._physics_process(.016)
		assert(r.state=="won" and cfg.get_stat("time",mode)>0)
		cfg.record(r)
		r.state="lost"
		r.hp=0
		r.elapsed=1
		cfg.record(r)
	var loaded=Mode.new()
	loaded.file=cfg.file
	loaded.load_data()
	assert(loaded.selected==2)
	for mode in 3:
		assert(int(loaded.get_stat("time",mode))==359+mode)
		assert(loaded.get_stat("kills",mode)==5+mode)
		assert(loaded.get_stat("low",mode)==12)
	DirAccess.remove_absolute(cfg.file)
	v.queue_free()
	await process_frame
	await process_frame
	print("Three modes, stats, equipment, settings, save and reload OK")
	quit()
