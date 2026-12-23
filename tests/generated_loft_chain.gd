extends SceneTree
# End-to-end generated scene, never modifies loot specs, geometry or stage entrances.
const Run:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Motion:=preload("res://game/expansion_motion.gd")
const DT:=1.0/60.0
var checks:=0
var fails:=0

func _initialize()->void: call_deferred("_probe")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		fails+=1
		push_error(what)

func full_pair(r) -> Array:
	var result:Array=[]
	for obj:Dictionary in r.loot.objects:
		if obj.kind==Loot.BARREL: result.append(obj)
	return result

func chord(a, key:String)->void:
	var rect:Rect2=a.hud_control_rect(key)
	for press in [true,false]:
		var input:=InputEventScreenTouch.new()
		input.index=0
		input.position=a.get_global_transform_with_canvas()*rect.get_center()
		input.pressed=press
		a._input(input)

func seat(r,p:Vector2,face:int)->void:
	r.p=p
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.face=face

func point(r,first:Dictionary,second:Dictionary) -> Vector3:
	var h:float=first.foot.y
	for delta in [-70.0,-52.0,-84.0,-96.0,70.0,52.0,84.0,96.0,-31.0,31.0]:
		var x:float=first.foot.x+delta
		var face:int=-1 if delta>0.0 else 1
		if x<12 or x>r.width()-12: continue
		var floor:float=r.floor_y_at(x)
		for deck:Rect2 in r.scaffolds()+r.rocks():
			if x>=deck.position.x+8 and x<=deck.end.x-8 and absf(deck.position.y-h)<4.0: floor=deck.position.y
		var own:=Vector2(x,floor)
		if absf(floor-h)>7.0: continue
		if not r.clear_line(own-Vector2(0,35),Loot.middle(first)): continue
		var other:=Loot.middle(second)-(own-Vector2(0,35))
		if other.x*face>=-25 and other.x*face<=108 and absf(other.y)<=76 and r.clear_line(own-Vector2(0,35),Loot.middle(second)): continue
		return Vector3(x,floor,face)
	return Vector3.INF

func advance_for(r,t:float)->void:
	var left:=t
	while left>DT:
		r.advance(DT,0.0,false)
		left-=DT
	if left>.00001: r.advance(left,0.0,false)

func _probe()->void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v)
	v.set_process(false)
	v.set_physics_process(false)
	v.soundscape.set_muted(true)
	var r=v.model
	var draws:=ProbeMotion.new()
	v.expansion_motion=draws
	var events:PackedStringArray=[]
	r.audio_cue.connect(func(s): events.append(s))
	var candidates:Array[Vector2i]=[]
	for seed_value in range(90):
		r.start(0,seed_value)
		for stage in range(4):
			r.stage=stage
			r.enter_stage()
			var pair:=full_pair(r)
			ck(pair.size()<=2,"only one extra barrel at most")
			if pair.size()==2 and candidates.size()<8:
				candidates.append(Vector2i(seed_value,stage))
		if candidates.size()>=8 and seed_value>=16: break
	ck(candidates.size()>=3,"generated gameplay contains a small, genuinely variable pair placement")
	for trial in candidates:
		r.start(0,trial.x)
		r.stage=trial.y
		r.enter_stage()
		var original_foes:int=r.foes.size()
		r.foes.clear() # isolate the fuse from moving enemies, not from platform physics
		var gold:int=r.shop.gold
		var pair:=full_pair(r)
		ck(pair.size()==2,"pair comes from current seed world without injection")
		if pair.size()!=2: continue
		var a:Dictionary=pair[0]
		var b:Dictionary=pair[1]
		var co:=point(r,a,b)
		if co==Vector3.INF:
			var old:=a
			a=b
			b=old
			co=point(r,a,b)
		ck(co!=Vector3.INF,"standing position can aim at just one real prop")
		if co==Vector3.INF: continue
		ck(Loot.middle(a).distance_to(Loot.middle(b))<=Loot.BLAST and r.clear_line(Loot.middle(a),Loot.middle(b)),"the generated pair has a real, clear connecting path")
		seat(r,Vector2(co.x,co.y),int(co.z))
		v.cam=clampf(co.x-480,0,r.width()-960)
		events.clear()
		chord(v,"attack")
		ck(a.state=="live" and b.state=="ready","actual touch input arms only one barrel")
		v.queue_redraw()
		await process_frame
		await process_frame
		# Retreat outside the effect for repeatable health and runtime tests.
		var far:float=clampf(co.x-int(co.z)*255,12,r.width()-12)
		seat(r,Vector2(far,r.floor_y_at(far)),int(co.z))
		advance_for(r,Loot.FUSE-.03)
		ck(a.state=="live" and b.state=="ready","second never anticipates first timer")
		draws.blast_points.clear()
		advance_for(r,.03)
		ck(a.state=="spent" and b.state=="live" and is_equal_approx(b.fuse,Loot.FUSE),"first effect starts second's full warning")
		v.queue_redraw()
		await process_frame
		await process_frame
		ck(draws.blast_points.size()==1,"only the first original animation starts in the drawn Arena")
		advance_for(r,Loot.FUSE-.03)
		ck(b.state=="live","second retains the whole warning")
		draws.blast_points.clear()
		advance_for(r,.03)
		v.queue_redraw()
		await process_frame
		await process_frame
		ck(b.state=="spent" and b.motion_at>a.motion_at and events.count("night_slam")==2,"second distinct effect plays a single time")
		ck(draws.blast_points.size()==1 and absf(draws.blast_points[0].x-(float(b.foot.x)-v.cam))<.2,"animated hit drawn from the second prop, not an echo at the first")
		ck(r.shop.gold==gold,"neither breaks nor the chain pays gold")
		r.enter_stage()
		r.foes.clear()
		r.advance(.1,0.0,false)
		ck(a.state=="spent" and b.state=="spent" and events.count("night_slam")==2 and r.shop.gold==gold,"stage re-entry cannot trigger another chain")
		r.start(0,trial.x);r.stage=trial.y;r.enter_stage()
		ck(full_pair(r)[0].state=="ready" and full_pair(r)[1].state=="ready" and r.foes.size()==original_foes,"new run sees same intact pair and unchanged foe count")
	v.queue_free()
	await process_frame
	print("Generated chain scene: ",checks," checks, ",fails," failures, ",candidates.size()," generated pairs.")
	quit(0 if fails==0 else 1)

class ProbeMotion extends Motion:
	var blast_points:Array[Vector2]=[]
	func play(c:CanvasItem,kind:String,p:Vector2,t:float,sample_reward:=true) -> void:
		if kind=="barrel" and t>=0.0 and t<.015 and not p in blast_points:
			blast_points.append(p)
		super.play(c,kind,p,t,sample_reward)
