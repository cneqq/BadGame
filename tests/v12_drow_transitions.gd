extends SceneTree
# Exercise the exact renderer entry point and include whole imported source frames
# at the same touch/gameplay timestamps; character anatomy is never layer-mixed.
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

func begin(a)->void:
	a.menu()
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[1])
	tap(a,a.GUIDEBACK)
	ck(a.model.state=="combat" and a.model.hero==1,"Actual game startup selected Drow through touch")

func draw_once(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func actor_image(art:Dictionary,pose:Vector2i)->Image:
	return art[pose.x].get_region(Rect2i(Ink.source("archer",pose)))

# Above-knee silhouette delta; excludes color shading and quiver texture.
func delta_silhouette(one:Image,two:Image) -> float:
	var area:=0
	var different:=0
	for y in range(16,144,2):
		for x in range(8,212,2):
			var a:=one.get_pixel(x,y).a>=.5
			var b:=two.get_pixel(x,y).a>=.5
			if a or b: area+=1
			if a!=b: different+=1
	return float(different)/maxi(1,area)

func verify_atlas(a,art:Dictionary,clip:int)->void:
	var atlas:CanvasTexture=a.tex[Ink.key("archer",clip)]
	var texture:=atlas.diffuse_texture.get_image()
	art[clip]=texture
	for i in range(Ink.count("archer",clip)):
		var p:=Vector2i(clip,i)
		var src:=Rect2i(Ink.source("archer",p))
		ck(Rect2i(Vector2i.ZERO,texture.get_size()).encloses(src),"Atlas lookup in bounds "+Ink.ACTIONS[clip]+"/"+str(i))
		var tile:=actor_image(art,p)
		var has_alpha_in_padding:=false
		for x in range(src.position.x-1,src.end.x+1):
			has_alpha_in_padding=has_alpha_in_padding or texture.get_pixel(x,src.position.y-1).a>.01 or texture.get_pixel(x,src.end.y).a>.01
		for y in range(src.position.y-1,src.end.y+1):
			has_alpha_in_padding=has_alpha_in_padding or texture.get_pixel(src.position.x-1,y).a>.01 or texture.get_pixel(src.end.x,y).a>.01
		ck(not has_alpha_in_padding,"No blue/black clipping triangles from adjacent atlas cell")
		var box:=tile.get_used_rect()
		ck(box.position.y>=1 and box.end.y<tile.get_height()-3,"Transparent room above hood and below soles")

func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	a.draw.connect(func(): draws+=1)
	a.hero_unlocks.archer_unlocked=true
	await draw_once(a)
	var art:Dictionary={}
	for k in [Ink.IDLE,Ink.RUN,Ink.ATTACK,Ink.SNAP,Ink.HIGH_SHOT]: verify_atlas(a,art,k)
	var idle:=actor_image(art,Vector2i(Ink.IDLE,0))
	for normal_shot in [Ink.ATTACK,Ink.SNAP,Ink.HIGH_SHOT]:
		var final_pose:=Vector2i(normal_shot,Ink.count("archer",normal_shot)-1)
		ck(delta_silhouette(idle,actor_image(art,Vector2i(normal_shot,0)))<=.02,"Draw starts at matching idle silhouette")
		ck(delta_silhouette(idle,actor_image(art,final_pose))<=.02,"Recovery ends at matching idle silhouette")
	begin(a)
	var m=a.model
	m.foes.clear()
	var attack_button:Rect2=a.layout.rect_for("attack")
	var right:Rect2=a.layout.rect_for("right")
	var left:Rect2=a.layout.rect_for("left")
	for variant in [0,1,2]:
		m.p=Vector2(130.,Run.FLOOR)
		m.grounded=true
		m.face=1
		m.arrows.clear()
		var mode:int=[Ink.ATTACK,Ink.SNAP,Ink.HIGH_SHOT][variant]
		# Enter from a real run phase, not the preselected zero phase.
		finger(a,right,true,1)
		for _tick in range(8): a._physics_process(STEP)
		var old:Vector2i=a.painted_player_pose()
		ck(old.x==Ink.RUN and m.grounded,"Genuinely running when touch begins the bow draw")
		var old_img:=actor_image(art,old)
		var at:Vector2=m.p
		tap(a,attack_button,2)
		if variant==1:
			finger(a,right,false,1)
			finger(a,left,true,1)
		ck(m.visual_basic_variant==variant and a.painted_player_pose()==Vector2i(mode,0),"Only accepted normal touch advances to next whole atlas")
		var seen:=PackedInt32Array()
		var last_img:=old_img
		var draw_peak:=0.
		var opening:=0.
		for tick in range(7):
			var pose:Vector2i=a.painted_player_pose()
			seen.append(pose.y)
			var frame:=actor_image(art,pose)
			var gap:=delta_silhouette(last_img,frame)
			if tick==0: opening=gap
			else: draw_peak=maxf(draw_peak,gap)
			last_img=frame
			ck(pose.x==mode and Ink.facing_for(m,pose)==1 and m.p==at,"During actual plant the same complete pose stays at the same foot position and shot direction")
			if tick<6:
				ck(m.arrows.is_empty() and pose.y<Ink.BOW_RELEASE,"Draw frames have no early projectile")
			else:
				ck(pose.y==Ink.BOW_RELEASE and m.arrows.size()==1 and m.arrows[0].vel.x>0.0,"Actual first visible release and simulated arrow both on tick 6")
			if tick in [0,4,6]: await draw_once(a)
			a._physics_process(STEP)
		ck(seen==PackedInt32Array([0,1,2,4,5,7,8]),"Full whole-pose draw order contains the expected 60 Hz samples")
		print("%s opening %.1f%% / peak next pose %.1f%% at 60 Hz"%[Ink.ACTIONS[mode],opening*100.,draw_peak*100.])
		var entered_run:=false
		var return_delta:=0.
		var back:=false
		for i in range(15):
			var now:Vector2i=a.painted_player_pose()
			var frame:=actor_image(art,now)
			if now.x==Ink.RUN:
				if not entered_run:
					return_delta=delta_silhouette(last_img,frame)
					ck(Ink.facing_for(m,now)==(-1 if variant==1 else 1),"Resume follows actual movement orientation, not last bow pose")
				entered_run=true
			elif entered_run: back=true
			last_img=frame
			if i in [3,5,9]: await draw_once(a)
			a._physics_process(STEP)
		ck(entered_run and not back,"Leaving the shot cannot resurrect a differently facing bow pose")
		print("%s recovery-to-run %.1f%% above-knee alpha change"%[Ink.ACTIONS[mode],return_delta*100.])
		finger(a,left if variant==1 else right,false,1)
		for _tick in range(31): a._physics_process(STEP)
	tap(a,a.layout.rect_for("jump"),1)
	ck(not m.grounded,"Jump uses the actual touch control")
	m.arrows.clear()
	tap(a,attack_button,2)
	var airborne:Vector2i=a.painted_player_pose()
	ck(airborne==Vector2i(Ink.ATTACK,Ink.BOW_RELEASE) and m.arrows.size()==1,"Airborne wraps to original atlas and still releases immediately")
	ck(m.archer_plant<=0.0 and m.archer_release<=0.0,"Airborne rendering does not invent a planted delay")
	await draw_once(a)
	ck(draws>=18,"Verified the runtime renderer across all three shots and in-air release")
	a.queue_free()
	await process_frame
	print("v12 Drow transitions: %d checks; %d arena draw calls; %d failures" % [n,draws,failures.size()])
	quit(0 if failures.is_empty() else 1)
