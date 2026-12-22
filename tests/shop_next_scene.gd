extends SceneTree
# Drive the production Arena and shop through the same screen-touch controls.
const Next := preload("res://game/shop_next.gd")
const Run := preload("res://game/run_model.gd")
const TreeInk := preload("res://game/shop_tree_ink.gd")
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
const DT:=1.0/60.0
var checks:=0
var failures:=0
var draws:=0

func _initialize()->void: call_deferred("_exercise")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func tap(a,pt:Vector2)->void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=a.get_global_transform_with_canvas()*pt
	e.pressed=true
	a._input(e)
	e.pressed=false
	a._input(e)

func transit(a)->void:
	var r=a.model
	if r.stage>0:
		for e in r.foes:
			if e.get("is_boss",false) and not e.get("mini_boss",false):
				r.harm(e,999999.0,false)
				a._physics_process(DT)
				break
	r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
	tap(a,a.GATE.get_center())
	ck(Draft.on_arena(a),"production portal and passive open the next shop")

func complete_draw(a)->void:
	var before:=draws
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>before,"real headless Arena draws")

func key(a,code:Key,echo:bool=false)->void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	e.echo=echo
	a._input(e)

func boots(a)->void:
	var r=a.model
	a.begin(0)
	r.shop.add_gold(170)
	tap(a,a.PAGE_RIGHT.get_center())
	tap(a,a.item_rect(0).get_center())
	ck(r.shop.item_tier("boots")==1,"boots bought from real second-page card")
	tap(a,a.SHOP_START.get_center())
	transit(a)
	tap(a,a.SHOP_START.get_center())
	transit(a)
	tap(a,a.PAGE_RIGHT.get_center())
	tap(a,a.item_rect(0).get_center())
	tap(a,TreeInk.action_rect(1).get_center())
	ck(r.shop.bonus("speed")==60,"II boots applies real speed bonus")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.SHOP_START.get_center())
	transit(a)
	tap(a,a.PAGE_RIGHT.get_center())
	tap(a,a.item_rect(0).get_center())
	tap(a,TreeInk.action_rect(3).get_center())
	ck(r.has_gear_dash() and r.shop.bonus("speed")==0,"boots alternate grants movement, not II movement speed")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.SHOP_START.get_center())
	var blocker:Dictionary={}
	for e in r.foes:
		if e.hover==0.0 and not e.is_boss:
			blocker=e
			break
	ck(not blocker.is_empty(),"night has actual grounded creature for dash-contact check")
	r.foes.assign([blocker])
	blocker.x=263.0
	blocker.home=263.0
	blocker.y=r.floor_y_at(263.0)
	blocker.home_y=blocker.y
	blocker.rooted=30.0
	blocker.cooldown=30.0
	r.rocks().clear()
	r.p=Vector2(185.0,r.floor_y_at(185.0))
	for _i in range(60): r.move(DT,1,0)
	ck(r.p.x<250.0,"ordinary walking cannot pass through one living grounded creep")
	r.p=Vector2(185.0,r.floor_y_at(185.0))
	tap(a,a.hud_control_rect("right").get_center())
	ck(not r.gear_dash_active(),"first isolated tap does not start dash")
	a._physics_process(.06)
	tap(a,a.hud_control_rect("right").get_center())
	ck(r.gear_dash_active() and is_equal_approx(r.gear_dash.cooldown_left(r.elapsed),4.0),"double direction touch starts four-second cooldown")
	var x: float=r.p.x
	for i in range(13): a._physics_process(DT)
	ck(absf(r.p.x-x-140.0)<.01 and not r.gear_dash_active(),"normal mover travels exactly 140 and ends dash")
	ck(r.p.x>blocker.x+40.0,"dash crosses the blocking creature without changing its occupancy")
	r.foes.clear()
	ck(r.effects.any(func(e):return e.kind=="gear_dash"),"dash has actual trail draw data")
	await complete_draw(a)
	r.gear_dash.reset()
	r.p=Vector2(185.0,r.floor_y_at(185.0))
	r.rocks().append(Rect2(255.0,265.0,12.0,160.0))
	key(a,KEY_D)
	key(a,KEY_D,true)
	ck(not r.gear_dash_active(),"held-key echo is not a second dash press")
	a._physics_process(.08)
	key(a,KEY_D)
	ck(r.gear_dash_active(),"separate keyboard press starts dash")
	var before:float=r.hp
	r.immunity=0.0
	r.take_hit({"hp":0.0,"mana":0.0,"style":"fixture","damage_min":20.0,"damage_max":20.0})
	ck(is_equal_approx(before-r.hp,20.0),"dash never grants invulnerability")
	for i in range(13): a._physics_process(DT)
	ck(absf(r.p.x-(255.0-Run.PLAYER_HALF))<.01 and not r.gear_dash_active(),"real mover stops against solid rock boundary")
	r.gear_dash.reset()
	r.rocks().clear()
	r.p=Vector2(185.0,350.0)
	r.v=Vector2.ZERO
	r.grounded=false
	tap(a,a.hud_control_rect("left").get_center())
	a._physics_process(DT)
	tap(a,a.hud_control_rect("left").get_center())
	for i in range(9): a._physics_process(DT)
	ck(r.p.x<95.0 and r.p.y>350.0 and not r.grounded,"mid-air dash retains original gravity")

