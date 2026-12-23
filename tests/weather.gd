extends SceneTree
class Sample extends Node2D:
	const W=preload("res://game/weather.gd")
	var model=preload("res://game/run_model.gd").new(true)
	var cam:=0.0
	var draws:=0
	func _ready():
		model.start(0,731)
		preload("res://game/venom_ink.gd").prepare()
	func _draw():
		var rect:=Rect2(-145,0,1250,540)
		var state:int=model.rng.state
		W.sky(self,rect)
		W.near(self,rect)
		assert(state==model.rng.state)
		draws+=1
func _initialize(): call_deferred("check")
func check():
	var v:=Sample.new()
	root.add_child(v)
	for stage in 4:
		v.model.stage=stage
		v.model.enter_stage()
		var calm:=false
		var storm:=false
		for second in 27:
			v.model.elapsed=second
			v.cam=second*(v.model.width()-960)/26
			var power:=Sample.W.strength(731,stage,second)
			assert(power>=0 and power<=1)
			calm=calm or power==0
			storm=storm or power==1
			v.queue_redraw()
			await process_frame
		assert(calm and storm)
	print("Weather cycles, four biomes and RNG isolation: ",v.draws)
	v.queue_free()
	quit()
