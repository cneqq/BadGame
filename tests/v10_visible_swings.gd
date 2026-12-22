extends SceneTree
# Real touch, live damage, imported pixels at the same steps the arena actually draws.
const Ink := preload("res://game/illustrated_heroes.gd")
const Run := preload("res://game/run_model.gd")
const STEP:=1.0/60.
var n:=0
var failures:=PackedStringArray()
var draws:=0

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	n+=1
	if not ok:
		failures.append(what)
		push_error(what)

func finger(a,rect:Rect2,down:bool,id:int=0)->void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=a.get_global_transform_with_canvas()*(rect.get_center())
	event.pressed=down
	a._input(event)

func tap(a,r:Rect2,id:int=0)->void:
	finger(a,r,true,id)
	finger(a,r,false,id)

func begin(a,h:int)->void:
	a.menu()
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[h])
	tap(a,a.GUIDEBACK)
	ck(a.model.state=="combat" and a.model.hero==h,"Enter live combat through hero and loadout screens")

func draw_once(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func actor_image(a,s:String,pose:Vector2i)->Image:
	var atlas:CanvasTexture=a.tex[Ink.key(s,pose.x)]
	return atlas.diffuse_texture.get_image().get_region(Rect2i(Ink.source(s,pose)))

func upper_repaint_ratio(one:Image,two:Image)->float:
	var occupied:=0
	var changed:=0
	for y in range(25,112):
		for x in range(62,183):
			var a:=one.get_pixel(x,y)
			var b:=two.get_pixel(x,y)
			if maxf(a.a,b.a)<.53: continue
			occupied+=1
			var rgb_delta:=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
			if absf(a.a-b.a)>.38 or (minf(a.a,b.a)>.53 and rgb_delta>.59): changed+=1
	return float(changed)/maxf(1,occupied)

func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	a.draw.connect(func(): draws+=1)
	a.hero_unlocks.archer_unlocked=true
	await draw_once(a)
	var m=a.model
	ck(Ink.count("hunter",Ink.ATTACK)==28,"Game actually loaded the replacement 28-frame solid-arm strike atlas")
	var button:Rect2=a.layout.rect_for("attack")
	for face in [1,-1]:
		begin(a,0)
		var mops:Dictionary=m.foes[0]
		m.foes.assign([mops])
		mops.x=m.p.x+face*58.
		mops.home=mops.x
		mops.y=Run.FLOOR
		mops.home_y=Run.FLOOR
		mops.hover=0.
		mops.speed=0.
		mops.hp=9999.
		mops.max_hp=9999.
		m.face=face
		var initial:float=mops.hp
		tap(a,button,1)
		var pose:Vector2i=a.painted_player_pose()
		var accepted:float=m.visual_attack_at
		ck(pose==Vector2i(Ink.ATTACK,0) and mops.hp<initial,"A single tap applies original damage on tick 0 and immediately shows the first pose")
		ck(Ink.facing_for(m,pose)==face and is_equal_approx(m.hit_cd,.56),"Direction and regular cooldown stay unchanged")
		var frames:Dictionary={}
		var found_contact:=false
		var saw_recovery:=false
		var pre:Image
		var hit:Image
		var out:Image
		var first_draws:=draws
		var reverse:Rect2=a.layout.rect_for("left" if face==1 else "right")
		for i in range(26):
			if i==7: finger(a,reverse,true,2)
			if i==9:
				ck(m.face==-face,"Real movement reversed during original attack follow-through")
				finger(a,reverse,false,2)
			var p:Vector2i=a.painted_player_pose()
			if p.x==Ink.ATTACK:
				frames[p.y]=true
				ck(Ink.facing_for(m,p)==face,"Hands keep the accepted hit direction for the whole swing")
				if i==3: pre=actor_image(a,"hunter",p)
				if p.y==Ink.HUNTER_CONTACT:
					hit=actor_image(a,"hunter",p)
					found_contact=true
				if i==11: out=actor_image(a,"hunter",p)
				saw_recovery=saw_recovery or p.y>=Ink.count("hunter",Ink.ATTACK)-2
			if i in [0,3,5,11,19]: await draw_once(a)
			a._physics_process(STEP)
		ck(frames.size()>=17 and found_contact and saw_recovery and a.painted_player_pose().x==Ink.IDLE,"Single tap spans raise, contact and settled arc at 60 Hz")
		ck(m.visual_attack_at==accepted and draws>=first_draws+5,"Releasing the button does not cancel the animation or add hits")
		ck(pre!=null and hit!=null and out!=null,"Rendered attack reached all three picture phases")
		if pre!=null and hit!=null and out!=null:
			var first:=upper_repaint_ratio(pre,hit)
			var second:=upper_repaint_ratio(hit,out)
			print("Hunter upper-body pixel motion at 60 Hz: %.1f%% to hit, %.1f%% on follow-through"%[first*100.0,second*100.0])
			ck(first>.12 and second>.12,"Upper-body region visibly changes, not just frame number (%.2f to hit, %.2f after)"%[first,second])
		# Fury + held input is an independent, shorter .30-second cadence.
		m.hit_cd=0.
		m.fury=2.
		m.face=face
		finger(a,button,true,1)
		var seen_charge_starts:=1
		var seen_charge_contacts:=0
		var last:float=m.visual_attack_at
		var already:=false
		var fresh_damage:float=mops.hp
		ck(a.painted_player_pose()==Vector2i(Ink.basic_clip("hunter",m.visual_basic_variant),0) and is_equal_approx(m.hit_cd,.30),"Fury starts the full tap animation, retains .30 second cooldown")
		for i in range(45):
			var ink:Vector2i=a.painted_player_pose()
			if m.visual_attack_at!=last:
				ck(absf(m.visual_attack_at-last-.30)<=STEP+.00001 and ink==Vector2i(Ink.basic_clip("hunter",m.visual_basic_variant),0),"Every repeated hit starts a fresh arm arc without slowing cadence")
				last=m.visual_attack_at
				already=false
				seen_charge_starts+=1
			if Ink.is_basic_clip(ink.x) and ink.y==Ink.HUNTER_CONTACT and not already:
				already=true
				seen_charge_contacts+=1
			a._physics_process(STEP)
		finger(a,button,false,1)
		ck(seen_charge_starts>=3 and seen_charge_contacts>=3 and mops.hp<fresh_damage,"Held Fury hit repeats both damage and clearly displayed contact")
	for which in [0,1,2]:
		begin(a,1)
		m.foes.clear()
		var control:String=["attack","fury","mark"][which]
		var clip:int=[Ink.ATTACK,Ink.FROST,Ink.VOLLEY][which]
		tap(a,a.layout.rect_for(control))
		ck(a.painted_player_pose()==Vector2i(clip,0) and m.arrows.is_empty(),"Drow begins distinct pull via touch: "+control)
		var pre_image:=actor_image(a,"archer",a.painted_player_pose())
		for _j in range(6): a._physics_process(STEP)
		ck(a.painted_player_pose()==Vector2i(clip,Ink.BOW_RELEASE) and m.arrows.size()==(3 if which==2 else 1),"Drow release stays in sync at the original six physics steps")
		var ratio:=upper_repaint_ratio(pre_image,actor_image(a,"archer",a.painted_player_pose()))
		ck(ratio>.10,"Drow's painted hands/body visibly move between draw and release: "+control)
		await draw_once(a)
	a.queue_free()
	await process_frame
	print("v10 visible swings: %d checks; %d arena draw calls; %d failures" % [n,draws,failures.size()])
	quit(0 if failures.is_empty() else 1)
