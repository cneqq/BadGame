extends SceneTree
# Capture the arguments sent by the real combat draw, then run the ordinary atlas renderer.
class RenderProbe extends "res://game/arena.gd":
	var latest:Dictionary={}
	func hero_actor(sprite:String,feet:Vector2,height:float,facing:int,tint:Color,poses:Vector4i,upper_face:int,deform:Vector2=Vector2.ONE,ink_pose:Vector2i=Vector2i.ZERO)->void:
		latest={"sprite":sprite,"feet":feet,"height":height,"tint":tint,"deform":deform,"pose":ink_pose}
		super(sprite,feet,height,facing,tint,poses,upper_face,deform,ink_pose)

var failures:=PackedStringArray()
var checks:=0
func ck(valid:bool,what:String)->void:
	checks+=1
	if not valid:
		failures.append(what)
		push_error(what)
func _initialize()->void: call_deferred("exercise")

func frame(a:RenderProbe)->Dictionary:
	a.latest={}
	a.queue_redraw()
	await process_frame
	await process_frame
	return a.latest.duplicate()

func exercise()->void:
	var a:=RenderProbe.new()
	root.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	var m=a.model
	m.start(0,37)
	var base:=await frame(a)
	if base.is_empty():
		push_error("Combat did not draw Hunter through hero_actor")
		quit(1)
		return
	ck(base.sprite=="hunter" and base.tint==Color.WHITE and is_equal_approx(base.height,81.0*a.WorldInk.SCALE),"Normal unaltered size and palette")
	m.ability(0)
	var fury_time:float=m.fury
	var position:Vector2=m.p
	var acted:=await frame(a)
	ck(fury_time>0.0 and acted.pose.x==a.HeroInk.FURY,"Real first ability and atlas cast frame")
	ck(is_equal_approx(acted.height/base.height,0.92) and acted.feet==base.feet and acted.deform==base.deform,"Uniform 8% reduction, same foot pivot and pose deformation")
	ck(acted.tint.r>=.99 and acted.tint.g<.72 and acted.tint.b<.70 and acted.tint.a==1.0,"Crimson texturing, no flat replacement or opacity loss")
	ck(m.fury==fury_time and m.p==position,"Drawing does not consume buff time or move the body")
	var small:Rect2=a.HeroInk.destination("hunter",acted.height)
	var normal:Rect2=a.HeroInk.destination("hunter",base.height)
	ck(small.size.is_equal_approx(normal.size*.92) and small.position.is_equal_approx(normal.position*.92),"Atlas width and height scale around identical ink sole pivot")
	m.elapsed+=1.0
	m.fury=.01
	m.immunity=.2
	a.clock=PI/76.
	var last:=await frame(a)
	ck(last.pose.x!=a.HeroInk.FURY and last.height==acted.height and last.tint.r==acted.tint.r and is_equal_approx(last.tint.a,.6),"Fury persists past cast; hit flash preserves translucency")
	m.immunity=0
	m.advance(.03,0.,false)
	var after:=await frame(a)
	ck(m.fury==0.0 and after.tint==base.tint and after.height==base.height,"Expiry restores normal rendering")
	m.ability(1)
	var mark:=await frame(a)
	ck(mark.pose.x==a.HeroInk.MARK and mark.height==base.height and mark.tint==base.tint,"Second skill does not shrink or tint Seeker")
	m.start(1,37)
	m.ability(0)
	var frost:=await frame(a)
	ck(frost.sprite=="archer" and frost.height==base.height and frost.tint==base.tint,"Archer frost ability unchanged")
	m.fury=1.0
	frost=await frame(a)
	ck(frost.height==base.height and frost.tint==base.tint,"Even a stale Fury timer cannot tint Archer")
	m.start(2,37)
	m.fury=1.0
	var butcher:=await frame(a)
	ck(a.player_ink_scale()==1.0 and butcher.is_empty(),"Butcher stays on his separate painter")
	print("Fury world rendering: %d checks, %d failures."%[checks,failures.size()])
	a.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
