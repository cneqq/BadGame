extends SceneTree
# Original input physics at 60Hz, plain ground, no shop modifiers or enemies.
const Run = preload("res://game/run_model.gd")

func _initialize() -> void:
	var spans := PackedFloat32Array()
	var speeds := PackedFloat32Array()
	var ok := true
	for hero in [0,1]:
		var r = Run.new()
		r.start(hero,27)
		var prev_x: float = r.p.x
		r.move(1.0/60,1.0,0.0)
		speeds.append((r.p.x-prev_x)*60.0)
		r.jump()
		var height: float = r.p.y
		var grounded := false
		for i in range(90):
			r.move(1.0/60,0.0,0.0)
			height = minf(height,r.p.y)
			if r.grounded:
				grounded = true
				break
		spans.append(Run.FLOOR-height)
		ok = ok and grounded and Run.FLOOR-height>=80 and Run.FLOOR-height<=85
	ok = ok and is_equal_approx(speeds[0],260) and is_equal_approx(speeds[1],228)
	print("v5 mobility: measured baseline speeds ",speeds," / jump heights ",spans)
	quit(0 if ok else 1)
