extends SceneTree
## Inspect the actual Arena's enemy strip commands. Changing the visibility
## of mana must not remove HP, elite/status art, or mutate the model's pools.
const Run := preload("res://game/run_model.gd")
const EliteRules := preload("res://game/elite_creeps.gd")
class RenderProbe extends "res://game/arena.gd":
	var bars:Array[Dictionary]=[]
	var labels:Array[String]=[]
	var headings:Array[String]=[]
	func middle(rect:Rect2,s:String,size:int,color:Color=LIGHT)->void:
		labels.append(s)
		super(rect,s,size,color)
	func ui_heading(rect:Rect2,s:String,size:int,color:Color=LIGHT)->void:
		headings.append(s)
		super(rect,s,size,color)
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
			e.wind=0.0
			r.p=Vector2(460,Run.FLOOR)
			arena.cam=106.0
			var mana:float=e.mana
			var cap:float=e.max_mana
			if cap>0.0: mana_users+=1
			arena.bars.clear()
			arena.labels.clear()
			arena.headings.clear()
			arena.queue_redraw()
			await process_frame
			await process_frame
			ck(arena.bars.size()==1,"One HP strip only: "+str(key))
			ck(arena.bars.any(func(b):return b.value==e.hp and b.cap==e.max_hp and b.rect.size.y==(8 if e.is_boss else 7)),"Health strip retains exact value, size and max: "+str(key))
			ck(e.mana==mana and e.max_mana==cap,"Drawing doesn't change enemy mana: "+str(key))
			ck(not arena.labels.any(func(t):return t.begins_with(e.name)),"No duplicate name above enemy: "+str(key))
			ck(arena.headings.any(func(t):return t.begins_with(e.name))==e.is_boss,"Boss name remains in HUD only: "+str(key))
			if e.is_boss and e.style=="seeker_boss":
				e.wind=.2
				arena.labels.clear()
				arena.queue_redraw()
				await process_frame
				await process_frame
				ck("Замах" in arena.labels,"Telegraph text still appears during Seeker attack")
	# Render each existing elite modifier, without its textual duplicate.
	r.start(0,27)
	var foe:Dictionary=r.foes[0]
	r.foes.assign([foe])
	foe.x=490.0
	r.p=Vector2(460,Run.FLOOR)
	for kind:String in EliteRules.KINDS:
		foe.elite=kind
		arena.labels.clear()
		arena.bars.clear()
		arena.queue_redraw()
		await process_frame
		await process_frame
		ck(not arena.labels.any(func(t):return t.begins_with(EliteRules.LABEL[kind])),"Elite icon replaces its text: "+kind)
		ck(arena.bars.size()==1,"Elite HP remains: "+kind)
	ck(mana_users>=8,"Includes multiple real mana-using enemies")
	arena.queue_free()
	await process_frame
	print("Enemy health strips: %d checks; %d failures; %d distinct stage/sprite types, %d with mana."%[checks,failures,seen.size(),mana_users])
	quit(0 if failures==0 else 1)
