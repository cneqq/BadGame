extends SceneTree
const Run=preload("res://game/run_model.gd")
const DT:=1.0/60.0
func _initialize():
	for level in [1,2]:
		for evade in [false,true]:
			var r=Run.new(true)
			r.start(0,456)
			r.stage=level
			r.enter_stage()
			if level==2:
				r.world.crossing(2).broken=0
				r._refresh_combat_geometry()
			var boss:Dictionary=r.foes.filter(func(e): return e.is_boss and not e.mini_boss)[0]
			r.foes.assign([boss])
			r.p=Vector2(boss.x-(80 if level==1 else 185),boss.y)
			r.grounded=true
			r.immunity=0
			boss.cooldown=0
			boss.boss_cast_count=1
			r.advance(DT,0,false)
			assert(boss.boss_mode==("rupture" if level==1 else "gust"))
			if evade and level==1: r.p.x-=120
			for i in 82:
				if evade and i==47 and level==2: r.jump()
				r.advance(DT,0,false)
			if level==1:
				assert((r.rupture_left>0)==(not evade))
				if not evade:
					var hp:float=r.hp
					r.advance(DT,0,false)
					assert(r.hp>=hp)
					r.advance(DT,-1,false)
					assert(r.hp<hp)
					hp=r.hp
					r.tick_rupture(DT,r.p+Vector2(7,0),false,false)
					assert(r.hp==hp)
			else:
				assert(r.night_controls_locked()==(not evade))
				if not evade: assert(r.p.x<boss.x-198)
			r.enter_stage()
			assert(r.rupture_left==0 and r.gust_push==0 and not r.night_controls_locked())
	print("Guardian skills OK")
	quit()
