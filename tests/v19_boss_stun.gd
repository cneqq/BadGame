extends SceneTree
# Stun starts at latch, successful return -> one more second and three swings.
# combat at several input rates, including evasion, broken reel and state reset.
const Run=preload("res://game/run_model.gd")
const N=preload("res://game/night_butcher.gd")
var checks:=0
var bad:Array[String]=[]

func ck(v:bool,n:String)->void:
	checks+=1
	if not v:
		bad.append(n)
		if bad.size()<=12: push_error(n)

func setup(hero:int,gap:float):
	var r=Run.new()
	r.start(hero,73);r.stage=3;r.enter_stage()
	var e:Dictionary=r.foes[-1]
	r.p=Vector2(e.x-gap,e.y)
	r.foes.assign([e])
	e.cooldown=0.0
	return r

func step_to(r,phase:String,dt:float)->bool:
	for _i in range(ceili(3.0/dt)):
		r.advance(dt,0,false)
		if not r.bolts.is_empty() and r.bolts[0].phase==phase: return true
	return false

func arrive(r,dt:float)->bool:
	for _i in range(ceili(.4/dt)):
		if not r.night_hook_latched: return r.night_stun_left==N.STUN_TIME
		ck(r.night_controls_locked() and r.night_stun_left>1.0 and N.rapid_age(r,r.foes[0])<0.0,"the whole pull is stunned without starting the cleaver flurry")
		r.attack();r.ability(0);r.jump()
		r.advance(dt,-1,true)
	return false

func fight(hero:int,hz:int,reverse:bool,escape:bool)->void:
	var r=setup(hero,-264.0 if reverse else 264.0)
	var dt:=1.0/hz
	var e:Dictionary=r.foes[0]
	ck(e.hp==8400 and r.max_hp==[620,520,780][hero],"night boss receives current stage multiplier; hero health stays unchanged")
	ck(step_to(r,"reel",dt),"a live boss hook caught the hero")
	ck(arrive(r,dt),"successful arrival leaves a full second on the stun")
	ck(not r.night_hook_latched and r.bolts.is_empty() and e.hook_phase=="" and N.rapid_age(r,e)==0.0,"hook returned, flurry starts at the same instant")
	r.shop.add_gold(50)
	r.shop.buy("health_potion")
	var hits:=0
	var mana_before:float=r.mana
	var end_x:float=r.p.x
	var times:Array[float]=[]
	var swings:Array[float]=[]
	var started:float=r.elapsed
	var track_swing:=func(cue:String)->void:
		if cue=="swing": swings.append(r.elapsed-started)
	r.audio_cue.connect(track_swing)
	var old_hp:float=r.hp
	for k in range(hz):
		ck(r.night_controls_locked() and absf(r.night_stun_left-(1.0-k*dt))<.00001,"controls remain locked through the entire one-second stun")
		r.attack();r.ability(0);r.ability(1);r.jump_or_climb();r.jump()
		ck(not r.drop_one_level() and r.use_item(0)==Vector2i.ZERO,"drop and consumables blocked")
		r.advance(dt,1.0 if reverse else -1.0,true,-1)
		if r.hp<old_hp-.01:
			hits+=1
			times.append((k+1)*dt)
		old_hp=r.hp
		ck(absf(r.v.x)<.001 and r.grounded and absf(r.p.x-end_x)<.001,"no voluntary movement or jump during stun")
	ck(r.night_stun_left==0 and not r.night_controls_locked(),"unlocks exactly after one second")
	ck(r.shop.stack_count(0)==1 and r.mana==mana_before and r.cooldowns[0]==0 and r.cooldowns[1]==0 and r.hit_cd==0,"no hidden spends/cooldowns while stunned")
	if escape: r.jump()
	for k in range(hz):
		var away:float=1.0 if reverse else -1.0
		r.advance(dt,away if escape else 0.0,false)
		if k==0 and escape: ck(not r.grounded and absf(r.p.x-end_x)>0.1,"same movement controls work at expiry")
		if r.hp<old_hp-.01:
			hits+=1
			times.append(1.0+(k+1)*dt)
		old_hp=r.hp
		if k<hz-1: ck(N.rapid_age(r,e)>=0.0,"flurry remains active after the stun expires")
	ck(N.rapid_age(r,e)<0.0 and swings.size()==3,"flurry ends at two seconds after exactly three swings")
	for i in range(swings.size()):
		ck(absf(swings[i]-(N.RAPID_WINDUP+i*N.RAPID_PERIOD))<=dt+.000001,"each swing is spaced at 1.5 attacks/second")
	ck(hits==(2 if escape else 3),"third swing is avoidable after stun; standing still takes all three")
	r.audio_cue.disconnect(track_swing)
	if not escape:
		r.jump();r.attack()
		r.advance(dt,1.0 if reverse else -1.0,false)
		ck(not r.grounded and absf(r.p.x-end_x)>0.1 and r.hit_cd>0,"movement and attack recover")
	if hz==60: print("Boss flurry: hero ",hero,", escape ",escape,", swings ",swings,", contacts ",times)

