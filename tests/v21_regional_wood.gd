extends SceneTree
# PNGs, region selection and the production scene's draw path. Hitboxes are
# still entirely supplied by World; imported assets contain no collision data.
const Wood := preload("res://game/regional_wood.gd")
const World := preload("res://game/world.gd")
var failures := PackedStringArray()
var draws := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		push_error(msg)

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var world := World.new()
	world.generate(114)
	for stage in range(4):
		var wood := Wood.for_stage(stage)
		if stage == 2:
			check(wood.is_empty(),"Ice structures must remain native")
			continue
		var folder := "cave" if stage == 1 else "forest"
		check(wood.size()==6,"Only required art should be loaded")
		for tile in wood:
			var tex: Texture2D = wood[tile]
			check(tex.resource_path == "res://assets/wood/%s/%s.png" % [folder,tile],"Wrong region/art: "+str(tile))
			check(tex.get_width()>=96 and tex.get_height()>=48,"Imported wood too small")
		for ladder in world.ladders(stage):
			var r: Rect2=ladder
			var n:=maxi(1,roundi(r.size.y/46.0))
			var prev:=r.position.y
			for i in range(n):
				var piece:=Wood.ladder_rect(r,i,n)
				check(is_equal_approx(piece.position.y,prev) and piece.size.y>0.0,"Ladder gap")
				check(piece.position.x==r.position.x and piece.size.x==r.size.x,"Ladder left the gameplay footprint")
				check(wood.has(Wood.ladder_piece(i,n)),"Unpainted ladder segment")
				prev=piece.end.y
			check(is_equal_approx(prev,r.end.y),"Ladder foot no longer reaches its anchor")

	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_physics_process(false)
	view.soundscape.set_muted(true)
	view.draw.connect(func(): draws+=1)
	view.model.start(0,114)
	for stage in range(4):
		view.model.stage=stage
		view.model.enter_stage()
		var decks: Array=view.model.scaffolds()
		check(not decks.is_empty(),"Stage lacks real structure")
		if decks.is_empty(): continue
		var r:Rect2=decks[0]
		view.cam=maxf(0.0,r.position.x-250.0)
		var prev:=draws
		view.queue_redraw()
		await process_frame
		await process_frame
		check(draws>prev,"Production scene did not paint stage "+str(stage))
	view.queue_free()
	await process_frame
	if not failures.is_empty():
		quit(1)
		return
	print("Regional wood: 12 PNGs; 4 production scene stage draws, walkable footprint and seamless ladder checks passed.")
	quit(0)
