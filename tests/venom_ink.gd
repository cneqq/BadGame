extends SceneTree
class Sample extends Node2D:
	const Ink=preload("res://game/creep_combat_ink.gd")
	const Fog=preload("res://game/night_painter.gd")
	const V=preload("res://game/venom_ink.gd")
	var model=preload("res://game/run_model.gd").new(true)
	var cam:=0.0
	var draws:=0
	func _ready():
		model.start(0,123)
		cam=model.world.rolling(0).sections[0].start
		V.prepare()
	func _draw():
		var t:=draws/40.0
		model.elapsed=t*2.39
		var e:={"x":cam+490,"y":421.0,"mist_life":1.55-t*1.54,"wind":0.0,"windup":1.0,"boss_mode":"mist"}
		Fog.area(self,e)
		V.fog(self,e,true)
		var b:={"origin":Vector2(cam+300,345),"target":Vector2(cam+110,421),"age":t*.43,"pos":Vector2(cam+180,351)}
		Ink.spit(self,b)
		for terrain in [true,false]:
			V.pool(self,{"pos":Vector2(cam+110,270),"terrain":terrain,"life":2.4-model.elapsed,"bounds":Vector2(cam+59,cam+161)})
		Ink.effect(self,{"kind":"creep_spit_splash","life":.30*(1-t)},Vector2(350,400))
		draws+=1
func _initialize(): call_deferred("test")
func test():
	var sample:=Sample.new()
	root.add_child(sample)
	for frame in 41:
		sample.queue_redraw()
		await process_frame
		await process_frame
	assert(sample.draws>=40)
	print("Effect draw cycles OK: ",sample.draws)
	sample.queue_free()
	quit()
