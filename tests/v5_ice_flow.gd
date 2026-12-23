extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run = preload("res://game/run_model.gd")
const Unlocks = preload("res://game/hero_unlocks.gd")
var problems := PackedStringArray()
var trials := 0

func _initialize() -> void: call_deferred("exercise")

func check(v: bool, label: String) -> void:
	trials += 1
	if not v:
		problems.append(label)
		push_error(label)

func tap(view, spot: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=1
	event.position=view.get_global_transform_with_canvas()*(spot)
	event.pressed=true
	view._input(event)
	event.pressed=false
	view._input(event)

func go_to_gate(view) -> void:
	view.model.p=Vector2(view.model.gate_x(),Run.FLOOR)
	tap(view,view.GATE.get_center())
	check(PassiveFixture.on_arena(view),"Choose real passive to continue to the upcoming shop")

func exercise() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	# This historical fixture asserts the original shop prices and restrictions.
	view.model=Run.new()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	view.set_physics_process(false)
	var unlocks = view.hero_unlocks
	unlocks.save_path="user://test_badgame_progress_%d.cfg" % OS.get_process_id()
	unlocks.load_saved()
	var r = view.model
	check(not unlocks.archer_unlocked,"New save locks Drow")
	check(not unlocks.record_ice_victory(r),"No unlock from menu")
	tap(view,view.home_art.action_rect(0).get_center())
	tap(view,view.HERO_PICK[1].get_center())
	check(view.overlay=="heroes" and r.state=="menu","Locked Drow is not selectable through touch")
	tap(view,view.HERO_PICK[0].get_center())
	tap(view,view.item_rect(0).get_center())
	tap(view,view.GUIDEBACK.get_center())
	check(r.state=="combat" and r.stage==0 and r.shop.equipment==["edge"],"Hunter starts with a normal prep purchase")
	# Fixture at completed checkpoints; the boss fight below uses actual simulation.
	r.foes.clear()
	r.shop.add_gold(70)
	go_to_gate(view)
	check(r.state=="preparing" and r.pending_stage==1,"Plain opens the normal cave shop")
	tap(view,view.item_rect(1).get_center())
	tap(view,view.GUIDEBACK.get_center())
	check(r.stage==1 and r.shop.equipment==["edge","heart"],"Cave starts with earlier items retained")
	r.harm(r.foes.back(),10000.0)
	r.advance(1.0/60.0,0.0,false)
	r.shop.add_gold(65)
	go_to_gate(view)
	check(r.stage==1 and r.pending_stage==2 and r.state=="preparing" and view.overlay=="shop","Ice gate opens a third preparation phase, not immediate combat")
	check(not unlocks.record_ice_victory(r),"Clearing both ordinary levels does not unlock Archer")
	check(not r.buy("boots") and not r.upgrade_item("boots"),"Ice shop refuses new gear and unowned upgrades")
	var one: float = r.shop.bonus("damage")
	var gold: int = r.shop.gold
	var quoted_cost: int = r.shop.upgrade_cost("edge")
	check(view.page_items().size()==2,"Ice shop cards show only previously owned equipment")
	tap(view,view.item_rect(0).get_center())
	check(r.shop.is_upgraded("edge") and not r.upgrade_item("edge"),"Touch upgrades owned equipment exactly once")
	check(r.shop.bonus("damage")>one and r.shop.gold==gold-quoted_cost,"Upgrade improves stats and charges exact gold once")
	tap(view,view.SHOP_TABS[1].get_center())
	var money_before_drink:int=r.shop.gold
	check(view.page_items().size()==3,"Consumables tab opens in late preparation")
	tap(view,view.item_rect(1).get_center())
	check(r.shop.consumables==["mana_potion"] and r.shop.gold==money_before_drink-10,"Real touch buys mana potion at ordinary → ice camp")
	tap(view,view.GUIDEBACK.get_center())
	check(r.stage==2 and r.state=="combat" and r.shop.is_upgraded("edge"),"Ice level opens only after confirmation and preserves upgrade")
	var boss: Dictionary={}
	var last_other := 0.0
	for e in r.foes:
		if e.get("is_boss",false): boss=e
		else: last_other=maxf(last_other,float(e.x))
	check(not boss.is_empty() and float(boss.get("x",0.0))>last_other+160.0,"Actual Drow boss spawns in the far clearing")
	if not boss.is_empty():
		r.foes.assign([boss])
		r.p=Vector2(boss.x-92.0,Run.FLOOR)
		var hp0: float = boss.hp
		var seen_arrow := false
		var jumps:=0
		for i in range(3300):
			var distance:float=float(boss.x)-r.p.x
			r.face=1 if distance>=0.0 else -1
			# The strengthened boss punishes standing still and soaking every
			# volley. Enter melee range, and jump during the visible wind-up
			# after the arrow direction has locked to the previous footing.
			if r.grounded and boss.wind>0.0 and boss.wind<.24:
				r.jump()
				jumps+=1
			if absf(distance)>94.0: view.held[99]="right" if distance>0.0 else "left"
			else: view.held.erase(99)
			r.ability(0)
			r.ability(1)
			r.attack()
			view._physics_process(1.0/60)
			seen_arrow=seen_arrow or not r.bolts.is_empty()
			if r.state!="combat" or r.boss_defeated: break
		view.held.erase(99)
		check(jumps>0,"Fight uses normal jump to avoid locked arrow shots")
		check(seen_arrow,"Drow boss telegraphs and fires real hostile projectiles")
		check(r.state=="combat" and r.boss_defeated and r.gate_open() and boss.hp<hp0,"Actual damaging combat defeats boss and completes level")
	check(unlocks.archer_unlocked,"Victory unlocks Archer in current session")
	var reload = Unlocks.new()
	reload.save_path=unlocks.save_path
	reload.load_saved()
	check(reload.archer_unlocked,"Archer remains unlocked after reloading the saved profile")
	if reload.archer_unlocked: DirAccess.remove_absolute(ProjectSettings.globalize_path(unlocks.save_path))
	print("BADGAME v5 Ice campaign: %d checks, %s" % [trials,problems])
	quit(0 if problems.is_empty() else 1)