func _exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func(): draws+=1)
	tap(a,a.home_art.action_rect(0).get_center())
	tap(a,a.HERO_PICK[0].get_center())
	var r=a.model
	ck(a.overlay=="shop" and r.next_shop and r.shop.gold==20,"production shop goes live on enter; purse remains 20")
	ck(a.page_items().size()==4 and a.page_limit()==1,"all four gear choices, two pages")
	await complete_draw(a)
	tap(a,a.item_rect(0).get_center())
	ck(r.shop.equipment.is_empty() and r.shop.gold==20,"unaffordable I remains unavailable")
	tap(a,Vector2(122,195))
	ck(a.shop_preview_id=="edge" and r.shop.gold==20,"card art opens branches without spending")
	await complete_draw(a)
	tap(a,TreeInk.action_rect(1).get_center())
	ck(r.shop.gold==20 and r.shop.item_tier("edge")==0,"cannot skip purchase or unlock level")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.SHOP_TABS[1].get_center())
	ck(a.page_items().size()==5,"five consumables in actual tab")
	tap(a,a.item_rect(1).get_center())
	ck(r.shop.consumables==["mana_potion"] and r.shop.gold==0,"potion costs exactly 20 through touch")
	tap(a,a.SHOP_START.get_center())
	ck(r.state=="combat","normal Start goes to actual combat")
	transit(a)
	tap(a,a.SHOP_START.get_center())
	ck(r.stage==1 and r.shop.equipment.is_empty(),"quick early start with no equipment stays possible")
	transit(a)
	r.shop.add_gold(350) # Affordability fixture; production gold faucets untouched.
	tap(a,a.item_rect(0).get_center())
	tap(a,a.item_rect(1).get_center())
	ck(r.shop.equipment==["edge","heart"] and r.shop.item_tier("edge")==1,"buy both I passives in late preparation")
	tap(a,a.item_rect(0).get_center())
	var before:int=r.shop.gold
	tap(a,TreeInk.action_rect(1).get_center())
	ck(r.shop.item_tier("edge")==2 and r.shop.gold==before-45 and r.shop.bonus("damage")==18,"tier II activation via touch")
	tap(a,TreeInk.action_rect(3).get_center())
	ck(r.shop.item_tier("edge")==2 and r.shop.gold==before-45,"branch not allowed before fourth stage")
	tap(a,TreeInk.BACK.get_center())
	tap(a,a.item_rect(1).get_center())
	tap(a,TreeInk.action_rect(1).get_center())
	ck(r.max_hp==r.stats().hp+180 and is_equal_approx(r.hp_regen(),r.stats().hp_regen*1.50),"II heart increases real HP and base regen")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.SHOP_START.get_center())
	transit(a)
	tap(a,a.item_rect(0).get_center())
	await complete_draw(a)
	before=r.shop.gold
	tap(a,TreeInk.action_rect(3).get_center())
	ck(r.shop.gold==before-65 and r.shop.item_branch("edge")==Next.ALTERNATE and r.shop.bonus("damage")==0,"alternate from tree is terminal and replaces base damage")
	tap(a,TreeInk.action_rect(2).get_center())
	ck(r.shop.gold==before-65 and r.shop.item_branch("edge")==Next.ALTERNATE,"competing branches cannot both charge")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.item_rect(1).get_center())
	r.hp=65.0
	tap(a,TreeInk.action_rect(3).get_center())
	ck(r.max_hp==r.stats().hp and r.hp==65.0 and is_equal_approx(r.hp_regen(),r.stats().hp_regen),"Stone heart replaces II HP without harming hero or retaining regen")
	tap(a,TreeInk.CLOSE.get_center())
	tap(a,a.SHOP_TABS[1].get_center())
	tap(a,a.PAGE_RIGHT.get_center())
	tap(a,a.item_rect(0).get_center())
	ck(r.shop.consumables.has("haste_potion"),"rage is bought from real second-page card")
	tap(a,a.item_rect(1).get_center())
	ck(not r.shop.consumables.has("guard_potion"),"third supply cannot overflow keeper")
	tap(a,a.SHOP_START.get_center())
	r.foes.clear()
	tap(a,a.slot_rect(1).get_center())
	ck(r.haste_left==10.0 and r.fury==0.0 and r.shop.consumables==["mana_potion"],"rage slot activates different timed effect from hero skill")
	r.hp=r.max_hp # Isolate potion from the low-HP Hunter passive.
	r.attack()
	ck(is_equal_approx(r.hit_cd,.56/1.35),"rage speeds up real basic attacks")
	# Incoming reductions compose; each multiplies remaining, not max or overdose.
	r.immunity=0.0
	r.guard_left=8.0
	r.guard_scale=.40
	var hp:float=r.hp
	r.take_hit({"hp":0.0,"mana":0.0,"style":"fixture","damage_min":100.0,"damage_max":100.0})
	ck(is_equal_approx(hp-r.hp,48.0),"Stone heart + potion subtract 20% and 40% of remaining damage")
	for i in range(600): r.advance(DT,0.0,false)
	ck(r.haste_left<.000001 and r.guard_left<.000001,"timers expire using active combat time")
	var targets=Run.new(true)
	targets.start(0,32)
	targets.shop.add_gold(500)
	ck(targets.shop.buy("well") and targets.shop.upgrade("well") and targets.shop.upgrade("well",3,2,Next.ALTERNATE),"fixture obtains absorption")
	var e:Dictionary=targets.foes[0]
	targets.mana=10.0
	e.hp=5.0
	targets.harm(e,100.0,true,"blood_mark")
	ck(is_equal_approx(targets.mana,11.0),"absorption refunds 20% of health actually removed, not overkill")
	e=targets.foes[1]
	var m:float=targets.mana
	targets.harm(e,50.0,true,"attack")
	ck(targets.mana==m,"regular attacks never trigger absorption")
	ck(a.shop_art_cache.size()>=8,"game/hud actually load original catalog and upgrade PNGs; not placeholders only")
	var vamp=Run.new(true)
	vamp.start(0,32)
	vamp.shop.add_gold(150)
	vamp.shop.buy("edge")
	vamp.shop.upgrade("edge")
	vamp.shop.upgrade("edge",3,2,Next.ALTERNATE)
	vamp.hp=100.0
	var last:Dictionary=vamp.foes[0]
	last.hp=6.0
	vamp.harm(last,500.0,true,"attack")
	ck(is_equal_approx(vamp.hp,101.2),"lifesteal caps to real basic damage, excluding overkill")
	await boots(a)
	a.queue_free()
	await process_frame
	print("Next shop production input, effects and images: %d checks; %d failures."%[checks,failures])
	quit(0 if failures==0 else 1)
