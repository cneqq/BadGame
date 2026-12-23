extends SceneTree
const Run=preload("res://game/run_model.gd")
const Walker=preload("res://game/butcher_player_ink.gd")
const Painter=preload("res://game/night_painter.gd")
const WorldInk=preload("res://game/world_ink.gd")
class Probe extends Node2D:
	var model=Run.new(true)
	var tex:={}
	var poses:=[]
	var facing:=0
	func actor_transform(_pos,angle=0,scale_xy=Vector2.ONE):
		facing=int(scale_xy.x)
		if _pos!=Vector2.ZERO: poses.append(facing)
	func _draw():
		var boss=model.foes.back()
		for direction in [-1,1]:
			boss.motion_vx=direction*80.0
			for i in 16:
				boss.walk_distance=Walker.stride_length(WorldInk.height(boss.h))*(i+.1)/16.0
				Painter.actor(self,boss,Vector2(200,300),Color.WHITE)
				assert(poses.size()>0 and poses.back()==direction)
func _initialize(): call_deferred("check")
func check():
	var p:=Probe.new()
	root.add_child(p)
	p.model.start(2,19)
	for direction in [-1,1]:
		p.model.face=direction
		p.model.v.x=direction*205
		for i in 32:
			var pose:=Walker.player_pose(p.model,i/16.0,0)
			assert(pose==Vector2i(Walker.RUN,15-i%16))
			assert(Walker.facing_for(p.model,pose)==direction)
	p.model.stage=3
	p.model.enter_stage()
	var e=p.model.foes.back()
	assert(e.style=="night_butcher")
	p.model.foe_slide(e,2,.016)
	p.model.foe_slide(e,-2,.016)
	assert(is_equal_approx(e.walk_distance,4))
	var image=Image.create(1696,1536,false,Image.FORMAT_RGBA8)
	p.tex[Walker.KEY]=ImageTexture.create_from_image(image)
	await process_frame
	await process_frame
	assert(p.poses.size()>=32)
	p.queue_free()
	print("Hero and night boss walking in both directions OK")
	quit()
