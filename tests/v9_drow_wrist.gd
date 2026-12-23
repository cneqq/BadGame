extends SceneTree
# Confirm that the corrected full-frame Drow atlas follows the real boss and player
# aim, projectile and recovery events, rather than a detached sprite-layer preview.
const Ink := preload("res://game/illustrated_heroes.gd")
const Run := preload("res://game/run_model.gd")
const STEP:=1.0/60.
var checks:=0
var failures:=PackedStringArray()
var draws:=0

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	checks+=1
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

func draw_once(a)->void:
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
	await draw_once(a)
	var m=a.model
	a.hero_unlocks.archer_unlocked=true # Keep test isolated from the independently tested unlock.
	for face: int in [1,-1]:
		a.menu()
		tap(a,a.home_art.action_rect(0))
		tap(a,a.HERO_PICK[1])
		tap(a,a.GUIDEBACK)
		ck(m.state=="combat" and m.hero==1,"Touch entered the actual Drow combat scene")
		m.foes.clear()
		m.p=Vector2(103.0,Run.FLOOR)
		m.face=face
		var draw_count:=draws
		var prior_y:=-1
		tap(a,a.hud_control_rect("attack"),1)
		for tick in range(7):
			var pose:Vector2i=a.painted_player_pose()
			ck(pose.x==Ink.ATTACK and (pose.y>=prior_y and pose.y-prior_y<=2),"Attack draw progresses smoothly through atlas indices")
			prior_y=pose.y
			ck(Ink.facing_for(m,pose)==face,"Attack art faces the accepted direction")
			if tick<6:
				ck(m.arrows.is_empty() and pose.y<Ink.BOW_RELEASE,"Draw frames show no early projectile")
			else:
				ck(m.arrows.size()==1 and int(signf(m.arrows[0].vel.x))==face and pose.y==Ink.BOW_RELEASE,"Wrist-release frame 08 matches live arrow in both orientations")
			await draw_once(a)
			a._physics_process(STEP)
		ck(draws>=draw_count+7,"Every checked gameplay phase produced a real arena redraw")
		for _tick in range(27): a._physics_process(STEP)
		ck(a.painted_player_pose().x==Ink.IDLE,"Stationary shot returns to original stance")

	m.start(0,27)
	m.stage=2
	m.enter_stage()
	m.world.crossing(2).broken=0
	m._refresh_combat_geometry()
	ck(m.stage==2 and m.foes.size()==9 and m.foes[-1].is_boss,"Real ice boss loaded")
	var boss:Dictionary=m.foes[-1]
	m.foes.assign([boss])
	var last_cast:=0
	var aimed_shots:=0
	var volleys:=0
	var gusts:=0
	var left_shots:=0
	var right_shots:=0
	var draw_ticks:=0
	# Keep the fixture on the unobstructed spawn pad to exercise the real logic.
	var court:float=m.world.crossing(2).left+300.0
	boss.x=court;boss.home=court;boss.y=m.floor_y_at(court);boss.home_y=boss.y
	boss.speed=0.0 # Keep the fixture on the spawn pad while still exercising live AI.
	m.p=Vector2(court-113.0,boss.y)
	m.grounded=true
	var start_draws:=draws
	for tick in range(650):
		a._physics_process(STEP)
		var pose:=Ink.boss_pose(boss,m.elapsed)
		if boss.wind>0.0:
			ck(pose.x==Ink.bow_clip(str(boss.boss_mode)) and pose.y<Ink.BOW_RELEASE,"Real boss windup uses the corrected draw frames")
			draw_ticks+=1
			if draw_ticks % 20 == 1: await draw_once(a)
		if int(boss.boss_cast_count)>last_cast:
			last_cast=boss.boss_cast_count
			var volley:bool=boss.boss_cast=="volley"
			var gust:bool=boss.boss_cast=="gust"
			ck(pose==Vector2i(Ink.bow_clip(str(boss.boss_cast)),Ink.BOW_RELEASE),"Real boss releases on the corrected wrist frame")
			var arrow_count:=0
			for b in m.bolts:
				if gust:
					if b.kind!="gust" or float(b.life)<.73: continue
				elif b.kind!="ice_boss" or float(b.life)<1.27: continue
				arrow_count+=1
				ck(int(signf(b.vel.x))==boss.aim,"Each new bolt follows aim, no flipped arm/shot")
			ck(arrow_count==(3 if volley else 1),"Boss release: expected %d fresh bolts, saw %d on cast %d at x=%s" % [3 if volley else 1,arrow_count,last_cast,boss.x])
			await draw_once(a)
			if volley: volleys+=1
			elif gust: gusts+=1
			else: aimed_shots+=1
			if boss.aim<0: left_shots+=1
			else: right_shots+=1
			if aimed_shots>=2 and volleys>=1 and gusts>=1: break
			m.p.x=court-115.0 if last_cast%2==0 else court+72.0
	ck(left_shots>0 and right_shots>0 and aimed_shots>=2 and volleys>=1 and gusts>=1,"Ice boss completed live aimed, gust and volley attacks left and right")
	ck(draws>=start_draws+6,"Boss windup and wrist release were drawn by the game")
	a.queue_free()
	await process_frame
	print("v9 Drow wrist: %d checks; %d arena draw calls; %d failures" % [checks,draws,failures.size()])
	quit(0 if failures.is_empty() else 1)
