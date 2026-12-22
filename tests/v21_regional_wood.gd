extends SceneTree
# PNGs, region selection and the production scene's draw path. Hitboxes are
# still entirely supplied by World; imported assets contain no collision data.
const Wood := preload("res://game/regional_wood.gd")
const World := preload("res://game/world.gd")
const SIZES := {"scaffold_deck":Vector2i(384,48),"prop_timber_support":Vector2i(96,256),
	"ladder_single":Vector2i(96,144),"ladder_top":Vector2i(96,144),"ladder_middle":Vector2i(96,144),"ladder_bottom":Vector2i(96,144)}
const REGION := ["forest","cave","ice","forest"]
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
	for stage in range(REGION.size()):
		var wood := Wood.for_stage(stage)
		var folder: String=REGION[stage]
		check(wood.size()==SIZES.size(),"Only required art should be loaded")
		for tile in SIZES:
			var tex: Texture2D = wood[tile]
			check(tex.resource_path == "res://assets/wood/%s/%s.png" % [folder,tile],"Wrong region/art: "+str(tile))
			check(Vector2i(tex.get_size())==SIZES[tile],"Wrong native texture size for %s / %s" % [folder,tile])
		check(Wood.deck_height(stage)==(24.0 if stage==2 else 18.0),"Deck render height changed")
		check(Wood.prop_key(stage,"prop_ice_support")==("prop_timber_support" if stage==2 else "prop_ice_support"),"Ice support replacement leaked to another stage")
		for key in ["prop_campfire","prop_ice_formation","prop_lantern","prop_ruin","prop_crates"]:
			check(Wood.prop_key(stage,key)==key and not wood.has(key),"Unrelated prop override")
		check_atlas_seams(wood,folder)
		check(Wood.ladder_piece(0,1)=="ladder_single","Single section must use standalone art")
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
		if stage==2: check_ice_traversal(view)
	view.queue_free()
	await process_frame
	if not failures.is_empty():
		quit(1)
		return
	print("Regional wood: 18 PNGs; all 4 stage draws, both rails at each regional section join, and live ice ladder traversal passed.")
	quit(0)


func check_atlas_seams(wood: Dictionary, region: String) -> void:
	for pair in [["ladder_top","ladder_bottom"],["ladder_top","ladder_middle"],["ladder_middle","ladder_middle"],["ladder_middle","ladder_bottom"]]:
		var upper: Image=wood[pair[0]].get_image()
		var lower: Image=wood[pair[1]].get_image()
		for interval in [Vector2i(0,48),Vector2i(48,96)]:
			var joint := 0
			for x in range(interval.x,interval.y):
				if upper.get_pixel(x,143).a > .40 and lower.get_pixel(x,0).a > .40:
					joint+=1
			check(joint>=10,"%s %s rail has no usable end-to-end overlap" % [region,pair])

func press(view, key: Key) -> void:
	var event:= InputEventKey.new()
	event.keycode=key
	event.pressed=true
	view._input(event)

func check_ice_traversal(view) -> void:
	var run=view.model
	run.foes.clear()
	view.set_process(false)
	var contacts:=0
	var reports:=0
	for ladder in run.ladders():
		var rail:Rect2=ladder
		run.p=Vector2(rail.get_center().x,rail.end.y)
		run.v=Vector2.ZERO
		run.grounded=true
		run.climbing=false
		run.ascent_rail=Rect2()
		run.dropping_through=false
		press(view,KEY_SPACE)
		for i in range(90): view._physics_process(1.0/60)
		check(run.grounded and not run.climbing and is_equal_approx(run.p.y,rail.position.y),"Ice ladder must reach its exact deck")
		var at_drop:Vector2=view.layout.rect_for("drop").get_center()
		check(view.at(at_drop)=="drop","Contextual drop button must open on the ice deck")
		press(view,KEY_S)
		view._physics_process(1.0/60)
		check(run.dropping_through and not run.climbing and run.v.y>0.0,"Ice deck drop must begin")
		for i in range(105): view._physics_process(1.0/60)
		check(run.p.y > rail.position.y and run.grounded and not run.dropping_through,"Ice drop must finish safely")
		contacts+=1
		if run.p.y<World.FLOOR: reports+=1
	check(contacts>=3 and reports>=1,"Ice traversal fixture needs both ground and tier-to-tier cases")
