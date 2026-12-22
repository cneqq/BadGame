extends SceneTree
# Select, touch, aim and hold the actual player controls. Read the imported pixels
# sampled by the arena, and verify that the rotation never governs combat.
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
	ck(a.model.state=="combat" and a.model.hero==h and a.model.visual_basic_variant==-1,"Live menu starts a fresh cosmetic sequence")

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
	for y in range(18,134):
		for x in range(24,212):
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
	var button:Rect2=a.layout.rect_for("attack")
	for hero in [0,1]:
		begin(a,hero)
		var clip_order:Array=[Ink.ATTACK,Ink.THRUST,Ink.UPPERCUT] if hero==0 else [Ink.ATTACK,Ink.SNAP,Ink.HIGH_SHOT]
		var sprite:String=m.hero_data().sprite
		for i in clip_order:
			ck(a.tex.has(Ink.key(sprite,i)) and Ink.count(sprite,i)>Ink.HUNTER_CONTACT,"Required processed atlas "+Ink.ACTIONS[i])
		var target:Dictionary=m.foes[0]
		m.foes.assign([target])
		target.hover=0.; target.speed=0.; target.hp=99999.; target.max_hp=99999.
		# This is a fixed aiming dummy, not a moth with a movable warning.
		target.cooldown=100.0
		target.y=Run.FLOOR;target.home_y=Run.FLOOR
		var samples:Dictionary={}
		var initial_draws:=draws
		for i in range(6):
			var face:=1 if i%2==0 else -1
			var expected:int=clip_order[i%3]
			m.p=Vector2(130.,Run.FLOOR)
			m.grounded=true
			var dir_rect:Rect2=a.layout.rect_for("right" if face==1 else "left")
			finger(a,dir_rect,true,1)
			a._physics_process(STEP)
			finger(a,dir_rect,false,1)
			ck(m.face==face,"Movement control changes facing before the next normal attack")
			target.x=m.p.x+face*58.
			target.home=target.x
			var target_hp:float=target.hp
			ck(m.hit_cd<=0.0,"Ordinary cooldown elapsed without synthetic reset")
			m.arrows.clear()
			tap(a,button,2)
			var hit_at:float=m.visual_attack_at
			ck(m.visual_basic_variant==i%3 and a.painted_player_pose()==Vector2i(expected,0),"Accepted tap selects the next variant, wraps after three")
			var delay:=.56 if hero==0 else .57
			ck(is_equal_approx(m.hit_cd,delay),"Old tap cadence retained")
			tap(a,button,2)
			ck(m.visual_basic_variant==i%3 and m.visual_attack_at==hit_at,"Cooldown rejects touch without consuming the next variant")
			if hero==0:
				ck(target.hp<target_hp,"All three Hunter attacks hit in the original accepted tick")
			else:
				ck(target.hp==target_hp and m.arrows.is_empty(),"All three bow draw sequences preserve the existing no-projectile preparation")
			var contact_tick:=5 if hero==0 else 6
			for tick in range(contact_tick): a._physics_process(STEP)
			var pose:Vector2i=a.painted_player_pose()
			ck(pose==Vector2i(expected,Ink.HUNTER_CONTACT) and Ink.facing_for(m,pose)==face,"Every variant reaches contact/release in the accepted facing")
			await draw_once(a)
			if hero==1:
				ck(m.arrows.size()==1 and int(signf(m.arrows[0].vel.x))==face and m.arrows[0].shot_kind=="attack","Bow variants launch the same original projectile on tick 6")
			if i<3 and a.tex.has(Ink.key(sprite,expected)):
				samples[expected]=[actor_image(a,sprite,pose)]
			for _tick in range(4): a._physics_process(STEP)
			if i<3 and samples.has(expected):
				samples[expected].append(actor_image(a,sprite,a.painted_player_pose()))
			if hero==1: ck(target.hp<target_hp,"Bow projectile hit using original displayed and simulated aim")
			for _tick in range(26): a._physics_process(STEP)
			if i==1:
				var previous:int=m.visual_basic_variant
				tap(a,a.layout.rect_for("fury"),4)
				var ability:Vector2i=a.painted_player_pose()
				ck(ability.x==(Ink.FURY if hero==0 else Ink.FROST),"Accepted skill kept its own separate, unchanged visual")
				ck(m.visual_basic_variant==previous,"Accepted skill did not consume a basic-attack variant")
				for _tick in range(30): a._physics_process(STEP)
				m.fury=0.0 # The remaining test explicitly checks ordinary .56s taps.
		for i in range(clip_order.size()):
			for j in range(i+1,clip_order.size()):
				if not samples.has(clip_order[i]) or not samples.has(clip_order[j]): continue
				var left:Array=samples[clip_order[i]]
				var right:Array=samples[clip_order[j]]
				var max_ratio:=maxf(upper_repaint_ratio(left[0],right[0]),upper_repaint_ratio(left[1],right[1]))
				print("%s %s/%s upper-body change: %.1f%%"%[sprite,Ink.ACTIONS[clip_order[i]],Ink.ACTIONS[clip_order[j]],max_ratio*100.])
				ck(max_ratio>.08,"Variant atlas poses visibly differ for "+sprite)
		# Held touch follows the same sequence, without skipping any index.
		m.foes.clear()
		m.fury=0.0
		finger(a,button,true,3)
		var starts:=[m.visual_basic_variant]
		var prev:float=m.visual_attack_at
		for _tick in range(75):
			a._physics_process(STEP)
			if m.visual_attack_at!=prev:
				ck(absf(m.visual_attack_at-prev-(.56 if hero==0 else .57))<=STEP+.00001,"Existing held-attack cadence unchanged")
				starts.append(m.visual_basic_variant)
				prev=m.visual_attack_at
		finger(a,button,false,3)
		ck(starts==[0,1,2],"Held touch cycles over exactly the same three accepted attacks")
		m.stage=1
		m.enter_stage()
		ck(m.visual_basic_variant==2,"Level transition keeps cosmetic sequence index")
		m.foes.clear()
		for _tick in range(37): a._physics_process(STEP)
		tap(a,button,2)
		ck(m.visual_basic_variant==0,"Next same-run attack still wraps after three")
		begin(a,hero)
		tap(a,button,2)
		ck(m.visual_basic_variant==0 and a.painted_player_pose()==Vector2i(Ink.ATTACK,0),"A new run starts back on original basic clip")
		ck(draws>=initial_draws+6,"Actual arena drew each chosen motion in both directions")
	a.queue_free()
	await process_frame
	print("v11 basic variants: %d checks; %d arena draw calls; %d failures" % [n,draws,failures.size()])
	quit(0 if failures.is_empty() else 1)
