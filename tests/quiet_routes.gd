extends SceneTree
const Run=preload("res://game/run_model.gd")
func _initialize():
	var combos:={ }
	for number in 128:
		var r=Run.new(true)
		r.start(number%3,number)
		var houses:=0
		var gaps:=0
		var pair:=Vector2i(-1,-1)
		for stage in 4:
			r.stage=stage
			r.enter_stage()
			var calm:=0
			for e in r.foes:
				if not e.get("peaceful",false): continue
				calm+=1
				assert(not e.is_boss and not e.has("elite"))
				r.p=Vector2(e.x-32,e.y)
				r.update_foe(e,.1)
				assert(not e.alert and e.wind==0)
				r.harm(e,1)
				assert(e.alert and not e.peaceful)
			assert(calm>0)
			var path=r.world.crossing(stage)
			if path.bridge():
				r.p=Vector2(path.left+10,530)
				var hp:float=r.hp
				path.constrain(r,r.p.x)
				assert(r.hp<hp and r.p.x<path.left and path.return_fx>0)
				path.opened=.5
				path.constrain(r,path.left-1)
				assert(path.height(path.left+5)>800)
				path.step(r,.6)
				assert(path.height(path.left+5)==421)
			if stage>=2: continue
			var x:float=r.world.cabin(stage)
			if x>0:
				houses+=1
				pair.x=stage
				assert(r.loot.objects.filter(func(o): return o.kind=="crate" and absf(o.foot.x-x)<150).size()==3)
			var gap=r.world.short_gap(stage)
			if gap:
				gaps+=1
				pair.y=stage
				if x>0: assert(absf(x-(gap.left+214))>650)
				assert(r.loot.objects.any(func(o): return o.kind=="chest" and absf(o.foot.x-gap.left-266)<1))
				r.foes.clear()
				for ledge:Rect2 in gap.escape_steps():
					r.p=Vector2(gap.left+.1,ledge.position.y)
					r.v=Vector2.ZERO
					r.grounded=true
					for tick in 12: r.move(1.0/60,-1,0)
					assert(r.grounded and r.p.y==ledge.position.y and r.p.x>=gap.left+39.9)
				r.p=Vector2(gap.left-50,421)
				r.v=Vector2.ZERO
				r.grounded=true
				for frame in 420:
					r.advance(1.0/60,1,false)
					if r.p.x>gap.left+450: break
				assert(r.p.x>gap.left+450 and r.p.y<430)
		assert(houses==1 and gaps==1)
		combos[pair]=combos.get(pair,0)+1
	print(combos)
	assert(combos.size()==4)
	print("128 seeds: quiet rooms, retaliation, basin escape and bridge timings OK")
	quit()
