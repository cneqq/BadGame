extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
# Original maps and bosses, plus real touch through shop boundaries.
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var issues:Array[String]=[]
var checks:=0

func _initialize()->void:
	call_deferred("_exercise")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		issues.append(what)
		if issues.size()<=12: push_error(what)

func tap(a,r:Rect2)->void:
	var touch:=InputEventScreenTouch.new()
	touch.position=a.get_global_transform_with_canvas()*r.get_center()
	touch.pressed=true
	a._input(touch)
	touch.pressed=false
	a._input(touch)

func layout()->void:
	var w=Run.World.new()
	for seed_value in [0,27,64,73]:
		w.generate(seed_value)
		for st in range(4):
			var foes:Array=w.enemies(st)
			var n:=0
			for i in range(foes.size()):
				if foes[i][0] in [Run.World.CAVE_BOSS_SPECIES,Run.World.ICE_BOSS_SPECIES,Run.World.NIGHT_BOSS_SPECIES]: n+=1
				if i<Run.World.SPECIES[st].size(): ck(foes[i][0]==Run.World.SPECIES[st][i],"Every optional enemy remains unchanged")
			ck(n==(0 if st==0 else 1),"No plains boss; Seeker, Drow and Pudge are the only mandatory boss species")
			ck(foes.size()==[16,13,9,7][st],"Optional encounters grow, but only the shaft adds a required guardian")
			if st==1:
				var guard:Array=foes.back()
				ck(guard[0]==Run.World.CAVE_BOSS_SPECIES and guard[2]==w.floor_y_at(st,guard[1]),"Seeker stands on the shaft floor")
				var lane:=Rect2(guard[1]-216.0,guard[2]-180.0,402.0,180.0)
				for block in w.rocks(st)+w.scaffolds(st)+w.ladders(st): ck(not lane.intersects(block),"Shaft boss has an unobstructed warning and dodging lane")

func enter_with_survivors(a,next_stage:int)->void:
	var r=a.model
	var n:int=r.foes.size()
	ck(n>0 and r.gate_open() and r.state=="combat","An open portal does not trigger a stage change automatically")
	r.p=Vector2(r.gate_x()-113.0,r.FLOOR)
	tap(a,a.hud_action_rect("gate"))
	ck(r.state=="combat" and not r.near_gate() and not r.enter_gate(),"Portal requires proximity")
	r.p=Vector2(r.gate_x(),r.FLOOR-98.0)
	ck(not r.near_gate() and not r.enter_gate(),"Player cannot enter from far overhead")
	r.p=Vector2(r.gate_x(),r.FLOOR)
	tap(a,a.hud_action_rect("gate"))
	ck(PassiveFixture.on_arena(a),"Portal draft must be resolved through real touch before shopping")
	ck(r.state=="preparing" and r.pending_stage==next_stage and a.overlay=="shop","Real portal touch opens the next preparation screen")
	var gold:int=r.shop.gold
	a._physics_process(.3)
	ck(r.foes.size()==n and r.shop.gold==gold and not r.enter_gate(),"Leaving survivors pays nothing and pauses them; portal cannot be triggered twice")

