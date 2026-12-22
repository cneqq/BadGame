extends SceneTree
# Direct model cases and actual landscape-touch controls use the same gameplay path.
const Run := preload("res://game/run_model.gd")
const Cards := preload("res://game/hero_passives.gd")
var checks:=0
var failures:=0
var a

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func tap(key:String)->void:
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down
		e.index=0
		e.position=a.get_global_transform_with_canvas()*a.hud_control_rect(key).get_center()
		a._input(e)

func seed_for(hero:int,id:String)->int:
	var pool:=Cards.new()
	for seed in range(100):
		pool.reset(hero,seed)
		for card in pool.options(1):
			if card.id==id: return seed
	return -1

func active(hero:int,id:String):
	var r=a.model
	var seed:=seed_for(hero,id)
	ck(seed>=0,"Passive is obtainable: "+id)
	r.start(hero,seed)
	a.clear_overlay()
	r.foes.clear()
	r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
	a.try_gate() # Same path as the visible portal, before choosing a UI card.
	ck(r.has_passive_draft() and r.choose_passive(id) and r.begin_prepared_stage(),"Portal enables real draft and equips "+id)
	# Keep the already acquired bonuses but isolate contacts in the open training pad.
	r.stage=0
	r.enter_stage()
	a.clear_overlay()
	r.combat_solids.clear()
	return r

func one_foe(r,after:float=52.,hp:float=10000.)->Dictionary:
	var e:Dictionary=r.foes[0]
	r.foes.assign([e])
	set_foe(r,e,after,hp)
	return e

func set_foe(r,e:Dictionary,after:float,hp:float)->void:
	e.x=r.p.x+after
	e.home=e.x
	e.y=r.p.y
	e.home_y=e.y
	e.hover=0.0
	e.speed=0.0
	e.aggro_time=0.0
	e.cooldown=200.
	e.hp=hp
	e.body_scale=1.0

func steps(r,n:int,dt:float=1./60.)->void:
	for k in n:
		r.advance(dt,0.,false)

func drafts()->void:
	var r=a.model
	var layouts:Dictionary={}
	for h in range(3):
		r.prepare_run(h,41)
		ck(r.active_passive_info().is_empty() and not r.has_passive_draft() and not r.choose_passive("bogus"),"No draft at initial shop")
		ck(r.begin_prepared_stage(),"Initial shop can enter stage 0")
		var acquired:Array[String]=[]
		for stage_index in range(1,4):
			if stage_index in [2,3]:
				r.harm(r.foes.back(),10000.0)
				r.advance(1.0/60.0,0.0,false)
			r.foes.clear()
			r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
			ck(r.enter_gate() and r.has_passive_draft(),"Draft opens exactly at valid portal")
			var rng_state:int=r.rng.state
			var opts:Array[Dictionary]=r.passive_draft_options()
			var ids:Array[String]=[]
			for c in opts:
				ck(not c.id in ids and not c.id in acquired and not c.description.is_empty() and c in Cards.CARDS[h],"Choice is unique, unowned and hero-specific")
				ids.append(c.id)
			ck(opts.size()==3 and r.rng.state==rng_state and r.passive_draft_options()==opts,"Three cached options consume no combat RNG")
			ck(not r.choose_passive("bogus") and not r.begin_prepared_stage() and not r.buy("health_potion") and not r.upgrade_item("edge"),"Cannot bypass draft, even with bad choice")
			opts[0].name="changed"
			ck(r.passive_draft_options()[0].name!="changed","Caller cannot mutate draft data")
			ck(r.choose_passive(ids[0]) and not r.choose_passive(ids[1]) and not r.has_passive_draft(),"Exactly one selection at this transition")
			acquired.append(ids[0])
			ck(r.begin_prepared_stage() and r.active_passive_info().size()==stage_index,"Passives persist after entering next stage")
		r.foes.clear()
		r.final_boss_defeated=true
		r.advance(.02,0.,false)
		ck(r.state=="won" and not r.has_passive_draft() and r.passive_draft_options().is_empty(),"No post-finale offer")
		r.prepare_run(h,41)
		ck(r.active_passive_info().is_empty(),"A new run resets perks")
	for seed in range(22):
		var p:=Cards.new()
		p.reset(0,seed)
		var sig:=str(p.options(1))
		layouts[sig]=true
		p.reset(0,seed)
		ck(str(p.options(1))==sig,"Same seed, same available passives")
	ck(layouts.size()>8,"Different seeds vary drafts")

