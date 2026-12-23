extends SceneTree
# Generated layouts in the real Arena, not a synthetic one-platform map.
const Run:=preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var checks:=0
var fails:=0

func _initialize()->void: call_deferred("_probe")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		fails+=1
		push_error(what)

func seat(r,p:Vector2)->void:
	r.p=p
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.dropping_through=false

func seconds(r,steps:int)->void:
	for tick in range(steps): r.advance(STEP,0.0,false)

func drawn(v)->void:
	v.queue_redraw()
	await process_frame
	await process_frame

func nearest_lower(r,deck:Rect2)->float:
	var x:=deck.get_center().x
	var y:float=r.floor_y_at(x)
	for surface:Rect2 in r.scaffolds()+r.rocks():
		if surface.position.y>deck.end.y and x>surface.position.x and x<surface.end.x:
			y=minf(y,surface.position.y)
	return y

func _probe()->void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v)
	v.set_process(false);v.set_physics_process(false);v.soundscape.set_muted(true)
	var r=v.model
	var draws:Array[int]=[0]
	v.draw.connect(func(): draws[0]+=1)
	var seeds:Array[int]=[]
	for seed_value in range(96):
		r.start(0,seed_value);r.stage=2;r.enter_stage()
		if not r.optional_ice_bridge().is_empty(): seeds.append(seed_value)
		if seeds.size()>=4: break
	ck(seeds.size()>=3,"optional ice geometry appears in real generated layouts")
	for n in seeds:
		for hero in range(3):
			r.start(hero,n);r.stage=2;r.enter_stage()
			r.foes.clear()
			var before:Dictionary=r.optional_ice_bridge()
			var deck:Rect2=before.rect
			var x:float=deck.get_center().x
			var floor:=nearest_lower(r,deck)
			var original:float=r.hp
			var gold:int=r.shop.gold
			var initial_draws:=draws[0]
			v.cam=clampf(x-480,0,r.width()-960)
			seat(r,Vector2(x,floor))
			seconds(r,90)
			ck(r.optional_ice_bridge().phase=="idle" and r.grounded,"walking below the ice cannot crack it")
			ck(deck in r.scaffolds(),"live bridge is part of real one-way collision")
			await drawn(v)
			seat(r,Vector2(x,deck.position.y))
			seconds(r,3)
			ck(r.optional_ice_bridge().phase=="crack","standing on the bridge starts the warning before losing footing")
			ck(r.grounded and is_equal_approx(r.p.y,deck.position.y),"warning doesn't teleport/drop the player immediately")
			await drawn(v)
			for i in range(140):
				seconds(r,1)
				if r.optional_ice_bridge().phase=="broken": break
			ck(r.optional_ice_bridge().phase=="broken","bridging piece breaks after the warning")
			ck(not deck in r.scaffolds(),"broken ice isn't a ghost platform")
			var collision:float=r.segment_limit(Vector2(x,deck.position.y-22),Vector2(x,deck.end.y+26))
			ck(is_equal_approx(collision,1.0),"projectiles and sight do not collide with a broken plank")
			await drawn(v)
			for i in range(90): seconds(r,1)
			ck(r.p.y>deck.position.y+25 and r.grounded,"player drops and lands in the lower route")
			ck(absf(r.hp-original)<.001 and r.shop.gold==gold and not r.gate_open(),"fall is safe and cannot affect loot or unlock the boss portal")
			ck(draws[0]>=initial_draws+3,"real Arena draws idle, cracking and falling state")
			r.enter_stage()
			seconds(r,3)
			ck(r.optional_ice_bridge().phase=="broken" and not deck in r.scaffolds() and r.shop.gold==gold,"technical reentry keeps state without another platform or reward")
			r.start(hero,n);r.stage=2;r.enter_stage()
			ck(r.optional_ice_bridge().phase=="idle","new runs regain an intact bridge")
	v.queue_free();await process_frame
	print("Generated ice gameplay: ",checks," checks, ",fails," failures, ",seeds.size()," seeds")
	quit(0 if fails==0 else 1)
