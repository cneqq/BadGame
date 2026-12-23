extends SceneTree
const Arena=preload("res://game/arena.tscn")
func _initialize(): call_deferred("verify")

func tap(a,box:Rect2):
	a.pointer_down(1,box.get_center())
	a.pointer_up(1,box.get_center())

func verify():
	var a=Arena.instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.layout_view(Rect2(0,0,1190,540),Rect2(0,0,1190,540))
	a.set_physics_process(false)
	var r=a.model
	for seed_id in 6:
		r.start(seed_id%3,seed_id)
		if r.world.cabin(0)<0:
			r.stage=1
			r.enter_stage()
		var origin:float=r.world.cabin(r.stage)
		var stage:int=r.stage
		r.p=Vector2(origin-261,421)
		r.grounded=true
		r.shop.add_gold(100)
		a.clear_overlay()
		r.foes.clear()
		a.cam=origin-580
		assert(r.cabin_reveal()==0)
		var button:Rect2=a.hud_action_rect("loot")
		a.pointer_down(2,a.hud_control_rect("right").get_center())
		for j in 160:
			a._physics_process(1.0/60)
			if r.p.x>=origin-45: break
		a.pointer_up(2,Vector2.ZERO)
		assert(r.world_action()=="merchant" and r.cabin_reveal()==1)
		var feet:Vector2=r.p
		a.queue_redraw()
		await process_frame
		tap(a,button)
		assert(a.overlay=="shop" and r.state=="preparing")
		a.queue_redraw()
		await process_frame
		var gold:int=r.shop.gold
		assert(r.buy("edge"))
		tap(a,a.GUIDEBACK)
		assert(r.state=="combat" and r.shop.gold==gold-35 and a.overlay=="")
		assert(r.stage==stage and r.p==feet and r.shop.item_tier("edge")==1)
		for dir:int in [1,-1]:
			for j in 320:
				r.advance(1.0/60,dir,false)
				if (r.p.x-origin)*dir>250: break
			assert((r.p.x-origin)*dir>250 and r.cabin_reveal()==0 and r.state=="combat")
	a.queue_free()
	await process_frame
	await process_frame
	print("Cabin: six visits, continuous traversal in both directions and purchases OK")
	quit()
