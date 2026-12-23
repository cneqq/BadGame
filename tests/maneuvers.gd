extends SceneTree
const Arena=preload("res://game/arena.tscn")
const Run=preload("res://game/run_model.gd")
const DT:=1.0/60
func _initialize(): call_deferred("go")
func go():
	var v=Arena.instantiate()
	root.add_child(v)
	v.set_physics_process(false)
	v.soundscape.set_muted(true)
	v.begin(0)
	var r=v.model
	for inset in [0,36]:
		v.layout_view(Rect2(0,0,1190,540),Rect2(inset,0,1190-inset,540))
		for profile in ["classic","normal"]:
			v.layout.switch_to(profile)
			assert(v.hud_control_rect("left").position.x<inset-75)
			assert(v.hud_control_rect("attack").end.x>1040)
			for key in ["left","right","fury","mark","jump","attack"]:
				var rect:Rect2=v.hud_control_rect(key)
				assert(v.at(rect.get_center())==key)
			assert(v.at(v.hud_action_rect("pause").get_center())=="pause")
	for hero in 3:
		r.start(hero,10)
		assert(not r.shop.buy("boots") and r.shop.stock("passive").size()==3)
		var mob:Dictionary=r.foes[0]
		r.foes.clear()
		for tap in 2:
			var p:Vector2=v.hud_control_rect("right").get_center()
			v.pointer_down(tap,p)
			v.pointer_up(tap,p)
		assert(r.gear_dash.active())
		var x:float=r.p.x
		for i in 12: r.advance(DT,0,false)
		assert(absf(r.p.x-x-104)<.05)
		assert(not r.press_gear_dash(-1) and not r.press_gear_dash(-1))
		r.p=Vector2(130,421)
		r.jump()
		for i in 15: r.advance(DT,0,false)
		for key in ["drop","attack"]:
			var pos:Vector2=v.hud_control_rect(key).get_center()
			v.pointer_down(1,pos)
			v.pointer_up(1,pos)
		assert(r.diving and r.v.y>=840)
		mob.x=194.0
		mob.y=421.0
		mob.hover=0
		mob.peaceful=true
		mob.erase("elite")
		mob.home=194
		var hp:float=mob.hp
		r.foes.append(mob)
		var damage:float=r.dive_damage()
		await process_frame
		for i in 12:
			r.advance(DT,0,false)
			if r.grounded: break
		assert(r.grounded and r.dive_stun>.299 and absf(hp-mob.hp-damage)<.01)
		r.jump()
		assert(r.grounded)
		await process_frame
		for i in 18: r.advance(DT,1,false)
		assert(not r.night_controls_locked())
		r.foes.clear()
		r.rocks().append(Rect2(300,360,68,61))
		mob.x=290
		mob.y=421
		r.foe_slide(mob,85,DT)
		assert(mob.x<=290)
		r.difficulty=2
		r.v.x=200
		assert(r.aimed_point(Vector2(400,370),390).x>r.p.x)
		assert(not r.hide_guide({"wind":.9,"windup":1.0}))
	print("Wide screens, dash, dive, recovery, rocks, hard aim OK")
	v.queue_free()
	await process_frame
	quit()
