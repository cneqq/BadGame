extends SceneTree
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60
var issues:Array[String]=[]

func check(condition:bool,what:String)->void:
	if not condition: issues.append(what);push_error(what)

func tick(r,n:int)->void:
	for i in range(n): r.advance(STEP,0.0,false)

func plain_fixture(r,seed_value:int=44)->void:
	r.start(1,seed_value)
	r.loot.objects.clear() # This fixture compares foe visibility, not breakable interception.
	for x in range(160,floori(r.width()-350),9):
		var origin:=Vector2(x,Run.FLOOR-39)
		if r.clear_line(origin-Vector2(122,0),origin+Vector2(285,0)) and r.clear_line(origin,origin+Vector2(-115,-130)):
			r.p=Vector2(x,Run.FLOOR)
			return
	check(false,"Generated map has a visible clear corridor")

func foe(r,idx:int,offset:Vector2):
	var e:Dictionary=r.foes[idx].duplicate()
	e.x=r.p.x+offset.x
	e.y=r.p.y+offset.y
	e.home=e.x
	e.home_y=e.y
	e.hover=0.0
	e.hp=1000.0
	e.max_hp=1000.0
	e.wind=98
	return e

func _initialize():
	var r=Run.new()
	plain_fixture(r)
	var forward=foe(r,0,Vector2(225,0))
	var rear=foe(r,1,Vector2(-72,0))
	r.foes.assign([forward,rear])
	check(r.face==1 and r.clear_line(r.p-Vector2(0,39),r.foe_center(rear)) and r.clear_line(r.p-Vector2(0,39),r.foe_center(forward)),"Both candidates physically visible, Archer initially faces the farther one")
	r.ability(0)
	check(r.frost_pending_id==rear.combat_id and r.face==-1 and r.visual_attack_face==-1,"Closest behind wins and Archer faces actual shot")
	check(r.arrows.is_empty(),"Grounded draw still delays launch")
	tick(r,6)
	check(r.arrows.size()==1 and r.arrows[0].target_id==rear.combat_id and r.arrows[0].vel.x<0,"Physical arrow tracks rear target")
	tick(r,16)
	check(rear.hp==890.0 and rear.rooted>0.0 and forward.hp==1000.0 and forward.rooted==0.0,"Physical rear shot hits and roots the nearer opponent only")

	plain_fixture(r)
	forward=foe(r,0,Vector2(102,0))
	rear=foe(r,1,Vector2(-71,-122))
	r.foes.assign([rear,forward])
	r.face=-1
	var center:Vector2=r.p-Vector2(0,39)
	check(absf(rear.x-r.p.x)<absf(forward.x-r.p.x) and center.distance_to(r.foe_center(rear))>center.distance_to(r.foe_center(forward)),"Horizontal-nearer candidate is farther diagonally")
	r.ability(0)
	check(r.frost_pending_id==forward.combat_id and r.face==1,"Nearest uses full distance, not just horizontal pixels")

	plain_fixture(r)
	forward=foe(r,0,Vector2(111,0))
	rear=foe(r,1,Vector2(-111,0))
	r.foes.assign([rear,forward])
	check(r.frost_target(r.p-Vector2(0,39)).combat_id==forward.combat_id,"Equal-distance tie prefers right when facing right")
	r.face=-1
	check(r.frost_target(r.p-Vector2(0,39)).combat_id==rear.combat_id,"Equal-distance tie prefers left when facing left")

	r.start(1,64)
	r.loot.objects.clear() # Leave the generated rock as the only intervening geometry.
	var stone: Rect2=r.rocks()[0]
	r.p=Vector2(stone.end.x+52,Run.FLOOR)
	var near_dark=foe(r,0,Vector2(-stone.size.x-90.0,0))
	var far_shown=foe(r,1,Vector2(230.0,0))
	r.foes.assign([near_dark,far_shown])
	var eye:Vector2=r.p-Vector2(0,39)
	check(not r.clear_line(eye,r.foe_center(near_dark)) and r.clear_line(eye,r.foe_center(far_shown)) and eye.distance_to(r.foe_center(near_dark))<eye.distance_to(r.foe_center(far_shown)),"A genuinely closer target is screened by generated rock")
	r.ability(0)
	check(r.frost_pending_id==far_shown.combat_id,"Blocked nearest cannot steal lock")
	tick(r,31)
	check(near_dark.hp==1000.0 and far_shown.hp==890.0,"Actual projectile reaches only visible opponent")

	plain_fixture(r)
	forward=foe(r,0,Vector2(176,0))
	rear=foe(r,1,Vector2(-114,0))
	r.foes.assign([forward,rear])
	r.ability(0)
	tick(r,6)
	check(r.arrows.size()==1 and r.arrows[0].target_id==rear.combat_id,"Chosen target ID survives until release")
	rear.hp=0.0
	tick(r,2)
	check(r.arrows.size()==1 and not r.arrows[0].homing and r.arrows[0].target_id==rear.combat_id and r.arrows[0].vel.x<0,"Destroyed target doesn't cause retarget or U-turn")

	plain_fixture(r)
	forward=foe(r,0,Vector2(160,0))
	rear=foe(r,1,Vector2(-75,0))
	r.foes.assign([forward,rear])
	r.attack()
	tick(r,25)
	check(forward.hp<1000.0 and rear.hp==1000.0 and r.face==1,"Normal shot remains facing-based and doesn't home behind")

	for location in range(3):
		r.start(0,64)
		r.stage=location
		r.enter_stage()
		var rows:Array=r.world.enemies(location)
		for e in r.foes:
			var base:Dictionary=Run.Mine.SPEC if e.style=="seeker_boss" else (Run.Mini.SPECS[location] if e.mini_boss else Run.STATS.NEUTRALS[rows[e.combat_id][0]])
			var hp0:float=base.hp*Run.FOE_HP_SCALE[location]
			var low0:float=base.damage_min*Run.FOE_DAMAGE_SCALE[location]
			var high0:float=base.damage_max*Run.FOE_DAMAGE_SCALE[location]
			if e.is_boss:
				check(e.hp==ceilf(hp0) and is_equal_approx(e.damage_min,low0) and is_equal_approx(e.damage_max,high0),"Boss matches base stage scaling")
			else:
				check(e.hp==ceilf(hp0*1.05) and is_equal_approx(e.damage_min,low0*1.04) and is_equal_approx(e.damage_max,high0*1.04),"Each regular foe receives only 5% HP and 4% damage extra")
			check(is_equal_approx(e.speed,base.speed*Run.FOE_SPEED_SCALE[location]) and is_equal_approx(e.windup,maxf(base.windup,0.46)),"No movement speed or telegraph change")
	print("BADGAME v6 nearest and enemy tuning: ",issues)
	quit(1 if not issues.is_empty() else 0)
