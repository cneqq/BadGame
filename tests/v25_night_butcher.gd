extends SceneTree
# Exercise the fourth location through the real Run AI and projectile updates.
const Run=preload("res://game/run_model.gd")
const Night=preload("res://game/night_butcher.gd")
const DT:=1.0/60.0
var failures:Array[String]=[]
var checks:=0

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures.append(what)
		if failures.size()<12: push_error(what)

func encounter(gap:float):
	var r=Run.new()
	r.start(2,73)
	r.stage=3
	r.enter_stage()
	# The boss is on the far side of the new bridge. Its normal approach
	# uses the lever before either a challenge or a retreat reaches it.
	var route=r.world.crossing(3)
	r.p=Vector2(route.left-56.0,Run.FLOOR)
	ck(r.interact_world() and route.opened==0.0,"Boss court fixture opens the normal bridge")
	var boss:Dictionary=r.foes[-1]
	r.foes.assign([boss])
	r.p=Vector2(float(boss.x)-gap,boss.y)
	boss.cooldown=0.0
	return r

func until(r,phase:String,frames:int=172)->bool:
	for _i in range(frames):
		r.advance(DT,0.0,false)
		if not r.bolts.is_empty() and r.bolts[0].phase==phase: return true
	return false

func locomotion()->void:
	var r=encounter(460.0)
	var boss:Dictionary=r.foes[0]
	ck(boss.hp==8400.0 and boss.max_hp==8400.0 and r.max_hp==780.0,"Only the boss receives the stronger night-stage HP multiplier")
	boss.cooldown=3.0
	var origin:float=boss.x
	for _i in range(60): r.advance(DT,0.0,false)
	ck(is_equal_approx(origin-float(boss.x),111.76) and is_equal_approx(float(boss.motion_vx),-111.76),"Boss covers 111.76 effective world pixels per second instead of 143.51")
	r=encounter(476.0);boss=r.foes[0]
	r.advance(DT,0.0,false)
	ck(boss.wind==0.0 and boss.motion_vx<0.0,"Outside 475 the boss closes the gap before beginning to cast")

func horizontal_range()->void:
	for gap in [415.0,467.0,475.0]:
		var r=encounter(gap)
		var boss:Dictionary=r.foes[0]
		r.advance(DT,0.0,false)
		ck(boss.boss_mode=="chain" and boss.wind>0.0 and boss.x==boss.home,"Extended-range cast starts from rest before pursuit")
		ck(until(r,"out"),"Extended-range cast launches")
		ck(is_equal_approx(r.bolts[0].vel.length(),595.0),"Changed cast still matches the new projectile speed")
		ck(until(r,"reel"),"Hook really catches the hero beyond the former 365-pixel casting limit")
		var seconds:float=r.bolts[0].reel_time
		ck(seconds>=Night.REEL_TIME and is_equal_approx(r.night_stun_left,seconds+1.0),"Contact activates the stun immediately")
		var old_x:float=r.p.x
		for _i in range(ceili(seconds/DT)+2):
			if not r.night_hook_latched: break
			ck(r.night_stun_left>1.0 and Night.rapid_age(r,boss)<0.0,"The hero is stunned but the boss does not swing during the reel")
			r.advance(DT,-1.0,true)
			ck(r.p.x>=old_x and r.p.x-old_x<=Night.RETURN_SPEED*DT+.02,"Long pull remains continuous and respects the retract speed")
			old_x=r.p.x
		ck(not r.night_hook_latched and Night.rapid_age(r,boss)==0.0 and absf(r.p.x-boss.x+60.0)<.1,"Boss begins the flurry only once the hero arrives")
		ck(r.night_stun_left==1.0,"Post-reel stun still gets its full second")
		for _i in range(60): r.advance(DT,0.0,false)
		ck(not r.night_controls_locked() and Night.rapid_age(r,boss)>0.99,"Player can move while the remaining rapid attack is still active")

func max_flight_and_miss()->void:
	var r=encounter(460.0)
	var boss:Dictionary=r.foes[0]
	r.combat_solids.clear()
	r.rocks().clear()
	ck(until(r,"out"),"Launch before player evades")
	# Relocate the target beyond the maximum reach to test outbound travel.
	r.p.x=float(boss.x)-740.0
	ck(until(r,"return"),"A long missed throw retracts")
	var bolt:Dictionary=r.bolts[0]
	ck(absf(bolt.pos.distance_to(bolt.origin)-555.0)<.03,"Physical maximum outbound travel is 555 world pixels")
	ck(r.night_stun_left==0.0 and r.hp==r.max_hp and Night.rapid_age(r,boss)<0.0,"Missed long hook has no stun, damage or fast swing")
	for _i in range(38): r.advance(DT,0.0,false)
	ck(r.bolts.is_empty() and boss.hook_phase=="","The longer hook returns cleanly after a miss")

func dodge_and_cover()->void:
	var r=encounter(460.0)
	var boss:Dictionary=r.foes[0]
	r.combat_solids.clear()
	r.rocks().clear()
	ck(until(r,"out"),"Launch before timed jump")
	var jumped:=false
	for _i in range(95):
		if not jumped and not r.bolts.is_empty() and absf(r.bolts[0].pos.x-r.p.x)<114.0:
			r.jump()
			jumped=true
		r.advance(DT,0.0,false)
	ck(jumped and r.hp==r.max_hp and r.night_stun_left==0.0 and Night.rapid_age(r,boss)<0.0,"The original jump timing still evades the long-range hook")
	r=encounter(460.0);boss=r.foes[0]
	ck(until(r,"reel") and r.night_stun_left>1.0,"Active stun before the tether gets obstructed")
	var cover:=Rect2(r.p.x+30.0,r.FLOOR-95.0,16.0,95.0)
	r.rocks().append(cover)
	r.combat_solids.append(cover)
	r.advance(DT,0.0,false)
	ck(r.night_stun_left==0.0 and not r.night_controls_locked() and Night.rapid_age(r,boss)<0.0,"Breaking a long reel clears the active stun instead of leaving a post-reel stun")

func _initialize()->void:
	locomotion()
	horizontal_range()
	max_flight_and_miss()
	dodge_and_cover()
	print("v25 night butcher: ",checks," checks, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
