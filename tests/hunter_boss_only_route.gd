extends SceneTree
# Real Arena menu, passive choices, shop, and touch controls through the
# start of Ice preparation. This is a boss-only route, not a full campaign.
# The fixture can override only the seed before the normal menu creates the
# run. No positions, health, options, or enemies are modified afterwards.
const Run:=preload("res://game/run_model.gd")
const Arena:=preload("res://game/arena.tscn")
const Draft:=preload("res://tests/fixtures/passive_draft_fixture.gd")
const DT:=1.0/60.0
const FLOOR:=Run.FLOOR
const DIR_FINGER:=19
const TAP_FINGER:=20

class SeededRun extends Run:
	var initial_seed:=0
	func _init(seed_value:int) -> void:
		super(true)
		initial_seed=seed_value
	func prepare_run(which:int,explicit_seed:int=-1) -> void:
		super.prepare_run(which,initial_seed if explicit_seed<0 else explicit_seed)

var a
var m
var direction:=0
var checks:=0
var failures:=0
var current_seed:=-1
var stats:Dictionary={}

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		push_error("%s — %s | stage=%d state=%s p=%s hp=%.1f"%[current_seed,what,m.stage,m.state,m.p,m.hp])
	return ok

func touch(point:Vector2,pressed:bool,index:int=TAP_FINGER)->void:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
	event.pressed=pressed
	root.push_input(event,false)

func tap(point:Vector2)->void:
	touch(point,true)
	touch(point,false)

func drive(dir:int)->void:
	if direction==dir: return
	if direction!=0: touch(a.hud_control_rect("left" if direction<0 else "right").get_center(),false,DIR_FINGER)
	direction=dir
	if direction!=0: touch(a.hud_control_rect("left" if direction<0 else "right").get_center(),true,DIR_FINGER)

func step()->void:
	a._physics_process(DT)

func button(which:String)->void:
	tap(a.hud_control_rect(which).get_center())

func jump()->void:
	button("jump")

func jump_if_needed(stall:int)->void:
	if not m.grounded or m.climbing: return
	var feet:Vector2=m.p
	var hazard:=INF
	for rock:Rect2 in m.rocks():
		var d:=rock.position.x-feet.x
		if d<-10.0 or d>94.0 or feet.y<=rock.position.y-.5: continue
		hazard=minf(hazard,d)
	for e:Dictionary in m.foes:
		if e.hp<=0.0 or e.is_boss or e.hover>0.0 or absf(feet.y-e.y)>47.0: continue
		var d:=float(e.x)-feet.x
		if d>=-1.0 and d<79.0: hazard=minf(hazard,d)
	if hazard<INF or stall>=4: jump()

func transit(target:String)->bool:
	var stall:=0
	var depth:=0.0
	var court_x:=INF
	if target=="court":
		var boss:=seeker()
		if boss.is_empty(): return false
		court_x=float(boss.home)-151.0
	drive(1)
	for i in 4200:
		if m.state!="combat": break
		if target=="gate" and m.near_gate(): break
		if target=="bridge" and m.world_action()=="bridge": break
		if target=="court" and m.p.x>=court_x: break
		jump_if_needed(stall)
		var prev_x:float=m.p.x
		step()
		depth=maxf(depth,float(m.p.y)-FLOOR)
		stall=stall+1 if absf(float(m.p.x)-prev_x)<.2 and m.grounded else 0
	drive(0)
	if target=="gate" and m.stage==0: stats.plains_depth=depth
	if target=="gate": return m.state=="combat" and m.near_gate()
	if target=="bridge": return m.state=="combat" and m.world_action()=="bridge"
	return m.state=="combat" and m.p.x>=court_x

func live_original_ids() -> Array[int]:
	var ids:Array[int]=[]
	for e:Dictionary in m.foes:
		if e.hp>0.0 and not e.get("elite_add",false) and e.style!="seeker_boss":
			ids.append(int(e.combat_id))
	ids.sort()
	return ids

func seeker()->Dictionary:
	for e:Dictionary in m.foes:
		if e.style=="seeker_boss": return e
	return {}

