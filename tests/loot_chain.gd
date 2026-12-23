extends SceneTree
# Exercise prop state changes through real touch controls and the Arena draw path.
const Run:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Ink:=preload("res://game/loot_ink.gd")
const Motion:=preload("res://game/expansion_motion.gd")
const STEP:=1.0/60.0
const FLOOR:=421.0
var checks:=0
var misses:=PackedStringArray()

func _initialize()->void: call_deferred("_probe")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		misses.append(what)
		push_error(what)

func bare(id:int,at:Vector2,kind:String=Loot.BARREL)->Dictionary:
	# Same spec shape as production planner; only spatial fixture data differs.
	return {"id":id,"kind":kind,"foot":at,"gold":3 if kind==Loot.CRATE else 0,"tier":0,"state":"ready","fuse":0.0,"motion_at":-1.0}

func setup(r,items:Array[Dictionary],solid:Rect2=Rect2())->void:
	r.start(0,73)
	r.foes.clear()
	r.rocks().clear()
	r.scaffolds().clear()
	r.combat_solids.clear()
	if solid.has_area(): r.combat_solids.append(solid)
	r.loot.per_stage[0]=items
	r.loot.enter(0,items)
	seat(r,Vector2(244.0,FLOOR))

func seat(r,p:Vector2)->void:
	r.p=p
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.face=1

func chord(a, key:String)->void:
	var rect: Rect2=a.hud_control_rect(key)
	for press in [true,false]:
		var input:=InputEventScreenTouch.new()
		input.index=0
		input.position=a.get_global_transform_with_canvas()*rect.get_center()
		input.pressed=press
		a._input(input)

func tick(r,dt:float)->void:
	# Match real model's timer hand-off exactly, while isolating other AI/regen.
	r.elapsed+=dt
	r.immunity=maxf(0.0,r.immunity-dt)
	r.loot.tick(r,dt)

func warn_count(r)->int:
	var sink:=WarningSink.new(r)
	Ink.warnings(sink)
	return sink.arcs

func stable(c:Dictionary,p:Vector2)->Dictionary:
	var copy:=c.duplicate(true)
	copy.x=p.x
	copy.home=p.x
	copy.y=p.y
	copy.home_y=p.y
	copy.hover=0.0
	copy.hp=550.0
	copy.max_hp=550.0
	copy.elite_kind=""
	copy.elite_add=false
	copy.marked=0.0
	return copy

func signal_counter(r)->Array[int]:
	var hits:Array[int]=[0]
	r.audio_cue.connect(func(key:String):
		if key=="night_slam": hits[0]+=1)
	return hits

