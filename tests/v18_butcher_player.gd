extends SceneTree
# Hero and boss have distinct actors, art and action state. All hooks step the real player model.
const Run=preload("res://game/run_model.gd")
const BP=preload("res://game/butcher_player.gd")
var checks:=0
var bad:Array[String]=[]

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		bad.append(label)
		if bad.size()<=8: push_error(label)

func fixture(face:int=1):
	var r=Run.new()
	r.prepare_run(2,27)
	check(r.state=="preparing" and r.hero_name()=="Мясник" and r.max_hp==780.0,"prepare playable hero, not boss")
	check(r.begin_prepared_stage() and r.hero==2,"preparation enters actual combat")
	r.rocks().clear()
	r.scaffolds().clear()
	r.combat_solids.clear()
	# Use the level section beyond the fixed ravine for this range fixture.
	r.p=Vector2(1300,r.FLOOR)
	r.face=face
	r.foes=r.foes.slice(0,3)
	for j in range(r.foes.size()):
		var e=r.foes[j]
		e.x=r.p.x+float(face)*(158.0+78.0*j)
		e.home=e.x
		e.y=r.FLOOR
		e.home_y=e.y
		e.hover=0.0
		e.cooldown=20.0
		e.speed=0.0
		# Distinct and deliberately stable hitboxes.
		e.range=15.0
		e.hp=1000.0
		e.max_hp=1000.0
		e.style="dig"
	return r

func step(r,duration:float,dt:float):
	for i in range(roundi(duration/dt)): r.advance(dt,0,false)

func reach(r,phase:String,dt:float)->bool:
	for i in range(ceili(2.0/dt)):
		r.advance(dt,0,false)
		if r.butcher_chain.get("phase","")==phase: return true
	return false

func damage_timing():
	var r=fixture()
	r.foes[0].x=r.p.x+57
	r.foes[1].x=r.p.x+105
	r.foes[2].x=r.p.x-21
	r.attack()
	var start_hp:float=r.foes[0].hp
	check(r.visual_attack_kind=="attack" and is_equal_approx(r.visual_attack_duration,.32),"normal .32s clip")
	r.advance(.106,0,false)
	check(r.foes[0].hp==start_hp,"no hit before frame 4")
	r.advance(.001,0,false)
	var dealt:float=start_hp-r.foes[0].hp
	check(dealt>=63.0 and dealt<=72.0 and r.foes[1].hp==1000.0,"frame 4 sword contact in reach")
	r.ability(1)
	check(r.mana==r.max_mana,"an occupied action cannot spend mana")
	step(r,.4,1.0/60)
	check(is_equal_approx(start_hp-r.foes[0].hp,dealt),"one contact per hit")
	r.skill_ranks[1]=4
	r.ability(1)
	r.advance(.108,0,false)
	check(is_equal_approx(r.foes[0].hp,start_hp-dealt-259.0) and r.foes[1].hp==741.0 and r.foes[2].hp==1000,"ranked sweep hits front group but not behind")
	check(r.fury==0 and r.marks.is_empty() and r.arrows.is_empty(),"no Hunter or Archer abilities in disguise")

func hook_run(facing:int,hz:int):
	var r=fixture(facing)
	# Reverse array order so the candidate nearest the cast isn't the first in memory.
	var victim:Dictionary=r.foes[0]
	r.foes.reverse()
	var original:float=victim.x
	var dt:=1.0/hz
	r.ability(0)
	check(r.butcher_hook_frame()==0 and r.butcher_chain.is_empty() and r.mana==r.max_mana-35,"hook commits once from correct mana pool")
	r.advance(.26,0,false)
	check(r.butcher_hook_frame()==5 and r.butcher_chain.is_empty(),"no projectile during frames 0..5")
	r.advance(.002,0,false)
	var from_hand:Vector2=r.p+Vector2(facing*(273.34-226),(289.11-448))*81.0/339
	check(r.butcher_hook_frame()==6 and Vector2(r.butcher_chain.pos).distance_to(from_hand)<.8,"releases at exact grip/frame 6")
	check(reach(r,"reel",dt),"nearest foe caught")
	check(victim.x==original and victim.hp==904 and r.butcher_chain.target_id==victim.combat_id,"one hit at front, no instant teleport")
	var moving:=0
	var last:float=victim.x
	var pose_after_return:=false
	for i in range(2*hz):
		r.advance(dt,0,false)
		var dist:=absf(float(victim.x)-last)
		if dist>.1: moving+=1
		check(dist<=BP.REEL_SPEED*dt+.15,"bounded continuous reel movement")
		last=victim.x
		if not r.butcher_chain.is_empty(): check(r.butcher_hook_frame() in range(6,13),"no simultaneous held hook while deployed")
		if r.butcher_hook_frame()==13: pose_after_return=true
		if r.butcher_hook_frame()==-1: break
	check(moving>=3 and absf(absf(victim.x-r.p.x)-BP.STANDOFF)<.51 and pose_after_return,"standoff, ordinary animation completion and rearm")
	check(victim.hp==904 and r.foes[0].hp==1000 and r.foes[1].hp==1000,"no return hit or damage to unhooked foes")
	check(r.butcher_chain.is_empty() and r.cooldowns[0]>0.0,"cooldown persists independently")

func edges():
	var r=fixture()
	r.mana=1
	r.ability(0)
	check(r.mana==1 and r.butcher_hook_frame()==-1 and r.cooldowns[0]==0,"insufficient mana")
	r.mana=r.max_mana
	var wall:=Rect2(r.p.x+70,r.FLOOR-130,24,130)
	r.combat_solids.append(wall)
	r.ability(0)
	step(r,1.6,1.0/60)
	check(r.foes[0].hp==1000 and r.foes[0].x==r.foes[0].home,"tall obstacle blocks hook")
	r=fixture()
	r.combat_solids.append(Rect2(r.p.x+83,r.FLOOR-17,20,17))
	r.ability(0)
	check(reach(r,"reel",1.0/120),"clear hook over ankle-height obstacle")
	step(r,1.3,1.0/120)
	check(r.foes[0].x>=r.p.x+83+20+17-.1 and r.foes[0].hp==904,"feet stop against low obstacle during pull")
	r=fixture()
	r.ability(0)
	check(reach(r,"out",1.0/120),"out before evasion")
	for e in r.foes:
		e.y-=180.0
		e.home_y=e.y
	step(r,1.6,1.0/120)
	check(r.foes[0].hp==1000.0 and r.butcher_chain.is_empty(),"miss does not home or hit on return")
	r=fixture()
	r.ability(0)
	check(reach(r,"reel",1.0/120),"catch before death")
	r.foes[0].hp=0.0
	step(r,1.0,1.0/60)
	check(r.butcher_chain.is_empty() and r.foes.size()==2,"dead target releases")
	r=fixture()
	r.ability(0)
	reach(r,"out",1.0/120)
	r.enter_stage()
	check(r.butcher_chain.is_empty() and r.butcher_hook_frame()==-1,"stage transition drops stale projectile")
	r.ability(1)
	r.start(1,27)
	check(r.hero==1 and r.butcher.action=="" and r.stats()==Run.STATS.ARCHER and r.foes[0].hp==r.foes[0].max_hp,"old hero clean on restart")
	
func _initialize():
	damage_timing()
	for hz in [30,60,120]:
		for face in [-1,1]: hook_run(face,hz)
	edges()
	print("V18 Butcher player gameplay: ",checks," checks, ",bad.size()," failed: ",bad)
	quit(0 if bad.is_empty() else 1)