func combat(boss:Dictionary)->bool:
	var dodges:=0
	var started:float=m.elapsed
	var health:float=m.hp
	var low:=health
	var path=m.world.crossing(1)
	for i in 4500:
		if m.state!="combat" or m.mine_boss_defeated: break
		var gap:float=boss.x-m.p.x
		var aim:=int(signf(gap))
		if aim==0: aim=int(m.face)
		var dist:=absf(gap)
		var dir:=aim if dist>91.0 or m.face!=aim else 0
		if path.rock_at>=.71 and absf(float(path.target.x)-m.p.x)<49.0:
			# Move away from the locked shadow regardless of weapon timing.
			dir=int(signf(m.p.x-float(path.target.x)))
			if dir==0: dir=aim
		var ready:bool=m.face==aim
		if m.grounded and boss.wind>.18 and boss.wind<.24:
			jump()
			dodges+=1
		drive(dir)
		if ready and dist<205.0 and m.cooldowns[1]<=0.0 and m.mana>=m.mana_cost(1): button("mark")
		if ready and dist<145.0 and boss.marked>0.0 and m.cooldowns[0]<=0.0 and m.mana>=m.mana_cost(0): button("fury")
		if ready and dist<=104.0 and m.hit_cd<=0.0: button("attack")
		step()
		low=minf(low,float(m.hp))
	drive(0)
	stats.dodges=dodges
	stats.boss_seconds=float(m.elapsed)-started
	stats.boss_start_hp=health
	stats.boss_min_hp=low
	return m.mine_boss_defeated and m.hp>0.0

func start_a_run(seed_value:int)->void:
	a=Arena.instantiate()
	if seed_value>=0: a.model=SeededRun.new(seed_value)
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	m=a.model
	direction=0
	stats={}
	tap(a.home_art.action_rect(0).get_center())
	tap(a.HERO_PICK[0].get_center())
	current_seed=m.world.run_seed

func run(seed_value:int)->bool:
	start_a_run(seed_value)
	if not ck(seed_value<0 or current_seed==seed_value,"real menu uses the specified original run seed"): return false
	if not ck(m.state=="combat" and a.overlay.is_empty() and m.stage==0 and m.hero==0 and m.shop.gold==20 and m.foes.size()==16,"real Hunter selection starts the Plains without shop"): return false
	var plains:=live_original_ids()
	if not ck(transit("gate") and stats.plains_depth>95.0,"normal movement crosses the ravine and reaches Plains portal"): return false
	if not ck(m.gate_open() and live_original_ids()==plains and m.kills==0 and m.xp==0 and m.shop.gold==20,"all 16 foes live with untouched start purse"): return false
	tap(a.hud_action_rect("gate").get_center())
	if not ck(Draft.on_arena(a) and m.pending_stage==1,"choose actual passive before the first shop"): return false
	var passive:String=m.active_passive_info()[0].id
	tap(a.SHOP_START.get_center())
	if not ck(m.stage==1 and m.foes.size()==13 and m.shop.gold==20 and m.shop.equipment.is_empty() and m.shop.consumables.is_empty(),"enter shaft without a purchase"): return false
	var mine:=live_original_ids()
	if not ck(mine.size()==12 and not m.gate_open(),"the actual Seeker is the one portal requirement"): return false
	if not ck(transit("bridge"),"touch reaches the cave bridge lever"): return false
	tap(a.hud_action_rect("loot").get_center())
	if not ck(m.world.crossing(1).opened>=0.0 and not m.gate_open(),"real bridge lever opened, optional kills still no requirement"): return false
	if not ck(transit("court"),"live route runs across the bridge"): return false
	var boss:=seeker()
	if not ck(not boss.is_empty() and m.kills==0 and live_original_ids()==mine and m.shop.gold==20,"approach living Seeker without any other kills"): return false
	if not ck(combat(boss),"fight Seeker using only ordinary touch attacks, abilities and dodges"): return false
	if not ck(m.kills==1 and live_original_ids()==mine and m.shop.gold==80 and m.gate_open(),"only the boss paid; all twelve original ordinary enemies are still alive"): return false
	if not ck(transit("gate"),"walk from duel to the actual ice portal"): return false
	tap(a.hud_action_rect("gate").get_center())
	if not ck(Draft.on_arena(a) and m.stage==1 and m.pending_stage==2 and a.overlay=="shop" and live_original_ids()==mine and m.shop.gold==80 and m.shop.equipment.is_empty() and m.shop.consumables.is_empty(),"actual second passive and ice preparation reached"): return false
	print("Seed %d | passive %s | Seeker %.2fs, %d timed dodges, HP %.1f → min %.1f | living Plains/Mine %d/%d | gold %d | total combat %.2fs"
		%[current_seed,passive,stats.boss_seconds,stats.dodges,stats.boss_start_hp,stats.boss_min_hp,plains.size(),mine.size(),m.shop.gold,m.elapsed])
	return true

func exercise()->void:
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args()
	var seeds:Array[int]=[]
	for value in args: seeds.append(int(value))
	if seeds.is_empty(): seeds=[27,64,73]
	for seed_value:int in seeds:
		run(seed_value)
		drive(0)
		a.queue_free()
		await process_frame
		await process_frame
	print("Honest Hunter route: %d checks, %d failures."%[checks,failures])
	quit(1 if failures else 0)
