extends SceneTree
# Regular Android-style arena event path; only the completed plains are a fixture.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run = preload("res://game/run_model.gd")
var failures := PackedStringArray()
var checks := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func tap(view, spot: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position=view.get_global_transform_with_canvas()*(spot)
	event.pressed = true
	view._input(event)
	event.pressed = false
	view._input(event)

func key(view, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	view._input(event)

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	# This historical fixture asserts the original shop prices and restrictions.
	view.model=Run.new()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.set_physics_process(false)
	var r = view.model
	tap(view,view.home_art.action_rect(0).get_center())
	tap(view,view.HERO_PICK[0].get_center())
	check(r.state=="preparing" and r.pending_stage==0 and view.overlay=="shop","Hero opens prep shop instead of starting fight")
	check(r.foes.is_empty() and r.shop.gold==Run.START_GOLD,"First shop has supplies budget before spawning any foe")
	for i in range(60): view._physics_process(1.0/60)
	check(r.elapsed==0.0,"Combat does not tick in initial shop")
	tap(view,view.item_rect(0).get_center())
	check(r.shop.equipment==["edge"] and r.shop.gold==Run.START_GOLD-18,"Real first shop touch buys a damage item once")
	tap(view,view.item_rect(1).get_center())
	check(r.shop.equipment==["edge"],"Cannot buy gear without the gold")
	tap(view,view.GUIDEBACK.get_center())
	check(r.state=="combat" and r.stage==0 and r.pending_stage==-1 and r.foes.size()==12 and view.overlay=="","Continue button spawns first level and keeps the item")
	r.shop.add_gold(80)
	var money: int = r.shop.gold
	key(view,KEY_B)
	tap(view,Vector2(760,33)) # old combat shop region, now inert gold text
	check(view.overlay=="" and not r.buy("heart") and r.shop.gold==money,"Combat rejects former shop controls and direct purchase")
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	check(r.gate_open() and r.foes.size()==12 and r.state=="combat","Plains portal is usable with the optional encounters still alive")
	r.gain_xp(35)
	var level: int = r.level
	tap(view,view.GATE.get_center())
	check(PassiveFixture.on_arena(view),"Portal choice opens second shop")
	check(r.state=="preparing" and r.pending_stage==1 and view.overlay=="shop" and r.stage==0,"Portal opens the second shop without clearing or entering the cave")
	key(view,KEY_ESCAPE)
	check(r.state=="preparing" and view.overlay=="shop" and view.shop_exit_confirm,"Escape offers leaving, never auto-starts cave")
	tap(view,view.SHOP_EXIT_STAY.get_center())
	check(r.state=="preparing" and not view.shop_exit_confirm,"Stay returns to equipment selection")
	tap(view,view.item_rect(1).get_center())
	tap(view,view.SHOP_TABS[1].get_center())
	tap(view,view.item_rect(0).get_center())
	check(r.shop.equipment==["edge","heart"] and r.shop.consumables==["health_potion"],"Second shop buys armour and a consumable")
	check(r.use_item(0)==Vector2i.ZERO and r.shop.stack_count(0)==1,"No potion is consumed in shop")
	tap(view,view.GUIDEBACK.get_center())
	check(r.state=="combat" and r.stage==1 and r.level==level and r.shop.equipment.size()==2 and r.shop.consumables.size()==1 and r.max_hp>r.stats().hp,"Cave inherits level, items, and boosted health")
	check(not r.begin_prepared_stage(),"Cannot restart the cave through a stale confirm")
	r.hp=r.max_hp-160.0
	tap(view,view.slot_rect(0).get_center())
	check(r.hp==r.max_hp and r.shop.equipment.size()==2 and r.shop.consumables.is_empty(),"Bought potion is still available in cave combat")
	print("BADGAME v5 prep shop: %d checks, %s" % [checks,failures])
	quit(0 if failures.is_empty() else 1)
