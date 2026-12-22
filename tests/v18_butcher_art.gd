extends SceneTree
# Confirm imported art + touches in the normal arena, not an isolated preview.
const Ink:=preload("res://game/butcher_player_ink.gd")
const STEP:=1.0/120.0
var checks:=0
var bad:=0

func _initialize()->void: call_deferred("go")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)
func tap(a,r:Rect2,i:int=1)->void:
	for down:bool in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=i
		e.position=a.get_global_transform_with_canvas()*r.get_center()
		e.pressed=down
		a._input(e)
func snapshot(a,tag:String)->void:
	a.queue_redraw()
	await process_frame
	await process_frame
	if OS.get_environment("BADGAME_POSE_OUTPUT")!="":
		var im:Image=root.get_texture().get_image()
		if im:
			var err:=im.save_png(OS.get_environment("BADGAME_POSE_OUTPUT").path_join("butcher-"+tag+".png"))
			check(err==OK,"saved rendered output")
func go()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	var m=a.model
	await snapshot(a,"menu")
	var tex:CanvasTexture=a.tex[Ink.KEY]
	var pixels:Image=tex.diffuse_texture.get_image()
	check(pixels!=null and pixels.get_size()==Vector2i(1696,1536),"Expected trimmed hero atlas")
	var regions:Dictionary={}
	for k in Ink.FRAMES.size():
		for i in Ink.FRAMES[k]:
			var r:=Rect2i(Ink.region(Vector2i(k,i)))
			check(not regions.has(r),"Frame grids may not overlap")
			regions[r]=true
			var data:=pixels.get_region(r)
			var box:=data.get_used_rect()
			check(box.has_area() and box.position.x>0 and box.position.y>0 and box.end.x<r.size.x and box.end.y<r.size.y,"Frame art not clipped by cell")
			var foot:float=Ink.destination(81).position.y+float(box.end.y)*Ink.destination(81).size.y/r.size.y
			if k in [Ink.IDLE,Ink.RUN,Ink.ATTACK,Ink.HOOK]:
				check(absf(foot)<2.1,"Pose foot shifts relative to fixed ground anchor")
	check(regions.size()==62,"Exactly 62 cells")
	var d:=Ink.destination(81)
	check((d.position+(Ink.PIVOT-Ink.CROP)*81/339).length()<.001,"Pivot fixed at the actual feet")
	a.hero_unlocks.butcher_unlocked=true
	a.menu()
	tap(a,a.home_art.action_rect(0))
	await snapshot(a,"picker")
	tap(a,a.HERO_PICK[2])
	tap(a,a.GUIDEBACK)
	check(m.state=="combat" and m.hero==2,"Selected playable Butcher")
	await snapshot(a,"idle")
	check(a.painted_player_pose().x==Ink.IDLE,"Idle painter selected")
	var foe:Dictionary=m.foes[0]
	m.foes.assign([foe])
	m.p.x=500.0
	m.combat_solids.clear()
	m.rocks().clear()
	m.scaffolds().clear()
	m.face=1
	foe.x=m.p.x+180.0
	foe.home=foe.x
	foe.y=m.p.y
	foe.home_y=foe.y
	foe.hp=9000.0
	foe.max_hp=foe.hp
	foe.speed=0.0
	foe.hover=0.0
	a.cam=m.p.x-410.
	tap(a,a.layout.rect_for("attack"))
	var saw4:=false
	for _i in range(47):
		var pose:Vector2i=a.painted_player_pose()
		if pose==Vector2i(Ink.ATTACK,4): saw4=true
		m.advance(STEP,0,false)
	check(saw4,"Basic-contact atlas frame reached from attack button")
	tap(a,a.layout.rect_for("fury"))
	var saw_out:=false
	var saw_reel:=false
	var saw_back:=false
	var released:=false
	var captured:=false
	for _i in range(220):
		var pose:Vector2i=a.painted_player_pose()
		if not m.butcher_chain.is_empty():
			check(pose.x==Ink.HOOK and pose.y>=6 and pose.y<=12,"Empty hand while detached hook is visible")
			released=true
			var phase:String=m.butcher_chain.phase
			saw_out=saw_out or phase=="out"
			saw_reel=saw_reel or phase=="reel"
			var hand:Vector2=m.butcher_hook_hand()
			check(hand.distance_to(m.p)<60.0,"Chain socket follows hand relative to gameplay feet")
			if phase=="reel" and not captured:
				await snapshot(a,"reel")
				captured=true
		elif pose==Vector2i(Ink.HOOK,13) and released: saw_back=true
		m.advance(STEP,0,false)
	check(saw_out and saw_reel and saw_back,"Normal game releases, reels, restores held hook frame13")
	var run_frames:Dictionary={}
	for _i in range(120):
		# Run away from the reeled-in target; it physically blocks forward movement.
		a.held[8]="left"
		a._physics_process(STEP)
		var pose:Vector2i=a.painted_player_pose()
		if pose.x==Ink.RUN: run_frames[pose.y]=true
	a.held.clear()
	check(run_frames.size()==16,"All 16 running frames through movement")
	m.jump()
	var airframes:Dictionary={}
	for _i in range(160):
		a._physics_process(STEP)
		var pose:Vector2i=a.painted_player_pose()
		if pose.x==Ink.JUMP: airframes[pose.y]=true
	check(airframes.size()==12,"All 12 jumping/landing frames through jump")
	print("Playable Butcher sprite tests: %d checks, %d failures." % [checks,bad])
	a.queue_free()
	await process_frame
	quit(1 if bad else 0)
