extends SceneTree
const Ambient = preload("res://game/ambient_lighting.gd")
const Run = preload("res://game/run_model.gd")

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var light=Ambient.new()
	var lamps := [{"x":210.0,"y":320.0,"radius":145.0,"color":Color("#ffe6a3")}]
	light.rebuild(0.0,lamps,1)
	var center: float = light.alpha_at(Vector2(210,320))
	var edge: float = light.alpha_at(Vector2(303,320))
	var dark: float = light.alpha_at(Vector2(485,320))
	var okay: bool = center<.08 and edge>center and edge<dark and dark>.6 and Ambient.darkness(0)<.1
	light.rebuild(100.0,lamps,2)
	okay = okay and light.alpha_at(Vector2(110,320))<.08 and light.alpha_at(Vector2(550,320))>.49
	var view = load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.set_physics_process(false)
	var r = view.model
	r.start(0,27)
	for stage in range(3):
		r.stage=stage
		r.enter_stage()
		view.cam = 0.0
		var placed: Array = r.world.lights(stage)
		okay = okay and placed.size()>0
		for lamp in placed:
			okay = okay and lamp.radius>30.0 and lamp.x>=0.0 and lamp.x<=r.width()
		view.queue_redraw()
		await process_frame
	print("BADGAME v6 lighting: torch center %.3f, edge %.3f, dark %.3f; %s" % [center,edge,dark,okay])
	quit(0 if okay else 1)
