extends SceneTree
const Run=preload("res://game/run_model.gd")
func _initialize():
	for hero in 3:
		var r=Run.new(true)
		r.start(hero,12)
		r.stage=1
		r.enter_stage()
		var path=r.world.crossing(1)
		for y in [421,290,185]:
			for dt in [1.0/60,.13,.5]:
				for dx in [0,48]:
					r.p=Vector2(374+dx,y)
					r.immunity=0
					r.hp=r.max_hp
					var hp:float=r.hp
					path.target=Vector2(374,421)
					path.rock_at=0
					path.step(r,.72)
					assert(r.hp==hp)
					for tick in 60:
						path.step(r,dt)
						if path.rock_at<0: break
					assert(path.rock_at<0 and hp-r.hp==(80 if dx==0 else 0))
		r.foes.clear()
		r.p=Vector2(180,421)
		r.immunity=0
		r.hp=r.max_hp
		r.loot._detonate(r,{"foot":r.p,"kind":"barrel"})
		assert(r.hp==r.max_hp-250)
		r.stage=2
		r.enter_stage()
		r.foes.clear()
		print("Hero ",hero," HP ",r.max_hp)
		for immune in [true,false]:
			r.hp=r.max_hp
			r.immunity=1 if immune else 0
			r.p=Vector2(180,421)
			r.grounded=true
			var ice=Run.IceIcicle.new()
			ice._layout={"x":180.0,"anchor_y":100.0,"impact_y":421.0}
			ice.step(r,r.p,.016)
			ice.step(r,r.p,1.4)
			assert(r.max_hp-r.hp==(0 if immune else 75))
			assert(r.chill_left==(0 if immune else 2))
		assert(r.basic_attack_rate()==.75)
		r.move(.016,1,0)
		assert(absf(r.v.x-Run.PLAYER_SPEEDS[hero]*.65)<.01)
		for i in 121: r.advance(1.0/60,0,false)
		assert(r.chill_left==0 and r.basic_attack_rate()==1.0)
	print("Rock and barrel damage OK")
	quit()
