extends SceneTree
# Real combat stepping; no teleport to simulate a catch. All distances in world px.
const Run=preload("res://game/run_model.gd")
const Night=preload("res://game/night_butcher.gd")
const DT:=1.0/60.0
var checks:=0
var bad:Array[String]=[]

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad.append(what)
		if bad.size()<=9: push_error(what)

func setup(hero:int=0,gap:float=264.0):
	var r=Run.new()
	r.start(hero,73)
	r.stage=3
	r.enter_stage()
	var e:Dictionary=r.foes[-1]
	r.foes.assign([e])
	r.p=Vector2(float(e.x)-gap,e.y)
	r.grounded=true
	r.v=Vector2.ZERO
	e.cooldown=0.0
	return r

func step_to(r,phase:String,dt:float=DT)->bool:
	for i in range(ceili(3.0/dt)):
		r.advance(dt,0,false)
		if not r.bolts.is_empty() and r.bolts.front().get("phase","")==phase: return true
	return false

func catch_and_reel(hero:int,dt:float)->void:
	var r=setup(hero)
	var e:Dictionary=r.foes[-1]
	var start:Vector2=r.p
	check(e.hp==6480.0 and e.max_hp==6480.0,"night boss 4000 base × 1.62")
	check(step_to(r,"reel",dt),"stationary hero can be caught")
	check(r.night_hook_latched and e.hook_phase=="reel" and e.hook_frame==3,"hand, hook and hero agree")
	check(is_equal_approx(r.night_stun_left,1.30),"stun starts at the latch")
	check(r.p==start and r.bolts[0].pos.is_equal_approx(r.p-Vector2(0,30)),"no teleport at impact, hook touches hero")
	var duration:=0.0
	var last:float=r.p.x
	var steps:=0
	var largest:=0.0
	var damage_count:=0
	var last_hp:float=r.hp
	while r.night_hook_latched and duration<.55:
		r.jump_or_climb()
		r.advance(dt,-1,false)
		var distance:float=r.p.x-last
		largest=maxf(largest,distance)
		steps+=1 if distance>.01 else 0
		check(distance>=-.01 and distance<32.0 and absf(r.p.y-Run.FLOOR)<.01,"continuous movement toward boss; not a single large snap")
		if r.night_hook_latched: check(r.bolts[0].pos.is_equal_approx(r.p-Vector2(0,30)) and r.night_stun_left>1.0,"stun stays active while latch remains on torso")
		if r.hp<last_hp-.1: damage_count+=1
		last_hp=r.hp
		last=r.p.x
		duration+=dt
	check(duration>=.26 and duration<=.34 and steps>=8,"~0.30s pull across multiple movement ticks")
	check(absf(e.x-r.p.x-Night.STANDOFF)<.1 and damage_count==0,"stops before overlap and never hits twice")
	check(r.night_stun_left==1.0 and r.bolts.is_empty() and Night.rapid_age(r,e)==0.0,"return leaves a full second and starts the flurry")
	var end_x:float=r.p.x
	r.advance(dt,-1,false)
	check(absf(r.p.x-end_x)<.001 and not r.night_hook_latched and r.night_stun_left>0.0,"tether releases but confirmed catch still stuns")
	for i in range(ceili(.14/dt)): r.advance(dt,0,false)
	check(r.bolts.is_empty() and e.hook_phase=="","returned hook despawns and empty hand ends")
	print("hero ",hero," @",roundi(1.0/dt),"Hz: pull ",snappedf(end_x-start.x,.01),"px, ",snappedf(duration,.001),"s, ",steps," moving ticks, largest step ",snappedf(largest,.01),"px")