func hunter_cases()->void:
	var r=active(0,"bloodletting")
	var e:=one_foe(r)
	tap("attack")
	var post:float=e.hp
	steps(r,181)
	ck(is_equal_approx(post-e.hp,24.0),"Bleed deals three actual non-amplified ticks")
	r.hit_cd=0.
	tap("attack")
	steps(r,75)
	r.hit_cd=0.
	tap("attack")
	post=e.hp
	steps(r,181)
	ck(is_equal_approx(post-e.hp,24.0),"Bleed refreshes duration but never stacks")
	r=active(0,"blood_feast")
	e=one_foe(r,52.,1.)
	r.hp=r.max_hp*.5
	var before:float=r.hp
	tap("attack")
	r.advance(.01,0.,false)
	ck(is_equal_approx(r.hp-before,r.max_hp*.13+r.hp_regen()*.01),"Blood Feast enhances actual kill heal to 13 percent")
	r=active(0,"third_cut")
	e=one_foe(r)
	var amount:Array[float]=[]
	# Both first attacks really hit, but a miss between them cannot charge the counter.
	for k in 4:
		r.hit_cd=0.
		post=e.hp
		e.x=r.p.x+200.0 if k==1 else r.p.x+52.0
		r.rng.seed=1234
		tap("attack")
		amount.append(post-e.hp)
	ck(amount[0]>0. and amount[1]==0. and is_equal_approx(amount[2],amount[0]) and is_equal_approx(amount[3],amount[0]*2.0),"Third successful basic swing deals double damage")
	r=active(0,"redline")
	e=one_foe(r)
	r.hp=r.max_hp*.4+.01
	tap("attack")
	var base:float=r.hit_cd
	r.hit_cd=0.
	r.hp=r.max_hp*.4
	tap("attack")
	ck(is_equal_approx(base,.56) and is_equal_approx(r.hit_cd,base*.80),"Redline drives attack cadence only at/below HP threshold")
	r=active(0,"mark_burst")
	var slain:Dictionary=r.foes[0]
	var near:Dictionary=r.foes[1]
	var far:Dictionary=r.foes[2]
	r.foes.assign([slain,near,far])
	set_foe(r,slain,52.,10.)
	set_foe(r,near,141.,39.)
	set_foe(r,far,239.,1000.)
	slain.marked=2.0
	near.marked=2.0
	tap("attack")
	steps(r,1)
	ck(r.kills==2 and near.hp==0.0 and far.hp==1000.0,"Mark Burst kills nearby marked foe but never chain-reacts")
	ck(r.effects.any(func(fx):return fx.kind=="mark_burst"),"A Mark Burst creates visible feedback")

func archer_cases()->void:
	var r=active(1,"deep_freeze")
	var e:=one_foe(r,96.)
	tap("fury")
	steps(r,25)
	ck(is_equal_approx(e.root_total,1.65) and e.rooted>0.0,"Real frost impact roots for +0.45 sec")
	r=active(1,"shatter")
	e=one_foe(r,96.)
	r.rng.seed=204
	tap("attack")
	steps(r,25)
	var base:float=10000.-e.hp
	e.hp=10000.
	e.rooted=3.
	r.hit_cd=0.
	r.rng.seed=204
	tap("attack")
	steps(r,25)
	ck(base>0.0 and is_equal_approx(10000.-e.hp,base*1.35),"Basic arrow deals +35 percent to rooted foe")
	r=active(1,"sharp_volley")
	e=one_foe(r,96.)
	tap("mark")
	steps(r,8)
	ck(r.arrows.size()==3 and is_equal_approx(r.arrows[0].damage,Run.VOLLEY_DAMAGE*1.20),"All live volley arrows carry enhanced damage")
	r=active(1,"cold_focus")
	e=one_foe(r)
	r.mana=10.
	steps(r,60)
	ck(is_equal_approx(r.mana,10.+r.stats().mana_regen+3.0),"MP regeneration applied per second")
	r=active(1,"recover_arrow")
	e=one_foe(r,96.)
	r.mana=10.
	tap("attack")
	steps(r,25)
	ck(e.hp<10000. and is_equal_approx(r.mana,13.+r.stats().mana_regen*25./60.),"Actual basic arrow hit refunds mana once")

func butcher_cases()->void:
	var r=active(2,"heavy_hook")
	var e:=one_foe(r,165.)
	tap("fury")
	steps(r,48)
	ck(is_equal_approx(10000.-e.hp,96.*1.30),"Hook damage passive applied on live chain contact")
	r=active(2,"meat_cleave")
	e=one_foe(r)
	tap("mark")
	steps(r,12)
	ck(is_equal_approx(10000.-e.hp,145.*1.25),"Cleave damage passive applied on its animated strike")
	r=active(2,"butcher_feast")
	e=one_foe(r,52.,1.)
	r.hp=r.max_hp*.5
	var before:float=r.hp
	tap("mark")
	steps(r,18)
	ck(is_equal_approx(r.hp-before,r.max_hp*.12+r.hp_regen()*.30),"Cleave kill heals Butcher")
	r.enter_stage()
	e=one_foe(r,52.,1.)
	r.hit_cd=0.
	before=r.hp
	tap("attack")
	steps(r,20)
	ck(is_equal_approx(r.hp-before,r.hp_regen()/3.),"Ordinary kill cannot trigger Butcher Feast")
	r=active(2,"iron_hide")
	e=one_foe(r)
	e.damage_min=100.
	e.damage_max=100.
	before=r.hp
	r.take_hit(e)
	ck(is_equal_approx(before-r.hp,85.0),"Incoming combat hit is reduced by 15 percent")
	r=active(2,"swift_chain")
	e=one_foe(r,165.)
	tap("fury")
	steps(r,48)
	ck(e.hp<10000. and is_equal_approx(r.cooldowns[0],6.0-.8-1.5),"Successful live hook refunds 1.5 sec exactly once")

func exercise()->void:
	a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.set_process(false)
	a.soundscape.set_muted(true)
	await process_frame
	drafts()
	hunter_cases()
	archer_cases()
	butcher_cases()
	a.queue_redraw()
	await process_frame
	print("Hero passive gameplay: %d checks, %d failures."%[checks,failures])
	a.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
