extends SceneTree
## Inspect the actual Arena's enemy strip commands. Changing the visibility
## of mana must not remove HP, elite/status art, or mutate the model's pools.
const Run := preload("res://game/run_model.gd")
class RenderProbe extends "res://game/arena.gd":
	var bars:Array[Dictionary]=[]
	func strip(r:Rect2,n:float,total:float,c:Color)->void:
		bars.append({"rect":r,"value":n,"cap":total,"color":c})
		super(r,n,total,c)
var checks:=0
var failures:=0
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func _initialize()->void: call_deferred("exercise")
func exercise()->void:
	var arena:=RenderProbe.new()
	root.add_child(arena)
	arena.set_process(false)
	arena.set_physics_process(false)
	arena.soundscape.set_muted(true)
	var r=arena.model
	var seen:Dictionary={}
	var mana_users:=0
	for stage in range(4):
		r.start(0,27)
		r.stage=stage
		r.enter_stage()
		var all:Array[Dictionary]=r.foes.duplicate()
		for e:Dictionary in all:
			var key:=[stage,e.sprite,e.is_boss]
			if seen.has(key): continue
			seen[key]=true
			r.foes.assign([e])
			e.x=490.0
			e.y=Run.FLOOR
			arena.cam=106.0
			var mana:float=e.mana
			var cap:float=e.max_mana
			if cap>0.0: mana_users+=1
			arena.bars.clear()
			arena.queue_redraw()
			await process_frame
			await process_frame
			ck(arena.bars.size()==1,"One HP strip only: "+str(key))
			ck(arena.bars.any(func(b):return b.value==e.hp and b.cap==e.max_hp and b.rect.size.y==(8 if e.is_boss else 7)),"Health strip retains exact value, size and max: "+str(key))
			ck(e.mana==mana and e.max_mana==cap,"Drawing doesn't change enemy mana: "+str(key))
	ck(mana_users>=8,"Includes multiple real mana-using enemies")
	arena.queue_free()
	await process_frame
	print("Enemy health strips: %d checks; %d failures; %d distinct stage/sprite types, %d with mana."%[checks,failures,seen.size(),mana_users])
	quit(0 if failures==0 else 1)
