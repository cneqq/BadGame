extends SceneTree
# Hit through attack(), resolve through advance(); no rendered frame or real-time waits.
const Run = preload("res://game/run_model.gd")
const STEP := 1.0/60.0
var failures := PackedStringArray()
var checks := 0

func check(ok:bool, what:String) -> void:
	checks+=1
	if not ok:
		failures.append(what)
		push_error(what)

func soak(hero:int) -> void:
	var r=Run.new()
	r.start(hero,27)
	r.mana=15.0
	r.foes.clear()
	for i in range(600): r.advance(STEP,0.0,false)
	var expected:float=28.5 if hero==0 else 27.0
	check(is_equal_approx(r.mana,expected),"10 s of live regen hero=%d: %s"%[hero,r.mana])
	check(r.max_hp==(620.0 if hero==0 else 520.0),"Hero max HP")
	r.mana=r.max_mana-.01
	r.advance(STEP,0.0,false)
	check(r.mana==r.max_mana,"Regen clamps to mana cap")

func victim(r):
	# A ground target within reach, with neither walls nor other damage sources.
	var e:Dictionary=r.foes[1]
	r.foes.assign([e])
	e.x=180.0
	e.home=e.x
	e.y=Run.FLOOR
	e.home_y=e.y
	e.hp=1.0
	e.hover=0.0
	return e

func healing(hero:int, damage_taken:float) -> void:
	var r=Run.new()
	r.start(hero,27)
	var e=victim(r)
	r.hp-=damage_taken
	var start_hp:float=r.hp
	r.attack()
	var ticks:=0
	while r.kills==0 and ticks<80:
		r.advance(STEP,0.0,false)
		ticks+=1
	var healed:float=r.hp-start_hp
	var expected:float=minf(damage_taken,r.hp_regen()*ticks*STEP+r.max_hp*(.08 if hero==0 else .058))
	check(e.hp==0 and r.kills==1 and is_equal_approx(healed,expected),"Real hit heals once, hero %s: %.3f (want %.3f)"%[hero,healed,expected])
	var heal_count:=0
	for effect in r.effects:
		if effect.kind=="heal": heal_count+=1
	check(heal_count==(1 if hero==0 and damage_taken>=1.0 else 0),"Hunter shows only effective recovery")
	var settled:float=r.hp
	r.harm(e,999)
	r.advance(0.0,0.0,false)
	check(r.hp==settled and r.kills==1,"Repeat damage/tick cannot grant second heal")
	r.start(hero,27)
	e=victim(r)
	r.hp=111.0
	e.hp=0.0 # No player attack (e.g. environmental death)
	r.advance(0.0,0.0,false)
	check(r.hp==111.0,"Unattributed removal is not a kill heal")

func body_geometry() -> void:
	var r=Run.new()
	r.start(0,27)
	r.stage=2
	r.enter_stage()
	for e in r.foes:
		var factor:float=1.0 if e.is_boss else .92
		var point:Vector2=r.foe_center(e)
		var data:Dictionary={}
		for d in Run.STATS.NEUTRALS:
			if d.sprite==e.sprite: data=d;break
		check(is_equal_approx(e.h,float(data.h)*factor),"Rendered enemy height scales about feet")
		check(absf(e.y-r.foe_hover(e)-point.y-35.0*factor)<.001,"Target point follows body scaling")
	# Test actual arrow collision with stationary targets at either side of the new radius.
	for offset:float in [22.,24.]:
		r.start(1,27)
		var e=victim(r)
		e.hp=100.0
		var pos:Vector2=r.foe_center(e)-Vector2(7.0,offset)
		r.arrows.append({"pos":pos,"vel":Vector2(670,0),"damage":7.,"chill":0.0,"root_seconds":0.0,"homing":false,"launch_heading":0.0,"life":1.0})
		r.advance(STEP,0.0,false)
		check(e.hp==(93. if offset<23.0 else 100.0),"Arrow matches new 23px hurt radius, offset %d"%int(offset))

func _initialize() -> void:
	for hero in [0,1]:
		soak(hero)
		healing(hero,200.0)
		healing(hero,4.0)
	body_geometry()
	print("BADGAME v16 balance: %d checks, %s" % [checks,failures])
	quit(0 if failures.is_empty() else 1)
