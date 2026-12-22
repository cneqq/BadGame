extends SceneTree
# Guard the deliberate difference between the three section silhouettes and
# the invariants shared by all of them: walkable ramps, flat entry/room join.
const World = preload("res://game/world.gd")
var failures := PackedStringArray()

func ck(ok: bool, what: String) -> void:
	if not ok: failures.append(what)

func _initialize() -> void:
	var w := World.new()
	for stage in range(World.NAMES.size()):
		var low := INF
		var high := -INF
		var intermediate_cave := 0
		var previous := w.floor_y_at(stage,130.0)
		var maximum_step := 0.0
		for i in range(131,1161):
			var y := w.floor_y_at(stage,float(i))
			low = minf(low,y)
			high = maxf(high,y)
			maximum_step = maxf(maximum_step,absf(y-previous))
			if stage==1 and y>=World.FLOOR+13.0 and y<=World.FLOOR+46.0 and absf(y-previous)<=.01:
				intermediate_cave += 1
			previous=y
		ck(maximum_step<=.61,"stage %d has a discontinuity or an unwalkably sharp ramp" % stage)
		ck(is_equal_approx(w.floor_y_at(stage,130.0),World.FLOOR),"stage %d shifted first spawn" % stage)
		ck(is_equal_approx(w.floor_y_at(stage,w.gate_x(stage)),World.FLOOR),"stage %d shifted portal/final floor" % stage)
		match stage:
			0:
				ck(high>=World.FLOOR+40.0 and is_equal_approx(low,World.FLOOR),"Plains should have a single broad ravine")
			1:
				ck(high>=World.FLOOR+45.0 and intermediate_cave>=28,"mine should have a genuine intermediate terrace, not the same ravine")
			2:
				ck(low<=World.FLOOR-38.0 and high<=World.FLOOR+.01,"ice should rise over a crest rather than dip into another ravine")
			3:
				ck(is_equal_approx(low,World.FLOOR) and is_equal_approx(high,World.NightRoute.RAVINE),"night aqueduct has a traversable lower route")
				for x in range(int(w.enemies(3).back()[1])-470,int(w.width(3)),8):
					ck(is_equal_approx(w.floor_y_at(3,x),World.FLOOR),"night boss yard remains flat")
	for failure in failures: push_error(failure)
	print("Plains ravine, mine terraces, icy crest, night aqueduct and flat boss yard: %d failures." % failures.size())
	quit(0 if failures.is_empty() else 1)
