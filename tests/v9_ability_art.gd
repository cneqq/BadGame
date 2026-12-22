extends SceneTree
# Ability art is reached through the actual touch UI; combat model still owns shots and damage.
const Ink := preload("res://game/illustrated_heroes.gd")
const Run := preload("res://game/run_model.gd")
const STEP:=1.0/60.
var n:=0
var failures:=PackedStringArray()

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	n+=1
	if not ok:
		failures.append(what)
		push_error(what)

func tap(a,r:Rect2,id:int=0)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=a.get_global_transform_with_canvas()*(r.get_center())
	e.pressed=true
	a._input(e)
	var release:=e.duplicate() as InputEventScreenTouch
	release.pressed=false
	a._input(release)

func begin(a,h:int)->void:
	a.menu()
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[h])
	tap(a,a.GUIDEBACK)
	ck(a.model.state=="combat" and a.model.hero==h,"Enter live combat through hero and loadout screens")

func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	a.hero_unlocks.archer_unlocked=true
	var m=a.model
	await process_frame
	for i in [Ink.FURY,Ink.MARK,Ink.FROST,Ink.VOLLEY]:
		var sprite: String = "hunter" if i<Ink.FROST else "archer"
		ck(a.tex.has(Ink.key(sprite,i)) and Ink.count(sprite,i)>=12,"Distinct imported sequence "+Ink.ACTIONS[i])
	for skill in [0,1]:
		begin(a,0)
		m.foes.clear()
		m.face=-1
		var mana:float=m.mana
		tap(a,a.layout.rect_for("fury" if skill==0 else "mark"))
		var act:=Ink.FURY if skill==0 else Ink.MARK
		var pose:Vector2i=a.painted_player_pose()
		ck(pose==Vector2i(act,0) and Ink.facing_for(m,pose)==-1,"Accepted Hunter cast displays the right new clip immediately")
		ck(is_equal_approx(m.mana,mana-m.mana_cost(skill)),"Hunter cast charges existing mana cost exactly once")
		var at:float=m.visual_skill_at
		a._physics_process(STEP)
		tap(a,a.layout.rect_for("fury" if skill==0 else "mark"))
		ck(is_equal_approx(m.visual_skill_at,at),"Blocked repeat cannot restart the animated cast")
		var seen:Dictionary={}
		var impact_frame:=-1
		for i in range(34):
			var next:Vector2i=a.painted_player_pose()
			if next.x==act: seen[next.y]=true
			if skill==1 and impact_frame<0 and m.marks.size()==1 and m.marks[0].hit: impact_frame=next.y
			a._physics_process(STEP)
		ck(seen.size()>=12 and a.painted_player_pose().x==Ink.IDLE,"Hunter pose sequence advances and returns to idle")
		if skill==1: ck(abs(impact_frame-12)<=1,"Mark's real delayed impact is aligned with the extended gesture")
		if skill==0: ck(m.fury>2.0,"Fury continues after one flourish without replaying it")
		m.enter_stage()
		ck(a.painted_player_pose().x==Ink.IDLE and m.visual_skill_kind.is_empty(),"No old skill art retained at next stage")
	for skill in [0,1]:
		begin(a,1)
		m.foes.clear()
		var act:=Ink.FROST if skill==0 else Ink.VOLLEY
		var tag:="frost" if skill==0 else "volley"
		var count:=1 if skill==0 else 3
		var mana:float=m.mana
		tap(a,a.layout.rect_for("fury" if skill==0 else "mark"))
		ck(a.painted_player_pose()==Vector2i(act,0) and m.arrows.is_empty(),"Drow begins reserved skill draw before any projectile")
		ck(is_equal_approx(m.mana,mana-m.mana_cost(skill)),"Drow cast retains original mana cost")
		for i in range(5): a._physics_process(STEP)
		ck(a.painted_player_pose().x==act and m.arrows.is_empty(),"Drow waits for existing Archer draw timing")
		a._physics_process(STEP)
		ck(a.painted_player_pose()==Vector2i(act,Ink.BOW_RELEASE) and m.arrows.size()==count,"Skill graphic releases on the live arrow tick")
		for arrow in m.arrows: ck(arrow.shot_kind==tag,"Matching cosmetic projectile kind on "+tag)
		var stage_before:int=m.stage
		m.enter_stage()
		ck(m.stage==stage_before and a.painted_player_pose().x==Ink.IDLE and m.visual_attack_kind=="attack","New stage clears skill sequence")
		m.foes.clear()
		m.jump()
		m.cooldowns[skill]=0.0
		tap(a,a.layout.rect_for("fury" if skill==0 else "mark"))
		ck(a.painted_player_pose()==Vector2i(act,Ink.BOW_RELEASE) and m.arrows.size()==count,"Airborne skill uses release without adding delay")
		a.queue_redraw()
		await process_frame
		await process_frame
		# Follow the live projectile to a neutral and verify the existing damage event
		# now carries provenance and an actual impact direction for the renderer.
		begin(a,1)
		var target:Dictionary=m.foes[0]
		m.foes.assign([target])
		target.x=m.p.x+88.; target.home=target.x; target.y=Run.FLOOR; target.home_y=Run.FLOOR
		target.hover=0.; target.speed=0.; target.hp=5000.; target.max_hp=5000.
		m.face=1
		tap(a,a.layout.rect_for("fury" if skill==0 else "mark"))
		for i in range(19): a._physics_process(STEP)
		var tagged:=false
		for impact in m.effects:
			if impact.kind!="damage" or impact.get("shot_kind","")!=tag: continue
			var heading:Vector2=impact.shot_dir
			tagged=is_equal_approx(heading.length(),1.0) and heading.x>.9
			if tagged: break
		ck(tagged and target.hp<5000.,"Live "+tag+" impact retains damage and reports actual direction for the skill effect")
	# Same renderer used by boss, with the established release exactly on the volley event.
	var boss={"wind":.3,"windup":.84,"boss_mode":"volley","boss_cast_timer":0.0}
	ck(Ink.boss_pose(boss,2.0).x==Ink.VOLLEY,"Boss's actual volley mode uses its new draw sequence")
	boss.wind=0.;boss.boss_cast_timer=.34;boss.boss_cast="volley"
	ck(Ink.boss_pose(boss,2.3)==Vector2i(Ink.VOLLEY,Ink.BOW_RELEASE),"Boss uses new volley frame at release")
	a.queue_free()
	await process_frame
	print("v9 ability art: %d checks; %d failures" % [n,failures.size()])
	quit(0 if failures.is_empty() else 1)
