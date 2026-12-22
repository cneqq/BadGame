extends SceneTree
const Run=preload("res://game/run_model.gd")
const Gallery=preload("res://game/motion_gallery.gd")
var errors:=0

func check(ok:bool, message:String) -> void:
	if not ok:
		push_error(message)
		errors+=1

func _initialize() -> void:
	call_deferred("exercise")

func exercise() -> void:
	for hero in 3:
		var r=Run.new()
		r.start(hero,111)
		for stage in 4:
			r.stage=stage
			r.enter_stage()
			var prev:int=r.shop.gold
			var spot:Vector2=Run.CHEST_SPOTS[stage]
			var supported:=false
			for floor_rect:Rect2 in r.scaffolds():
				if floor_rect.has_point(spot+Vector2.DOWN): supported=true
			check(supported,"missing chest support on stage "+str(stage))
			r.p=Vector2(spot.x,r.floor_y_at(spot.x))
			r.update_chest()
			check(r.shop.gold==prev and r.chest_time<0,"opened from below")
			r.p=spot
			r.grounded=false
			r.update_chest()
			check(r.shop.gold==prev,"opened in air")
			r.grounded=true
			r.advance(.016,0,false)
			r.advance(.016,0,false)
			check(r.shop.gold==prev+Run.CHEST_GOLD[stage] and r.chest_time>=0,"one reward per stage")
	var gallery=Gallery.new()
	root.add_child(gallery)
	root.add_child(AmbientProbe.new())
	for key in gallery.motion.Bounds.RECTS:
		var tex=load("res://assets/expansion/atlases/"+key+".webp")
		for region in gallery.motion.Bounds.RECTS[key]:
			check(Rect2(Vector2.ZERO,tex.get_size()).encloses(region),"atlas "+key)
	gallery.set_process(false)
	for t in [-.5,.01,.16,.35,.55,.92,1.6]:
		gallery.ages.fill(t)
		gallery.queue_redraw()
		await process_frame
	print("Expansion motion errors: ",errors)
	quit(1 if errors else 0)

class AmbientProbe extends Node2D:
	var motion=preload("res://game/expansion_motion.gd").new()
	func _draw() -> void:
		for stage in 4:
			motion.weather(self,stage,330.0,1.3)
			motion.scenery(self,stage,330.0,1.3)
		for kind in ["ram","mole"]:
			var a={"kind":kind,"age":.1,"duration":.4,"start":Vector2.ZERO,"spot":Vector2(80,40),"phase":"move" if kind=="ram" else "tell"}
			motion.cast(self,a,Vector2.ZERO,0)
