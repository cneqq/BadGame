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
					assert(path.rock_at<0 and hp-r.hp==(120 if dx==0 else 0))
		r.foes.clear()
		r.p=Vector2(180,421)
		r.immunity=0
		r.hp=r.max_hp
		r.loot._detonate(r,{"foot":r.p,"kind":"barrel"})
		assert(r.hp==r.max_hp-100)
	print("Rock and barrel damage OK")
	quit()
