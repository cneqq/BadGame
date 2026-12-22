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
	a.queue_free()
	await process_frame
	print("Next shop production input, effects and images: %d checks; %d failures."%[checks,failures])
	quit(0 if failures==0 else 1)
