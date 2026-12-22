extends SceneTree
const Run = preload("res://game/run_model.gd")
var err:Array[String] = []

func _initialize(): call_deferred("test_ai")
func check(cond:bool,message:String) -> void:
	if not cond: err.append(message); push_error(message)

func ready_enemy(r,style: int):
	var e: Dictionary = r.foes[style].duplicate()
	r.foes.clear()
	r.foes.append(e)
	e.alert=false
	e.aggro_time=0.0
	e.falling=false
	e.ladder_exit=NAN
	e.wind=0.0
	e.charge_timer=0.0
	e.cooldown=0.3
	e.y=Run.FLOOR
	e.home_y=e.y
	return e

func rectangle(d):
	return [d.x,d.y,d.alert,d.aggro_time,d.hp,d.falling]

func test_ai() -> void:
	var r=Run.new()
	r.start(1,27)
	var e=ready_enemy(r,1)
	var clear_corridor := Vector2.ZERO
	for left in range(28,floori(r.width()-485),13):
		var a:=Vector2(left,Run.FLOOR-38)
		var b:=a+Vector2(435,3)
		if r.clear_line(a,b):
			clear_corridor=Vector2(left,left+435)
			break
	check(clear_corridor != Vector2.ZERO,"Generated map has a 435 px unobstructed shot")
	e.x=clear_corridor.y
	e.home=e.x
	e.style="dig"
	e.hover=0.0
	e.range=82.0
	r.p=Vector2(clear_corridor.x,Run.FLOOR)
	var before:float=e.hp
	var initial_x: float=e.x
	var initial_hp:float=r.hp
	check(r.clear_line(r.p-Vector2(0,39),r.foe_center(e)),"Far-shot setup uses unobstructed generated ground")
	check(not e.alert and absf(e.x-r.p.x)>400,"Target initially out of passive aggro")
	r.attack()
	check(r.arrows.is_empty(), "Drow draws before releasing")
	for frame in range(6): r.advance(1.0/60,0.0,false)
	check(e.hp==before and r.arrows.size()==1 and r.arrows[0].pos.x>r.p.x,"Actual projectile travels; not a direct simulated HP call")
	for i in range(50): r.advance(1.0/60,0.0,false)
	check(e.hp<before and e.alert and e.aggro_time>7.5,"Arrow damage triggers aggro beyond old home leash: "+str(rectangle(e)))
	for i in range(260): r.advance(1.0/60,0.0,false)
	check(e.x<initial_x-150.0 and r.hp<initial_hp,"Far target chases and hits: "+str(rectangle(e)))

	for use_ladder in [true,false]:
		r.start(0,27)
		r.stage=1
		r.enter_stage()
		var start_y: float=0.0
		var start_x: float=0.0
		for ladder in r.ladders():
			if absf(ladder.end.y-Run.FLOOR)>0.05 or ladder.position.y<Run.FLOOR-136: continue
			start_x=ladder.get_center().x
			start_y=ladder.position.y
			break
		check(start_y>0.0,"Generated cave supports actual floor ladder")
		e=ready_enemy(r,2)
		e.x=start_x+20
		e.y=start_y
		e.home_y=e.y
		e.home=e.x
		e.style="dig"
		e.hover=0.0
		e.range=83.0
		r.p=Vector2(start_x,Run.FLOOR)
		var hp0:float=r.hp
		if not use_ladder: r.ladders().clear()
		var descended:=false
		var saw_ladder:=false
		var saw_fall:=false
		for i in range(700):
			r.advance(1.0/60,0.0,false)
			descended=descended or absf(e.y-Run.FLOOR)<0.03
			saw_ladder=saw_ladder or not is_nan(e.ladder_exit)
			saw_fall=saw_fall or e.falling
			if not descended: check(r.hp==hp0,"No strike through tier")
			elif r.hp<hp0: break
		check(descended and r.hp<hp0 and (saw_ladder if use_ladder else saw_fall),"Actual grounded hit after "+("ladder" if use_ladder else "walk off edge")+": "+str(rectangle(e)))

	r.start(0,64)
	var stone: Rect2=r.rocks()[0]
	e=ready_enemy(r,0)
	e.x=stone.position.x-33
	e.home=e.x
	e.style="bolt"
	e.hover=0.0
	r.p=Vector2(stone.end.x+34,Run.FLOOR)
	e.wind=0.01
	e.aim_point=r.p-Vector2(0,30)
	var src := r.foe_center(e)
	var hp0:float=r.hp
	check(not r.clear_line(src,e.aim_point),"Stone blocks enemy line of sight")
	var bolt_seen:=false
	for i in range(25):
		r.advance(1.0/60,0.0,false)
		bolt_seen=bolt_seen or not r.bolts.is_empty()
	check(bolt_seen and r.bolts.is_empty() and r.hp==hp0,"Real bolt stopped by rock")
	# Real generated rock. A melee foe jumps up, crosses and lands on the other side.
	r.start(0,64)
	stone=r.rocks()[0]
	e=ready_enemy(r,2)
	e.x=stone.position.x-46.0
	e.home=e.x
	e.style="dig"
	e.hover=0.0
	e.range=82.0
	r.p=Vector2(stone.end.x+43.0,Run.FLOOR)
	hp0=r.hp
	check(not r.clear_line(r.foe_center(e),r.p-Vector2(0,30)),"Obstacle chase starts behind a real generated rock")
	var crossed:=false
	var stepped_up:=false
	for i in range(410):
		r.advance(1.0/60,0.0,false)
		stepped_up=stepped_up or e.y <= stone.position.y+0.06
		crossed=crossed or (e.x>stone.end.x and e.y==Run.FLOOR)
		if crossed and r.hp<hp0: break
	check(stepped_up and crossed and r.hp<hp0,"Ground enemy jumps the rock and hits on the far side: "+str(rectangle(e)))
	var homex:float=e.home
	# Place the player far beyond the outer leash; AI travels back with terrain physics.
	r.p=Vector2(minf(r.width()-20.0,e.home+Run.FOE_LEASH+380.0),Run.FLOOR)
	var entered_return:=false
	var farthest:=0.0
	for i in range(550):
		r.advance(1.0/60,0.0,false)
		farthest=maxf(farthest,absf(e.x-homex))
		entered_return=entered_return or e.returning
	check(entered_return and e.returning and not e.alert and absf(e.x-homex)<5.0 and e.y==e.home_y,"Escaped player loses chase; enemy physically returns across obstacle")
	check(farthest<=Run.FOE_LEASH,"No enemy overshoot during return")
	# Exercise the exact hard stop with a live charge already near the boundary.
	e.x=e.home+Run.FOE_LEASH-1.0
	e.y=Run.FLOOR
	e.returning=false
	e.alert=true
	e.aggro_time=1.0
	e.charge_timer=0.32
	e.aim=1
	r.p.x=e.x+55.0
	for i in range(10):
		r.advance(1.0/60,0.0,false)
		check(absf(e.x-e.home)<=Run.FOE_LEASH+.05,"Charge never overshoots spawn leash")
	check(e.returning and e.charge_timer==0.0,"Leash cancels charge and switches to return")
	# A formerly stuck multi-tier return: the neutral moves through a neighboring
	# gallery, then needs the authored ladder graph to find its original tier.
	r.start(1,42)
	r.stage=1
	r.enter_stage()
	e=r.foes[2]
	r.foes.assign([e])
	homex=e.home
	var home_y: float=e.home_y
	r.p=Vector2(e.x+54.0,Run.FLOOR)
	r.harm(e,1)
	var attacked:=false
	for tick in range(900):
		r.advance(1.0/60,0.0,false)
		if r.hp<r.max_hp and e.y>=Run.FLOOR-.08: attacked=true; break
	check(attacked,"Multi-tier return fixture first descends and hits")
	r.p=Vector2(e.home+Run.FOE_LEASH+300,Run.FLOOR)
	for tick in range(1200):
		r.advance(1.0/60,0.0,false)
	check(e.returning and absf(e.x-homex)<5.0 and absf(e.y-home_y)<0.08,"Neutral navigates back through ladders to its exact upper spawn")
	var expected_base: float=Run.STATS.NEUTRALS[0].hp
	r.start(0,27)
	var cave_base: Dictionary=Run.STATS.NEUTRALS[r.world.enemies(1)[0][0]]
	check(r.foes[0].hp>expected_base and r.foes[0].damage_min>Run.STATS.NEUTRALS[0].damage_min,"Plain combat stats genuinely stronger")
	r.stage=1
	r.enter_stage()
	check(r.foes[0].hp>cave_base.hp*1.35 and r.foes[0].damage_min>cave_base.damage_min*1.5,"Cave combat stats and incoming damage increased")
	print("BADGAME v4 AI ACCEPTANCE: ",err)
	quit(1 if not err.is_empty() else 0)
