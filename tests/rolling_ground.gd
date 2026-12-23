extends SceneTree
const Run=preload("res://game/run_model.gd")
func _initialize():
	var count:=0
	for number in 16:
		var r=Run.new(true)
		r.start(number%3,number)
		for stage in 4:
			r.stage=stage
			r.enter_stage()
			r.foes.clear()
			var low:=421.0
			var high:=421.0
			for s in r.world.rolling(stage).sections:
				for x in range(int(s.start)-8,int(s.finish)+9,4):
					var y:float=r.floor_y_at(x)
					low=maxf(low,y)
					high=minf(high,y)
					assert(absf(y-r.floor_y_at(x-1))<.71)
					if x>=s.start and x<=s.finish:
						assert(absf(r.world.terrain_segment_limit(stage,Vector2(x,y-40),Vector2(x,y+40))-.5)<.001)
				for dir in [-1,1]:
					r.p=Vector2(s.start-16 if dir==1 else s.finish+16,421)
					r.v=Vector2.ZERO
					r.grounded=true
					var end:float=s.finish+16 if dir==1 else s.start-16
					for frame in 300:
						r.move(1.0/60,dir,0)
						assert(r.grounded and absf(r.p.y-r.floor_y_at(r.p.x))<.01)
						if (r.p.x-end)*dir>=0: break
					assert((r.p.x-end)*dir>=0)
					count+=1
			assert(low>438 and high<404)
	print("OK traversals ",count)
	quit()