func defenses()->void:
	var dt:=1.0/60
	var r=setup(1,264)
	ck(step_to(r,"out",dt),"projectile visible before obstruction")
	var tip:Vector2=r.bolts[0].pos
	var x:float=(tip.x+r.p.x)*.5
	var cover:=Rect2(x,r.FLOOR-95.,16,95)
	r.combat_solids.append(cover);r.rocks().append(cover)
	for i in range(70):r.advance(dt,0,false)
	ck(r.night_stun_left==0 and r.hp==r.max_hp and N.rapid_age(r,r.foes[0])<0.0,"wall prevents latch and flurry")
	r=setup(1,264)
	ck(step_to(r,"reel",dt),"actual catch before cover")
	var posthp:float=r.hp
	var wall:=Rect2(r.p.x+30,r.FLOOR-100.,16.,100.)
	r.combat_solids.append(wall);r.rocks().append(wall)
	r.advance(dt,0,false)
	ck(not r.night_controls_locked() and r.hp>=posthp and N.rapid_age(r,r.foes[0])<0.0,"broken reel releases immediately, without stun or flurry")
	r=setup(1,264)
	ck(step_to(r,"reel",dt) and arrive(r,dt),"complete pull before new cover")
	posthp=r.hp
	wall=Rect2(r.p.x+30,r.FLOOR-100.,16.,100.)
	r.combat_solids.append(wall);r.rocks().append(wall)
	for i in range(120):r.advance(dt,0,false)
	ck(not r.night_controls_locked() and r.hp>=posthp and N.rapid_age(r,r.foes[0])<0.0,"three rapid attacks cannot hit through subsequent cover")
	r=setup(2,264)
	ck(step_to(r,"out",dt),"visible before immunity")
	r.immunity=3.
	for i in range(80):r.advance(dt,0,false)
	ck(r.hp==r.max_hp and r.night_stun_left==0 and N.rapid_age(r,r.foes[0])<0.0,"immunity prevents stun and combo")
	r=setup(0,264)
	ck(step_to(r,"reel",dt) and arrive(r,dt),"completed pull before source death")
	r.harm(r.foes[0],100000)
	r.advance(dt,0,false)
	ck(r.state=="won" and r.night_stun_left==0 and not r.night_controls_locked(),"boss death releases stun")
	r.start(1,73)
	ck(not r.night_controls_locked(),"new run cannot inherit stun")

func _initialize()->void:
	for hz:int in [30,60,120]:
		for hero:int in [0,1,2]:
			for escape:bool in [false,true]: fight(hero,hz,hero==1,escape)
	defenses()
	print("V19 night hook stun: ",checks," checks, ",bad.size()," failed: ",bad.slice(0,10))
	quit(0 if bad.is_empty() else 1)
