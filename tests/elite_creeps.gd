extends SceneTree
# Action ownership, deterministic affixes, real encounter draw and touch input.
const Run:=preload("res://game/run_model.gd")
const Rule:=preload("res://game/elite_creeps.gd")
const Ink:=preload("res://game/elite_ink.gd")
const DT:=1.0/60.0
var checks:=0
var bad:=0

func _initialize()->void: call_deferred("exercise")

func ck(value:bool,what:String)->void:
	checks+=1
	if not value:
		bad+=1
		if bad<=16: push_error(what)

func record(r)->Array:
	var roster:Array=[]
	for e:Dictionary in r.foes:
		if Rule.kind(e)!="": roster.append([e.combat_id,e.elite,e.elite_phase])
	return roster

func deterministic()->void:
	var seen:= {}
	var r=Run.new()
	for seed in 36:
		r.setup_run(0,seed)
		var rng_state:int=r.rng.state
		for stage in 4:
			r.stage=stage
			var base:String=var_to_str(r.world.chunks(stage))
			r.enter_stage()
			var first:=record(r)
			ck(r.rng.state==rng_state and base==var_to_str(r.world.chunks(stage)),"elite tag selection never touches combat RNG or map rooms")
			ck(first.size()==Rule.MAX_PER_STAGE[stage] and r.foes.size()==r.world.enemies(stage).size(),"bounded late elites and unchanged spawn count")
			var used:Dictionary={}
			for e:Dictionary in r.foes:
				var affix:=Rule.kind(e)
				if affix=="": continue
				seen[affix]=true
				ck(not used.has(affix) and not e.is_boss and e.combat_id>0 and e.x>=560.0,"non-boss late placement without repeated affix")
				used[affix]=true
			r.enter_stage()
			ck(first==record(r),"same stage, seed and eligible spawn ordering recover the same elites")
	ck(seen.size()==5,"five transparent affix types occur across seeded runs")
	for asset:Texture2D in Ink.ART.values():
		var tex:=asset.get_image()
		ck(tex!=null and not tex.is_empty() and tex.get_pixel(0,0).a<=.25,"approved PNG loaded with transparent background")

func setup(r,affix:String,which:int=0)->Dictionary:
	r.start(which,811)
	var e:Dictionary=r.foes[0]
	r.foes.assign([e])
	r.combat_solids.clear()
	e.x=245.0
	e.y=421.0
	e.home=e.x
	e.home_y=e.y
	e.sprite="creature_mole"
	e.style="dig"
	e.hover=0.0
	e.speed=0.0
	e.cooldown=100.0
	e.hp=1000.0
	e.max_hp=1000.0
	e.damage_min=40.0
	e.damage_max=40.0
	r.p=Vector2(189,421)
	r.grounded=true
	var gold:int=e.gold
	var xp:int=e.xp
	Rule.appoint(e,affix)
	Rule.appoint(e,affix) # tag discovery never stacks bonuses
	ck(e.gold==gold+Rule.GOLD_BONUS and e.xp==xp+roundi(xp*Rule.XP_BONUS_SCALE),"elite carries bounded bonus reward once")
	return e

func tick(r,n:int)->void:
	for i in n: r.advance(DT,0.0,false)

func verified_combat_math()->void:
	var r=Run.new()
	var vampire:=setup(r,"vampire")
	vampire.hp=400.
	r.take_hit(vampire)
	ck(is_equal_approx(vampire.hp,400.+40.*Rule.VAMP_FRACTION),"heal based on actual health lost")
	var before:float=vampire.hp
	r.take_hit(vampire)
	ck(vampire.hp==before,"no healing through player i-frames")
	r.immunity=0.0
	r.hp=6.0
	r.take_hit(vampire)
	ck(r.hp==0.0 and is_equal_approx(vampire.hp,before+6.*Rule.VAMP_FRACTION),"overkill HP loss is capped at available health")
	var ward:=setup(r,"shield")
	ward.marked=1.0
	ward.mark_bonus=.4
	r.harm(ward,100.)
	ck(is_equal_approx(ward.hp,1000.-140.*Rule.SHIELD_DAMAGE),"shield reduces marked damage but not to zero")
	r.elapsed=Rule.SHIELD_ACTIVE+.01
	r.harm(ward,100.,false)
	ck(is_equal_approx(ward.hp,1000.-140.*Rule.SHIELD_DAMAGE-100.),"shield has a genuine damage opening")
	r.elapsed=Rule.SHIELD_PERIOD+.1
	ck(Rule.shield(ward,r.elapsed),"shield returns on a bounded period, not on permanent mitigation")
	var rage:=setup(r,"rage")
	rage.hp=300.
	r.take_hit(rage)
	ck(is_equal_approx(r.hp,r.max_hp-40.*Rule.RAGE_DAMAGE),"low-HP rage buffs real contact damage")
	rage.speed=90.0
	var old:float=rage.x
	r.foe_walk(rage,360.,.1)
	ck(is_equal_approx(float(rage.x)-old,9.*Rule.RAGE_SPEED),"rage movement speed affects actual walking")
	var p:=setup(r,"vampire")
	r.foes.clear()
	p.hp=60.
	r.take_hit(p)
	ck(p.hp==60.,"stale projectile cannot heal a despawned vampire")

