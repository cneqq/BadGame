extends SceneTree
const Motion=preload("res://game/actor_motion.gd")
func _initialize():
	call_deferred("probe")
func probe():
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	var errors:Array=[]
	for name in ["ladder_top","ladder_middle","ladder_bottom","ladder_single"]:
		var art:Texture2D=a.tex.get(name)
		if art==null or art.get_size()!=Vector2(32,48):
			errors.append(name)
	for name in Motion.ENEMY_SPRITES:
		var k:String=name+"_motion"
		var art:Texture2D=a.tex.get(k)
		if art==null or art.get_size()!=Vector2(1152,396) or not art.resource_path.ends_with("/creep_motion/%s.png" % k):
			errors.append(k)
	a.queue_free()
	await process_frame
	print("v10 asset routes: four ladder tiles and five active atlases. Errors: ",errors)
	quit(0 if errors.is_empty() else 1)
