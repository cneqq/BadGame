extends SceneTree
const Run=preload("res://game/run_model.gd")
const Arena=preload("res://game/arena.tscn")
const Prefs=preload("res://game/ui_prefs.gd")
const DT=1.0/60
func _initialize(): call_deferred("go")
func go():
	var v=Arena.instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.soundscape.set_muted(true)
	var r=v.model
	for hero in 3:
		r.start(hero,55)
		var mob:Dictionary=r.foes[0]
		r.foes.assign([mob])
		r.p=Vector2(130,Run.FLOOR)
		mob.x=205.0
		mob.y=Run.FLOOR
		mob.hover=0
		mob.home=mob.x
		mob.hp=10000
		mob.alert=true
		mob.aggro_time=8
		mob.facing=-1
		mob.speed=0
		mob.cooldown=2
		mob.peaceful=false
		mob.erase("elite")
		r.press_gear_dash(1)
		assert(r.press_gear_dash(1))
		for k in 6: r.advance(DT,1,false)
		r.press_gear_dash(-1)
		for k in 10: r.advance(DT,0,false)
		assert(r.face==-1 and absf(r.p.x-286)<.1 and mob.turn_lock>0)
		var before:float=mob.hp
		r.harm(mob,100,true,"attack",Vector2.LEFT)
		assert(absf(before-mob.hp-130)<.1)
		before=mob.hp
		r.harm(mob,100,true,"attack",Vector2.RIGHT)
		assert(absf(before-mob.hp-100)<.1)
		r.p=Vector2(170,Run.FLOOR)
		r.finish_dive()
		assert(absf(mob.stun-.5)<.001 and absf(r.dive_stun-.3)<.001)
		# Direct chest drop stays on the floor when packed, then is picked
		# up for free when an inventory slot becomes available.
		r.foes.clear()
		r.reset_dive()
		r.loot.objects.assign([{"kind":"chest","foot":r.p,"gold":1,"id":0,"state":"ready","tier":0,"motion_at":-1.0,"potion":"health_potion"}])
		assert(r.loot.open_nearby(r))
		assert(r.loot.objects[0].potion_ready)
		r.loot.tick(r,DT)
		assert(not r.loot.objects[0].potion_ready and r.shop.consumables.has("health_potion"))
		r.stage=2
		r.enter_stage()
		var path=r.world.crossing(2)
		var boss:Dictionary=r.foes[-1]
		r.foes.assign([boss])
		r.p=Vector2(path.left-32,Run.FLOOR)
		r.grounded=true
		for k in range(90): r.advance(DT,1,false)
		assert(path.pit() and r.grounded and absf(r.p.y-821)<.1)
		assert(boss.home_y==821 and not r.gate_open())
		assert(path.escape_steps().is_empty())
		for direction in [-1,1]:
			for k in 180:
				if k%55==0: r.jump()
				r.advance(DT,direction,false)
			assert(path.inside(r.p.x) and r.p.y>Run.FLOOR+100)
		r.harm(boss,100000)
		r.advance(DT,0,false)
		assert(r.boss_defeated and r.gate_open())
		r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
		r.grounded=true
		assert(r.enter_gate())
	# Both starting hinge choices and the two real melee attacks exist.
	var modes:={}
	for seed_id in 40:
		r.start(0,seed_id)
		modes[r.world.crossing(1).hinge_near]=true
	assert(modes.size()==2)
	for count in [0,1]:
		r.start(0,12)
		r.stage=3
		r.enter_stage()
		var boss:Dictionary=r.foes[-1]
		r.foes.assign([boss])
		r.p=Vector2(boss.x-80,boss.y)
		r.grounded=true
		boss.boss_cast_count=count
		boss.cooldown=0
		var hp:float=r.hp
		r.advance(DT,0,false)
		assert(boss.boss_mode==("knife" if count==0 else "hook_swing"))
		for k in 35: r.advance(DT,0,false)
		assert(r.hp<hp)
	var prefs=Prefs.new()
	prefs.save_path="user://badgame_44_test.cfg"
	prefs.debug_hitboxes=true
	assert(prefs.save())
	prefs.debug_hitboxes=false
	prefs.load_saved()
	assert(prefs.debug_hitboxes)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs.save_path))
	v.layout_view(Rect2(0,0,1190,540),Rect2(36,0,1154,540))
	for layout in ["classic","normal"]:
		v.layout.switch_to(layout)
		assert(v.slot_rect(0).size.x>50)
		assert(v.hud_action_rect("loot").get_center().x>800)
		for key in v.CONTROLS:
			assert(not v.hud_action_rect("loot").intersects(v.hud_control_rect(key)))
	# Draw all four materials in live views, including pit and alternate hinge.
	for stage in 4:
		r.start(0,24)
		r.stage=stage
		r.enter_stage()
		var path=r.world.crossing(stage)
		if stage==2: path.broken=1
		if stage!=0 and stage!=2: path.opened=.5
		r.p=Vector2(path.left+170,path.height(path.left+170))
		v.cam=path.left-250
		v.camera_lift=-.92*(r.p.y-Run.FLOOR) if stage==0 or stage==2 else 0
		v.queue_redraw()
		await process_frame
	print("0.4.4: backstab/dash turn, stuns, potion pickup, both hinges, deep court, melee attacks, preference and widescreen controls OK")
	v.queue_free()
	await process_frame
	quit()