func routes(a)->void:
	var r=a.model
	a.hero_unlocks.archer_unlocked=true
	a.hero_unlocks.butcher_unlocked=true
	for hero in range(3):
		a.begin(hero)
		ck(r.hero==hero and r.shop.gold==Run.START_GOLD and not r.mine_boss_defeated and not r.boss_defeated and not r.final_boss_defeated,"Replay resets per-run state for each hero")
		ck(r.buy("edge"),"Starting gold buys core damage")
		tap(a,a.GUIDEBACK)
		ck(r.stage==0 and r.foes.size()==16 and r.kills==0 and r.gate_open(),"The plains can be left without killing anyone")
		if hero==0:
			var optional:Dictionary=r.foes[0]
			var loot:int=r.shop.gold
			var xp:int=r.xp
			var level:int=r.level
			r.harm(optional,optional.max_hp+10.0)
			r.advance(STEP,0.0,false)
			ck(r.gate_open() and r.shop.gold==loot+int(optional.gold) and (r.xp>xp or r.level>level),"Choosing to keep fighting pays normal coins and XP without closing the portal")
		enter_with_survivors(a,1)
		tap(a,a.GUIDEBACK)
		ck(r.stage==1 and not r.gate_open() and not r.mine_boss_defeated and r.foes.back().style=="seeker_boss","The shaft has only the required Seeker")
		r.p=Vector2(r.gate_x(),r.FLOOR)
		tap(a,a.hud_action_rect("gate"))
		ck(r.state=="combat" and r.gate_flash>0.0,"Actual input cannot bypass a living Seeker")
		var coins:int=r.shop.gold
		var lv:int=r.level
		ck(duel_seeker(r),"Every hero can defeat the actual Seeker with only the starter item")
		ck(r.foes.size()==12 and r.shop.gold==coins+60 and r.level>lv and r.skill_ranks[0]>1 and r.skill_ranks[1]>1,"Only the boss was defeated; reward can fund the boss-only route")
		enter_with_survivors(a,2)
		ck(r.upgrade_item("edge") and r.buy("health_potion") and r.buy("mana_potion"),"Seeker purse pays for Tier II and two supplies")
		tap(a,a.GUIDEBACK)
		ck(r.stage==2 and not r.gate_open() and not r.boss_defeated and r.foes.back().style=="archer_boss","Only the existing Drow blocks this gate")
		var boss:Dictionary=r.foes.back()
		var restored:Array[Dictionary]=r.foes.duplicate()
		r.p=Vector2(r.gate_x(),r.FLOOR)
		r.foes.clear()
		tap(a,a.hud_action_rect("gate"))
		ck(r.state=="combat" and r.gate_flash>0.0 and not r.boss_defeated and not r.gate_open(),"Empty foe list cannot fake a Drow win")
		r.foes.assign(restored)
		r.harm(boss,boss.max_hp+10.0)
		a._physics_process(STEP)
		ck(r.boss_defeated and r.foes.size()==8 and r.gate_open(),"Drow opens the exit with all eight normal enemies alive")
		enter_with_survivors(a,3)
		tap(a,a.GUIDEBACK)
		ck(r.stage==3 and not r.final_boss_defeated and not r.gate_open(),"Night has no next-area portal")
		boss=r.foes.back()
		r.harm(boss,boss.max_hp+10.0)
		a._physics_process(STEP)
		ck(r.state=="won" and r.final_boss_defeated and r.foes.size()==6,"Final boss kill wins immediately with all six regulars alive")

func duel_seeker(r)->bool:
	var boss:Dictionary=r.foes.back()
	r.p=Vector2(boss.x-76.0,boss.y)
	r.grounded=true
	r.v=Vector2.ZERO
	for _i in range(1800):
		if not r.foes.has(boss) or r.state!="combat": break
		var dx:float=boss.x-r.p.x
		r.face=1 if dx>=0 else -1
		var axis:float=signf(dx) if absf(dx)>82.0 else 0.0
		if boss.wind>=.18 and boss.wind<=.235 and r.grounded: r.jump()
		if absf(dx)<195.0: r.ability(1)
		if absf(dx)<140.0: r.ability(0)
		r.advance(STEP,axis,true)
	return r.mine_boss_defeated and r.hp>0.0

func seeker_attacks()->void:
	for furious in [false,true]:
		for jumping in [false,true]:
			var r=Run.new()
			r.start(0,73)
			r.stage=1
			r.enter_stage()
			var boss:Dictionary=r.foes.back()
			r.foes.assign([boss])
			r.p=Vector2(boss.x-66.0,boss.y)
			boss.cooldown=0.0
			if furious: r.harm(boss,boss.max_hp*.65)
			r.advance(STEP,0.0,false)
			var windup:float=.62 if furious else .74
			ck(boss.wind==windup and r.hp==r.max_hp,"Seeker announces a legal facing-locked hit in normal and rage mode")
			for _i in range(36):
				if boss.wind>.18 and boss.wind<.24 and jumping: r.jump()
				if boss.wind<=0.0: break
				r.advance(STEP,0.0,false)
			for _i in range(13):
				if boss.wind<=0.0: break
				r.advance(STEP,0.0,false)
			ck(boss.wind<=0 and boss.boss_cast_timer>0.0 and ((r.hp==r.max_hp) if jumping else (r.hp<r.max_hp)),"The real stroke hits only if the player does not dodge")
			ck(absf(boss.cooldown-(1.0 if furious else 1.52*.82))<.03,"Rage shortens recovery but retains a clear punish window")

func death()->void:
	var r=Run.new()
	for st in range(3):
		r.start(0,73)
		r.stage=st
		r.enter_stage()
		if st in [1,2]:
			r.harm(r.foes.back(),10000.0)
			r.advance(STEP,0.0,false)
		ck(r.gate_open(),"Portal available before defeat")
		r.p=Vector2(r.gate_x(),r.FLOOR)
		r.hp=-1.0
		r.advance(STEP,0.0,false)
		ck(r.state=="lost" and not r.gate_open() and not r.enter_gate(),"Death disables even an open portal")

func _exercise()->void:
	layout()
	death()
	seeker_attacks()
	var a=load("res://game/arena.tscn").instantiate()
	# This historical fixture asserts the original shop prices and restrictions.
	a.model=Run.new()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	await process_frame
	routes(a)
	a.queue_free()
	await process_frame
	print("Optional enemies and original bosses: %d checks, %d failures." %[checks,issues.size()])
	quit(0 if issues.is_empty() else 1)
