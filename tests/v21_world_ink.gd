extends SceneTree
# Exercise both real gameplay hooks through the live Arena, checking the visual
# rig against the unscaled combat coordinates (including actively reeling).
const DT:=1.0/120.0
const WorldInk=preload("res://game/world_ink.gd")
const Night=preload("res://game/night_butcher.gd")
const NightPaint=preload("res://game/night_painter.gd")
const PlayerPaint=preload("res://game/butcher_player_ink.gd")
var bad:=0
var checks:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		bad+=1
		if bad<6: push_error(msg)

func _initialize()->void: call_deferred("exercise")

func exercise()->void:
	var arena=load("res://game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.set_physics_process(false)
	arena.soundscape.set_muted(true)
	var m=arena.model
	check(is_equal_approx(WorldInk.height(81),76.14),"Six percent smaller world body")
	for side:int in [-1,1]:
		m.start(2,133)
		var foe:Dictionary=m.foes[0]
		m.foes.assign([foe])
		m.combat_solids.clear()
		m.rocks().clear()
		m.scaffolds().clear()
		m.face=side
		# Preserve a genuinely flat gameplay line after adding the ravine.
		m.p.x=1300.
		arena.cam=900.
		foe.x=m.p.x+180.0*side
		foe.home=foe.x
		foe.y=m.p.y
		foe.home_y=foe.y
		foe.hp=9000.
		foe.speed=0.
		foe.hover=0.
		m.ability(0)
		var phases:Dictionary={}
		for i in 200:
			m.advance(DT,0,false)
			var b:Dictionary=m.butcher_chain
			if b.is_empty(): continue
			var h:Vector2=m.butcher_hook_hand()
			var unpainted:Vector2=b.pos
			var pair:=PlayerPaint.chain_points(arena,b)
			var camera:=Vector2(arena.cam,0)
			check(pair[0].is_equal_approx(m.p+(h-Vector2(m.p))*.94-camera),"Hero hook comes from animated painted palm")
			if b.phase=="out" and h.distance_to(b.pos)>28.: check(pair[1].is_equal_approx(unpainted-camera),"Free hook keeps its physical trajectory")
			if b.phase=="reel":
				var feet:Vector2=arena.foe_ink_feet(foe)
				check(pair[1].is_equal_approx(feet+(unpainted-feet)*.94-camera),"Reeled enemy keeps the painted hook on its torso")
			check(b.pos==unpainted,"Drawing never mutates simulation")
			if not phases.has(b.phase):
				arena.queue_redraw()
				await process_frame
				await process_frame
			phases[b.phase]=true
		check(phases.has("out") and phases.has("reel"),"Real character hook exercised both phases, facing "+str(side))
	for hero in 3:
		m.start(hero,73)
		m.stage=3
		m.enter_stage()
		var boss:Dictionary=m.foes[-1]
		m.foes.assign([boss])
		m.p=Vector2(float(boss.x)-264.0,boss.y)
		m.grounded=true
		m.hp=m.max_hp
		boss.cooldown=0.0
		arena.cam=m.p.x-405.
		var stages:Dictionary={}
		for i in 220:
			m.advance(DT,0,false)
			if m.bolts.is_empty(): continue
			var b:Dictionary=m.bolts[0]
			var origin:Vector2=arena.foe_ink_feet(boss)
			var h:=Night.hook_hand(m,boss,boss.hook_frame)
			var camera:=Vector2(arena.cam,0)
			var pair:=NightPaint.chain_points(arena,b)
			check(pair[0].is_equal_approx(origin+(h-origin)*.94-camera),"Boss hook follows visible palm")
			if b.phase=="out" and h.distance_to(b.pos)>28.: check(pair[1].is_equal_approx(Vector2(b.pos)-camera),"Free enemy hook keeps gameplay path")
			if b.phase=="reel": check(pair[1].is_equal_approx(m.p+(Vector2(b.pos)-Vector2(m.p))*.94*arena.player_pose_deform()-camera),"Catch on scaled hero torso")
			if not stages.has(b.phase):
				arena.queue_redraw()
				await process_frame
				await process_frame
			stages[b.phase]=true
		check(stages.has("out") and stages.has("reel"),"Night boss cast against hero "+str(hero))
	arena.queue_free()
	await process_frame
	print("v21 world actors / both hook rigs: %d checks, %d failures." %[checks,bad])
	quit(1 if bad else 0)
