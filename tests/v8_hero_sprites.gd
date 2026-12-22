extends SceneTree
# Run through the actual menu and touch actions. No changes to persisted unlocks/saves.
const Ink := preload("res://game/illustrated_heroes.gd")
const Run := preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var n:=0
var failures:=PackedStringArray()
var draws:=0

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	n+=1
	if not ok:
		failures.append(what)
		push_error(what)

func finger(arena,rect:Rect2,down:bool,id:int=0)->void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=arena.get_global_transform_with_canvas()*(rect.get_center())
	event.pressed=down
	arena._input(event)

func tap(arena,r:Rect2,id:int=0)->void:
	finger(arena,r,true,id)
	finger(arena,r,false,id)

func begin(a,h:int)->void:
	a.menu()
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[h])
	tap(a,a.GUIDEBACK)
	ck(a.model.state=="combat" and a.model.hero==h,"Enter live combat through hero and loadout screens")

func draw_step(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	a.draw.connect(func(): draws+=1)
	await draw_step(a)
	for s in ["hunter","archer"]:
		for action in range(3):
			var k:=Ink.key(s,action)
			ck(a.tex.has(k),"Loaded actual illustration atlas "+k)
			if not a.tex.has(k): continue
			var atlas:CanvasTexture=a.tex[k]
			ck(atlas.diffuse_texture!=null and atlas.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,"Filtered diffuse texture: "+k)
			if action!=Ink.IDLE: ck(Ink.count(s,action)>=16,"At least 16 action phases: "+k)
			var regions:Dictionary={}
			for i in range(Ink.count(s,action)):
				var rect:=Ink.source(s,Vector2i(action,i))
				regions[rect.position]=true
				ck(Rect2(Vector2.ZERO,atlas.diffuse_texture.get_size()).encloses(rect),"Frame bounds "+k+str(i))
			ck(regions.size()==Ink.count(s,action),"Unique atlas cells "+k)
		ck(not a.tex.has(s+"_body") and not a.tex.has(s+"_legs"),"No duplicate upload of legacy layers "+s)
		var dest:=Ink.destination(s,81.0)
		ck((dest.position+dest.size*Vector2(Ink.PIVOTS[s])/512.0).length()<.001,"World foot pivot exact; also exact when mirrored")
		ck(is_equal_approx(dest.size.x,dest.size.y),"Character proportions not stretched")
	# The new drawings do not bypass the existing campaign requirement.
	a.hero_unlocks.archer_unlocked=false
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[1])
	ck(a.model.state!="combat" and a.overlay=="heroes","Drow remains locked on first run")
	a.hero_unlocks.archer_unlocked=true # Isolate Drow illustrations, full unlock is tested in v5_ice_flow.
	var m=a.model
	for hero in [0,1]:
		begin(a,hero)
		var s:String=m.hero_data().sprite
		m.foes.clear()
		ck(a.painted_player_pose().x==Ink.IDLE,"Idle after spawn: "+s)
		finger(a,a.layout.rect_for("right"),true,1)
		var run_frames:Dictionary={}
		for i in range(45):
			a._physics_process(STEP)
			var p:Vector2i=a.painted_player_pose()
			if p.x==Ink.RUN: run_frames[p.y]=true
		ck(run_frames.size()>=12 and m.p.x>200.0,"Actual forward motion plays distinct run phases "+s)
		finger(a,a.layout.rect_for("right"),false,1)
		a._physics_process(STEP)
		await draw_step(a)
		if hero==0:
			# Put an unmodified hit-target template inside the established melee volume.
			var e:Dictionary
			m.enter_stage()
			e=m.foes[0]
			m.foes.assign([e])
			e.x=m.p.x+30.0; e.y=m.p.y; e.hover=0.; e.hp=5000.; e.max_hp=5000.
			var h:float=e.hp
			finger(a,a.layout.rect_for("attack"),true,2)
			ck(e.hp<h and a.painted_player_pose()==Vector2i(Ink.ATTACK,0),"Hunter damage still occurs immediately as the full swing begins")
			var seen:Dictionary={}
			var saw_telegraph:=false
			for i in range(32):
				var q:Vector2i=a.painted_player_pose()
				if q.x==Ink.ATTACK:
					seen[q.y]=true
					saw_telegraph=saw_telegraph or q.y<Ink.HUNTER_CONTACT
				a._physics_process(STEP)
			ck(seen.size()>=16 and saw_telegraph,"Held Hunter strike shows initial swing, contact and follow-through")
			finger(a,a.layout.rect_for("attack"),false,2)
			ck(a.painted_player_pose().x!=Ink.ATTACK,"Releasing hold clears the next strike")
		else:
			var px:float=m.p.x
			finger(a,a.layout.rect_for("right"),true,1)
			tap(a,a.layout.rect_for("attack"),2)
			ck(a.painted_player_pose()==Vector2i(Ink.ATTACK,0) and m.arrows.is_empty(),"Ground Drow enters draw, no projectile on touch")
			var seen:Dictionary={}
			for i in range(5):
				a._physics_process(STEP)
				var q:Vector2i=a.painted_player_pose()
				if q.x==Ink.ATTACK: seen[q.y]=true
				ck(q.y<Ink.BOW_RELEASE and m.arrows.is_empty() and is_equal_approx(m.p.x,px),"Drawing pose waits on an actual pending shot")
			a._physics_process(STEP)
			ck(m.arrows.size()==1 and a.painted_player_pose()==Vector2i(Ink.ATTACK,Ink.BOW_RELEASE),"Projectile created on exact release pose")
			for i in range(25):
				var q:Vector2i=a.painted_player_pose()
				if q.x==Ink.ATTACK: seen[q.y]=true
				a._physics_process(STEP)
			ck(seen.size()>=12 and m.p.x>px+10 and a.painted_player_pose().x==Ink.RUN,"Run resumes after planted shot; multiple recovery poses are visible")
			finger(a,a.layout.rect_for("right"),false,1)
			m.jump()
			ck(a.painted_player_pose().x==Ink.RUN,"In-air art comes from same new figure")
			var arrows:int=m.arrows.size()
			m.ability(1)
			ck(m.arrows.size()==arrows+3 and a.painted_player_pose()==Vector2i(Ink.bow_clip("volley"),Ink.BOW_RELEASE),"Airborne volley releases immediately without false windup")
			# Shoot right and press left during the plant. The bow never visibly releases
			# left; the first real left step is the left-running pose, and stopping then
			# cannot replay a remaining tail of the old right-shot recovery.
			begin(a,1)
			m.foes.clear()
			m.face=1
			tap(a,a.layout.rect_for("attack"),2)
			finger(a,a.layout.rect_for("left"),true,1)
			for i in range(10):
				a._physics_process(STEP)
				var pose:Vector2i=a.painted_player_pose()
				ck(pose.x==Ink.ATTACK and Ink.facing_for(m,pose)==1,"Bow holds original direction through planted shot")
			a._physics_process(STEP)
			ck(m.v.x<0. and a.painted_player_pose().x==Ink.RUN and Ink.facing_for(m,a.painted_player_pose())==-1,"Reverse input starts a left run, not a reversed bow release")
			finger(a,a.layout.rect_for("left"),false,1)
			a._physics_process(STEP)
			ck(a.painted_player_pose().x==Ink.IDLE and m.elapsed-m.visual_attack_at<m.visual_attack_duration,"Stopping cannot re-enter old shot")
		await draw_step(a)
	var boss={"wind":.7,"windup":.7,"boss_cast_timer":0.0,"x":100.0,"y":500.0,"facing":1,"motion_vx":0.0}
	ck(Ink.boss_pose(boss,2.0)==Vector2i(Ink.ATTACK,0),"Boss starts drawn bow sequence")
	boss.wind=0.;boss.boss_cast_timer=.34
	ck(Ink.boss_pose(boss,2.7)==Vector2i(Ink.ATTACK,Ink.BOW_RELEASE),"Boss uses same new release artwork")
	ck(draws>=2,"Entry scene processed multiple draw callbacks")
	a.queue_free()
	await process_frame
	print("v8 hero sprites: %d checks; %d draw callbacks; %d failures" % [n,draws,failures.size()])
	quit(0 if failures.is_empty() else 1)