func defenses()->void:
	var r=setup()
	var e:Dictionary=r.foes[-1]
	var start:Vector2=r.p
	check(step_to(r,"out"),"outbound bolt created")
	var wall:=Rect2(start.x+120.0,Run.FLOOR-95.0,18,95)
	r.world.rocks(3).append(wall)
	r.combat_solids.append(wall)
	check(step_to(r,"return"),"incoming hook blocked by wall retracts harmlessly")
	check(r.hp==r.max_hp and r.p==start and not r.night_hook_latched,"blocked throw does not attach or damage")
	for i in range(22): r.advance(DT,0,false)
	check(r.bolts.is_empty(),"return is finite after obstacle")
	r=setup();e=r.foes[-1];start=r.p
	check(step_to(r,"reel"),"caught before ankle-high obstruction")
	var low:=Rect2(start.x+91.0,Run.FLOOR-13.0,21,13)
	r.world.rocks(3).append(low);r.combat_solids.append(low)
	for i in range(23): r.advance(DT,0,false)
	check(not r.night_hook_latched and absf(r.p.x+r.PLAYER_HALF-low.position.x)<.1,"swept player body stops at low rock even when chain ray is clear")
	check(r.night_stun_left==0.0 and Night.rapid_age(r,e)<0.0,"body-only obstruction also prevents arrival stun and flurry")
	r=setup();e=r.foes[-1];start=r.p
	check(step_to(r,"reel"),"caught before obstacle closes")
	wall=Rect2(start.x+90.0,Run.FLOOR-95.0,20,95)
	r.world.rocks(3).append(wall);r.combat_solids.append(wall)
	r.advance(DT,0,false)
	check(not r.night_hook_latched and r.p==start,"a newly blocked tether releases without moving or clipping")
	check(r.night_stun_left==0.0 and Night.rapid_age(r,e)<0.0,"broken reel never stuns or starts the flurry")
	r=setup();e=r.foes[-1]
	check(step_to(r,"reel"),"caught before killing boss")
	r.harm(e,99999.0);r.advance(DT,0,false)
	check(not r.night_hook_latched and r.bolts.is_empty() and e.hook_phase=="" and r.state=="won","killing caster cancels latch")
	r=setup();e=r.foes[-1]
	check(step_to(r,"reel"),"caught before player death")
	# Fatal source can also be another enemy later in this same step.
	r.hp=0;r.immunity=0
	var bolt={"pos":r.p-Vector2(1,30),"vel":Vector2(100,0),"life":.50,"source":e}
	r.bolts.append(bolt);r.advance(DT,0,false)
	check(not r.night_hook_latched and e.hook_phase=="" and r.state=="lost","no stuck tether on defeat")
	r=setup();check(step_to(r,"reel"),"caught before restart")
	r.start(1,80)
	check(not r.night_hook_latched and r.bolts.is_empty() and r.stage==0,"new campaign and stage reset tether")
	r=setup();check(step_to(r,"out"),"outbound before immunity")
	r.immunity=5.0
	check(step_to(r,"return") and not r.night_hook_latched and r.hp==r.max_hp,"invulnerability blocks both damage and pull")

func cleaver()->void:
	var r=setup(0,67.0)
	var e:Dictionary=r.foes[-1]
	r.advance(DT,0,false)
	check(e.boss_mode=="slam" and e.wind>0,"cleaver windup")
	var cooldown:float=e.wind
	for i in range(floori(cooldown/DT)-2): r.advance(DT,0,false)
	check(r.hp==r.max_hp,"no hit early in cleaver windup")
	for i in range(12): r.advance(DT,0,false)
	check(e.boss_cast=="slam" and r.hp<r.max_hp,"ordinary cleaver strike connects after windup")
	check(not r.night_hook_latched and r.bolts.is_empty(),"ordinary strike never latches")

func _initialize()->void:
	for dt in [1.0/30,DT,1.0/120]:
		for hero in [0,1]: catch_and_reel(hero,dt)
	defenses()
	cleaver()
	print("V17 Butcher: ",checks," checks, ",bad.size()," failed: ",bad.slice(0,9))
	quit(0 if bad.is_empty() else 1)
