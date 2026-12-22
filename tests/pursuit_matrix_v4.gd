extends SceneTree
# Generated-cave matrix; a single damage event starts pursuit, movement is actual 60 Hz simulation.
const R=preload("res://game/run_model.gd")

func _initialize():
	var bad: Array = []
	var checks := 0
	var hits := 0
	var tries: Array[int] = [27,64,42,19,4,36,77,264,111,203,202,209]
	for s in tries:
		var setup = R.new()
		setup.start(1,s)
		setup.stage=1
		setup.enter_stage()
		for i in range(setup.foes.size()):
			if setup.foes[i].y>=R.FLOOR-1.0: continue
			var r=R.new()
			r.start(1,s)
			r.stage=1
			r.enter_stage()
			var e: Dictionary=r.foes[i]
			r.foes.assign([e])
			var x: float = e.x+54
			for rock in r.rocks():
				if x > rock.position.x-20 and x < rock.end.x+20: x=rock.end.x+23
			r.p=Vector2(x,R.FLOOR)
			r.harm(e,1)
			checks += 1
			var count:=0
			for n in range(780):
				r.advance(1.0/60,0.0,false)
				count = n
				if r.hp < r.max_hp and e.y>=R.FLOOR-0.1: break
			if r.hp<r.max_hp and e.y>=R.FLOOR-0.1:
				hits += 1
			else:
				bad.append([s,i,e.y,e.home_y,e.x,e.home,r.p,e.alert,e.aggro_time,count])
	print("Procedural cave pursuit: ",hits," / ",checks," hits after full descent")
	print("Stalls: ",bad)
	quit(0 if bad.is_empty() else 1)