func verified_blasts()->void:
	var r=Run.new()
	var e:=setup(r,"blast")
	r.harm(e,2000.,false)
	tick(r,1)
	ck(r.elites.blasts.size()==1 and r.hp==r.max_hp,"explosive kill starts visible, non-damaging warning")
	tick(r,43)
	ck(r.hp==r.max_hp,"roughly 0.8 seconds to get away")
	tick(r,12)
	ck(r.hp<r.max_hp-45.,"staying in the visible radius does damage")
	tick(r,40)
	ck(r.elites.blasts.is_empty(),"explosion resolves once then disappears")
	e=setup(r,"blast")
	r.harm(e,2000.,false)
	tick(r,1)
	r.p.x=101.0
	tick(r,75)
	ck(r.hp==r.max_hp,"stepping out of the radius dodges death blast")
	e=setup(r,"blast")
	r.combat_solids.append(Rect2(214,282,11,139))
	r.harm(e,2000.,false)
	tick(r,75)
	ck(r.hp==r.max_hp,"death blast cannot damage through solid cover")
	e=setup(r,"blast")
	e.hp=0.0
	tick(r,1)
	ck(r.elites.blasts.is_empty(),"unattributed removal is not an explosion")

func get_add(r)->Dictionary:
	for e:Dictionary in r.foes:
		if e.get("elite_add",false): return e
	return {}

func verified_summoner()->void:
	var r=Run.new()
	var owner:=setup(r,"summon")
	owner.elite_next_summon=0.0
	owner.alert=true
	owner.aggro_time=50.0
	tick(r,1)
	ck(r.elites.summons.has(owner.combat_id) and get_add(r).is_empty(),"summon portal is telegraphed before it spawns a helper")
	tick(r,42)
	var add:=get_add(r)
	ck(not add.is_empty() and add.elite_owner==owner.combat_id and Rule.kind(add).is_empty(),"summoned add does not inherit elite behavior")
	if add.is_empty(): return
	ck(add.combat_id!=owner.combat_id and add.gold==0 and add.xp==0,"helper identity avoids duplicate targets and farming")
	var first_id:int=add.combat_id
	tick(r,280)
	add=get_add(r)
	ck(not add.is_empty() and add.combat_id==first_id and owner.elite_summons==1,"one active add per owner even after nominal recast")
	var gold:int=r.shop.gold
	var xp:int=r.xp
	var kills:int=r.kills
	r.hp=300.
	r.harm(add,600.,false)
	tick(r,1)
	ck(r.shop.gold==gold and r.xp==xp and r.kills==kills and r.hp<301.,"killing summons gives no XP/gold/kill-sustain")
	tick(r,44)
	add=get_add(r)
	ck(not add.is_empty() and add.combat_id!=first_id and owner.elite_summons==2,"may call exactly one replacement after cooldown")
	if add.is_empty(): return
	r.harm(add,600.,false)
	tick(r,370)
	ck(get_add(r).is_empty() and r.elites.summons.is_empty(),"hard cap prevents farming an endless series")
	owner=setup(r,"summon")
	owner.elite_next_summon=0.0
	owner.alert=true
	owner.aggro_time=50.0
	tick(r,45)
	ck(not get_add(r).is_empty(),"tether fixture created an active helper")
	r.harm(owner,2000.,false)
	tick(r,1)
	ck(r.foes.is_empty() and r.gate_open() and r.elites.summons.is_empty(),"owner death clears tether on the same tick; no additional gate requirement")

func touch(a,pt:Vector2,pressed:bool,index:int=0)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=root.get_final_transform()*a.get_global_transform_with_canvas()*pt
	e.pressed=pressed
	root.push_input(e,false)

func tap(a,pt:Vector2,index:int=0)->void:
	touch(a,pt,true,index)
	touch(a,pt,false,index)

func paint(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func exercise()->void:
	deterministic()
	verified_combat_math()
	verified_blasts()
	verified_summoner()
	# UI/production path: physical window touch -> Play -> Hero -> Shop -> Arena
	# and cause an actual player attack, then evade the on-death effect.
	root.size=Vector2i(1600,720)
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	var draws:=[0]
	a.draw.connect(func():draws[0]+=1)
	await paint(a)
	var vp:=root.get_visible_rect()
	a.layout_view(vp,vp.grow_individual(-108,-11,-13,-10))
	tap(a,a.home_art.action_rect(0).get_center())
	tap(a,a.HERO_PICK[0].get_center())
	ck(a.model.state=="preparing","touch opens real pre-match shop")
	tap(a,a.SHOP_START.get_center())
	ck(a.model.state=="combat" and record(a.model).size()==1,"real first stage renders with seeded elite rules")
	var victim:=setup(a.model,"blast")
	victim.hp=35.0
	a.cam=0.0
	await paint(a)
	touch(a,a.hud_control_rect("attack").get_center(),true,8)
	for i in 12: a._physics_process(DT)
	touch(a,a.hud_control_rect("attack").get_center(),false,8)
	ck(a.model.elites.blasts.size()==1 and a.model.foes.is_empty(),"real Attack touch kills elite and activates new warning")
	await paint(a)
	var left:Vector2=a.hud_control_rect("left").get_center()
	touch(a,left,true,8)
	for i in 45: a._physics_process(DT)
	touch(a,left,false,8)
	ck(a.model.hp==a.model.max_hp,"real movement touch dodges telegraphed blast")
	await paint(a)
	ck(draws[0]>=4,"real Arena drew both elite badge and delayed effect states")
	a.queue_free()
	await process_frame
	print("Elite creeps: %d checks, %d failures." %[checks,bad])
	quit(0 if bad==0 else 1)