func positive(a,foe:Dictionary,boss:Dictionary, reverse:bool)->void:
	var r=a.model
	var bolt_a:=bare(41,Vector2(300.0,FLOOR))
	var bolt_b:=bare(44,Vector2(382.0,FLOOR))
	var crate:=bare(46,Vector2(391.0,FLOOR),Loot.CRATE)
	var chest:=bare(49,Vector2(370.0,FLOOR),Loot.CHEST)
	var outside:=bare(52,Vector2(476.0,FLOOR))
	var objects:Array[Dictionary]=[bolt_a,bolt_b,crate,chest,outside]
	if reverse: objects.reverse()
	setup(r,objects)
	var key:="reverse" if reverse else "forward"
	var emitted:=signal_counter(r)
	var first_only:=stable(foe,Vector2(258.0,FLOOR))
	var both:=stable(foe,Vector2(343.0,FLOOR))
	var second_only:=stable(foe,Vector2(431.0,FLOOR))
	var protected:=stable(boss,Vector2(346.0,FLOOR))
	var gold:int=r.shop.gold
	var xp:int=r.xp
	# Arm A with real player's touch. B, chest, crate and foe are out of weapon reach.
	chord(a,"attack")
	ck(bolt_a.state=="live" and is_equal_approx(bolt_a.fuse,Loot.FUSE) and bolt_b.state=="ready",key+": normal touch arms first barrel only")
	ck(warn_count(r)==2,key+": first barrel has exactly one warning (two arcs)")
	seat(r,Vector2(342.0,FLOOR))
	r.foes.assign([first_only,both,second_only,protected])
	var hp:float=r.hp
	tick(r,Loot.FUSE-.02)
	ck(emitted[0]==0 and r.hp==hp and bolt_a.state=="live" and bolt_b.state=="ready",key+": no early damage or chain")
	tick(r,.02)
	ck(bolt_a.state=="spent" and emitted[0]==1 and absf(bolt_a.motion_at-r.elapsed)<.00001,key+": first detonates once at fuse")
	ck(is_equal_approx(hp-r.hp,Loot.BLAST_HERO) and is_equal_approx(first_only.hp,550.0-Loot.BLAST_FOE) and is_equal_approx(both.hp,550.0-Loot.BLAST_FOE) and second_only.hp==550.0,key+": first applies ordinary damage only in its radius")
	ck(protected.hp==550.0,key+": actual boss protected from first blast")
	ck(bolt_b.state=="live" and is_equal_approx(bolt_b.fuse,Loot.FUSE) and bolt_b.motion_at<0.0,key+": same-level neighbor starts full fuse, independently of array order")
	ck(warn_count(r)==2,key+": chain keeps the second barrel warning visible")
	ck(crate.state=="ready" and chest.state=="ready" and outside.state=="ready",key+": other loot untouched and an out-of-radius third barrel stays ready")
	tick(r,Loot.FUSE-.02)
	ck(emitted[0]==1 and bolt_b.state=="live" and is_equal_approx(r.hp,hp-Loot.BLAST_HERO),key+": second damage cannot precede warning")
	tick(r,.02)
	ck(bolt_b.state=="spent" and emitted[0]==2 and warn_count(r)==0,key+": second is one animation/audio event and warning ends")
	ck(is_equal_approx(hp-r.hp,2.0*Loot.BLAST_HERO) and is_equal_approx(first_only.hp,550.0-Loot.BLAST_FOE) and is_equal_approx(both.hp,550.0-2.0*Loot.BLAST_FOE) and is_equal_approx(second_only.hp,550.0-Loot.BLAST_FOE),key+": second applies the same ordinary damage and only once")
	ck(protected.hp==550.0 and protected.is_boss,key+": actual boss protected from both")
	var after:float=r.hp
	var time_a:float=bolt_a.motion_at
	var time_b:float=bolt_b.motion_at
	for _i in range(90): tick(r,STEP)
	ck(emitted[0]==2 and r.hp==after and bolt_a.motion_at==time_a and bolt_b.motion_at==time_b,key+": overlapping radius cannot re-arm spent props")
	ck(r.shop.gold==gold and r.xp==xp and r.kills==0,key+": no new currency/XP receipts or prop kills")
	# Continuing runtime draw should emit one clip per spent visual, not new hits.
	a.cam=0.0
	var spy:=MotionSpy.new()
	a.expansion_motion=spy
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(spy.exploded.has(300.0) and spy.exploded.has(382.0) and spy.exploded.size()==2,key+": actual Arena draws two spent clips at two model positions")
	ck(spy.coins==0,key+": no duplicate currency burst in Arena")
	r.enter_stage()
	var states:Dictionary={}
	for prop:Dictionary in r.loot.objects: states[prop.id]=prop.state
	ck(states.get(bolt_a.id)=="spent" and states.get(bolt_b.id)=="spent" and states.get(outside.id)=="ready" and r.shop.gold==gold,key+": stage re-entry retains prop state and wallet")

func negative(a,which:String,other:Vector2,wall:Rect2)->void:
	var r=a.model
	var first:=bare(1,Vector2(300.0,FLOOR))
	var second:=bare(2,other)
	var objects:Array[Dictionary]=[first,second]
	setup(r,objects,wall)
	var from:=Loot.middle(first)
	var to:=Loot.middle(second)
	ck((not r.clear_line(from,to)) if wall.has_area() else from.distance_to(to)>Loot.BLAST,which+": exact fixture blocks geometry or outside radius")
	chord(a,"attack")
	ck(first.state=="live" and second.state=="ready",which+": first can be activated and second initially untouched")
	var emitted:=signal_counter(r)
	tick(r,Loot.FUSE)
	tick(r,Loot.FUSE+.1)
	ck(emitted[0]==1 and first.state=="spent" and second.state=="ready" and second.motion_at==-1.0 and warn_count(r)==0,which+": chain blocked, no warning or duplicate detonation")

