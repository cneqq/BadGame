extends SceneTree
# Raster evidence + actual Arena draw, not only a formula with made-up sprites.
const Run=preload("res://game/run_model.gd")
const CreepInk=preload("res://game/creep_ink.gd")
const WorldInk=preload("res://game/world_ink.gd")
const DT:=1.0/60.0

class RenderProbe extends "res://game/arena.gd":
	var creatures:Array[Dictionary]=[]
	var shadows:Array[Dictionary]=[]
	var bars:Array[Dictionary]=[]
	func creep_picture(feet:Vector2,facing:int,atlas:Texture2D,dest:Rect2,src:Rect2,tint:Color)->void:
		creatures.append({"feet":feet,"facing":facing,"atlas":atlas,"dest":dest,"src":src})
		super(feet,facing,atlas,dest,src,tint)
	func actor_shadow(point:Vector2,width:float,opacity:float)->void:
		shadows.append({"point":point,"opacity":opacity})
		super(point,width,opacity)
	func strip(r:Rect2,n:float,total:float,c:Color)->void:
		bars.append({"r":r,"hp":n,"max":total})
		super(r,n,total,c)

var checks:=0
var failures:=0
func ck(valid:bool,what:String)->void:
	checks+=1
	if not valid:
		failures+=1
		if failures<=9: push_error(what)

func _initialize()->void: call_deferred("exercise")

func paint(arena:RenderProbe)->void:
	arena.creatures.clear()
	arena.shadows.clear()
	arena.bars.clear()
	arena.queue_redraw()
	await process_frame
	await process_frame

func raster_extent(im:Image,src:Rect2i)->Vector2:
	var high:=src.size.y
	var low:=0
	for y in src.size.y:
		var count:=0
		for x in src.size.x:
			if im.get_pixel(src.position.x+x,src.position.y+y).a>=.38: count+=1
		if count>=3:
			high=mini(high,y)
			low=y+1
	return Vector2(high,low)

func check_art(arena:RenderProbe)->void:
	for id in CreepInk.PAINTED:
		for atlas:Texture2D in [arena.tex[id+"_motion"],load("res://assets/"+id+"_motion.svg"),arena.tex[id]]:
			var im:=atlas.get_image()
			var count:=1 if im.get_width()==64 else 24
			for i in count:
				var xy:=Vector2i(i%8,i/8)
				var src:=Rect2i(xy*Vector2i(144,132),Vector2i(144,132)) if count>1 else Rect2i(Vector2i.ZERO,im.get_size())
				var ext:=raster_extent(im,src)
				var h:=WorldInk.height(90.)
				var dest:=CreepInk.atlas_rect(id,h,xy,atlas,true) if count>1 else CreepInk.static_rect(id,h)
				var foot:=dest.position.y+dest.size.y*ext.y/src.size.y
				var head:=dest.position.y+dest.size.y*ext.x/src.size.y
				var bar:=CreepInk.bar_offset(id,h,atlas if count>1 else null)
				ck(is_equal_approx(foot,CreepInk.EDGE_OVERLAP),"Real sole contacts floor for "+id+" "+str(i)+" "+atlas.resource_path)
				ck(-bar+7.0<head,"Stable HP strip clears tallest silhouette")
				ck(is_equal_approx(dest.size.x,h*1.5 if count>1 else h),"Visual body scale is not changed")

func isolate(arena:RenderProbe,stage:int,ground:bool)->Dictionary:
	arena.model.start(0,811+stage)
	arena.model.stage=stage
	arena.model.enter_stage()
	for e in arena.model.foes:
		if CreepInk.ground(e)==ground:
			arena.model.foes.assign([e])
			e.x=490.
			e.y=Run.FLOOR
			e.motion_vx=0.
			e.wind=0.
			e.cooldown=0.
			e.charge_timer=0.
			e.hp=341.75
			e.max_hp=993.25
			arena.cam=106.
			arena.camera_lift=10.
			return e
	return {}

func exercise()->void:
	var arena:=RenderProbe.new()
	root.add_child(arena)
	arena.set_process(false)
	arena.set_physics_process(false)
	arena.soundscape.set_muted(true)
	check_art(arena)
	var m=arena.model
	for stage in 4:
		var e:=isolate(arena,stage,true)
		if e.is_empty():
			ck(false,"Each campaign stage has grounded creep art")
			continue
		var shadow_floor:=Run.FLOOR
		await paint(arena)
		ck(arena.creatures.size()==1,"Actual Arena drew campaign creature for "+str(stage))
		var picture:Dictionary=arena.creatures.front()
		var source:Rect2i=Rect2i(picture.src)
		var art:Image=picture.atlas.get_image()
		var sole:=raster_extent(art,source).y
		var actual_y:float=picture.feet.y+picture.dest.position.y+sole*picture.dest.size.y/source.size.y
		ck(is_equal_approx(actual_y,shadow_floor+CreepInk.EDGE_OVERLAP),"Grounded alpha footprint reaches stage floor")
		var hp:Dictionary={}
		for strip_info:Dictionary in arena.bars:
			if strip_info.max==e.max_hp: hp=strip_info
		ck(not hp.is_empty() and float(hp.r.position.y)<shadow_floor-25.0,"Enemy bar still displayed above the head")
		ck(arena.shadows.any(func(s):return absf(s.point.x-picture.feet.x)<.1 and s.point.y>shadow_floor-.6),"Direct contact shadow at the surface")
		var supports:Array=arena.model.scaffolds()
		if supports.is_empty(): supports=arena.model.rocks()
		if not supports.is_empty():
			var r:Rect2=supports[0]
			e.x=r.get_center().x
			e.y=r.position.y
			e.facing=-1
			arena.cam=e.x-420.0
			await paint(arena)
			picture=arena.creatures.front()
			ck(picture.facing==-1 and is_equal_approx(picture.feet.y,r.position.y),"Mirrored sprite draws exactly at elevated support")
		e.falling=true
		e.motion_vy=-120.
		m.foe_air(e,e.x,DT,false)
		var air:float=e.y
		await paint(arena)
		picture=arena.creatures.front()
		ck(air<shadow_floor and absf(picture.feet.y-air)<.001,"In a real airborne movement tick the painter only tracks physics")
		ck(not arena.shadows.any(func(s):return absf(s.point.x-picture.feet.x)<.1),"No floating contact shadow during a jump")
		ck(e.hp==341.75 and e.falling,"Drawing doesn't mutate combat or movement")
		e=isolate(arena,stage,false)
		if e.is_empty(): continue
		var h:=WorldInk.height(e.h)
		e.x=110.0 # Starting ground, before the first overhead path.
		var true_lift:float=m.foe_hover(e)
		arena.clock=1.25
		await paint(arena)
		picture=arena.creatures.front()
		ck(true_lift>0.0 and picture.feet.y<Run.FLOOR-10.0,"Flying creep keeps natural hover")
		ck(is_equal_approx(picture.dest.position.y,-h*76.0/64.0),"Flying sprite keeps original wing/bob pivots")
	arena.queue_free()
	await process_frame
	print("v24 creep grounding: %d checks, %d failures." %[checks,failures])
	quit(1 if failures>0 else 0)