func already_live(a)->void:
	# Another direct hit may already have armed the neighbor. Propagation must
	# neither restart its fuse nor attack twice when the two waves meet.
	var r=a.model
	var first:=bare(1,Vector2(300.0,FLOOR))
	var second:=bare(2,Vector2(382.0,FLOOR))
	var objects:Array[Dictionary]=[first,second]
	setup(r,objects)
	seat(r,Vector2(444.0,FLOOR));r.face=-1
	chord(a,"attack")
	tick(r,.41)
	seat(r,Vector2(245.0,FLOOR));r.hit_cd=0.0
	chord(a,"attack")
	ck(first.state=="live" and second.state=="live" and warn_count(r)==4,"overlapping live barrels have independent visible fuses")
	var s:=signal_counter(r)
	tick(r,Loot.FUSE-.41)
	ck(second.state=="spent" and first.state=="live" and is_equal_approx(first.fuse,.41) and s[0]==1,"earlier detonation does not restart another live fuse")
	tick(r,.41)
	ck(first.state=="spent" and s[0]==2,"second live fuse finishes exactly once within its own timer")

func waves(a)->void:
	var r=a.model
	for both_ends in [false,true]:
		for reverse in [false,true]:
			var first:=bare(81,Vector2(300,FLOOR))
			var second:=bare(82,Vector2(382,FLOOR))
			var third:=bare(83,Vector2(464,FLOOR))
			var objects:Array[Dictionary]=[first,second,third]
			if reverse: objects.reverse()
			setup(r,objects)
			chord(a,"attack")
			if both_ends:
				seat(r,Vector2(526,FLOOR));r.face=-1;r.hit_cd=0.0;chord(a,"attack")
			var detonations:=signal_counter(r)
			tick(r,Loot.FUSE*4)
			ck(first.state=="spent" and second.state=="live" and is_equal_approx(second.fuse,Loot.FUSE),"long frame starts a full warning on the middle barrel")
			ck(third.state==("spent" if both_ends else "ready") and detonations[0]==(2 if both_ends else 1),"a wave reaches only directly visible neighbors")
			tick(r,Loot.FUSE)
			ck(second.state=="spent" and detonations[0]==(3 if both_ends else 2),"overlapping waves don't repeat the middle barrel")
			if not both_ends:
				ck(third.state=="live" and is_equal_approx(third.fuse,Loot.FUSE),"third barrel gets a separate warning on its own frame")
			tick(r,Loot.FUSE)
			ck(third.state=="spent" and detonations[0]==3,"three event props settle exactly once, in either array order")

func _probe()->void:
	var a=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	for rect in [a.home_art.action_rect(0),a.HERO_PICK[0],a.SHOP_START]:
		for press in [true,false]:
			var event:=InputEventScreenTouch.new()
			event.index=0;event.position=a.get_global_transform_with_canvas()*rect.get_center();event.pressed=press
			a._input(event)
	ck(a.model.state=="combat","normal touch menu and shop lead to combat")
	var templates:=Run.new()
	templates.start(0,81)
	var enemy:Dictionary=templates.foes.front().duplicate(true)
	templates.stage=1
	templates.enter_stage()
	var boss:Dictionary=templates.foes.back().duplicate(true)
	ck(boss.is_boss and not boss.get("mini_boss",false),"fixture selects actual mine guardian")
	await positive(a,enemy,boss,false)
	await positive(a,enemy,boss,true)
	negative(a,"wall",Vector2(382.0,FLOOR),Rect2(338,350,10,75))
	negative(a,"between levels",Vector2(337.0,360.0),Rect2(282,360,90,12))
	negative(a,"outside radius",Vector2(395.0,FLOOR),Rect2())
	already_live(a)
	waves(a)
	a.queue_free()
	await process_frame
	print("Barrel chain contract: %d checks, %d failed."%[checks,misses.size()])
	quit(0 if misses.is_empty() else 1)

class WarningSink extends RefCounted:
	var cam:=0.0
	var model
	var arcs:=0
	func _init(r)->void: model=r
	func draw_arc(_center,_radius,_first,_last,_segments,_color,_width,_aa)->void: arcs+=1

class MotionSpy extends Motion:
	var exploded: Dictionary={}
	var coins:=0
	func play(c:CanvasItem,kind:String,at:Vector2,age:float,sample_reward:=true)->void:
		if kind=="barrel" and age>=0.0: exploded[at.x]=true
		super.play(c,kind,at,age,sample_reward)
	func reward(c:CanvasItem,p:Vector2,age:float)->void:
		coins+=1
		super.reward(c,p,age)
