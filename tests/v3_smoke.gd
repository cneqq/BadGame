extends SceneTree
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run = preload("res://game/run_model.gd")
var errors: Array[String] = []

func _initialize() -> void: call_deferred("test_update")
func check(condition: bool,label: String) -> void:
	if not condition:
		errors.append(label)
		push_error(label)

func touch(view,id: int,xy: Vector2,down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id
	event.position=view.get_global_transform_with_canvas()*(xy)
	event.pressed=down
	view._input(event)

func tap(view,xy: Vector2) -> void:
	touch(view,0,xy,true)
	touch(view,0,xy,false)

func field_aid(r) -> void:
	if r.stage!=1 or r.hp>=r.max_hp-145: return
	var idx: int = r.shop.consumables.find("health_potion")
	if idx>=0: r.use_item(idx)

func drive(view,dest: Vector2,ticks: int=1400) -> bool:
	var r = view.model
	for t in range(ticks):
		if absf(r.p.x-dest.x)<17.0 and absf(r.p.y-dest.y)<2.0 and r.grounded: return true
		var axis := signf(dest.x-r.p.x) if absf(dest.x-r.p.x)>10 else 0.0
		if axis != 0 and r.grounded:
			for rock in r.rocks():
				var entry: float = rock.position.x if axis>0 else rock.end.x
				var distance: float = (entry-r.p.x)*axis
				if distance>0 and distance<43 and r.p.y>rock.position.y+2:
					r.jump()
		field_aid(r)
		if r.stage==1:
			r.ability(0)
			r.ability(1)
		r.advance(1.0/60,axis,true)
		if r.state!="combat": return false
	return false

func climb(view,up: bool,frames: int=60) -> void:
	var pt: Vector2 = view.layout.rect_for("jump" if up else "drop").get_center()
	touch(view,4,pt,true)
	for i in range(frames): view._physics_process(1.0/60)
	touch(view,4,pt,false)

func terrain_sign(r) -> String:
	return str([r.width(),r.rocks(),r.ladders(),r.scaffolds(),r.props(),r.world.enemies(r.stage)])

func place_at_open_encounter(r,enemy: Dictionary) -> void:
	# Insert outside solids/same-deck: a literal x-62 can spawn the fixture inside
	# a generated rock, which correctly blocks both attacks in v4.
	for step in [-65.0,65.0,-96.0,96.0,-36.0,36.0,0.0]:
		var at := Vector2(enemy.x+step,enemy.y)
		var blocked := false
		for stone in r.rocks():
			if at.y > stone.position.y + 0.05 and at.y-55 < stone.end.y and at.x+19 > stone.position.x and at.x-19 < stone.end.x:
				blocked=true; break
		if blocked or not r.clear_line(at-Vector2(0,35),r.foe_center(enemy)): continue
		var supported : bool = (at.y>=Run.FLOOR-.05)
		for deck in r.scaffolds()+r.rocks():
			if absf(at.y-deck.position.y)<.06 and at.x>=deck.position.x and at.x<=deck.end.x:
				supported=true;break
		if not supported: continue
		r.p=at
		r.v=Vector2.ZERO
		r.climbing=false
		r.grounded=true
		return

func test_generated_route(view,seed_value: int,which: int) -> void:
	var r = view.model
	r.start(which,seed_value)
	var expected: int = r.total()
	check(r.world.run_seed==seed_value and expected>=9,"Generated level size and seed")
	check(r.props().size()>5,"Decorative structures on generated plain")
	var seen_ladder := false
	for l in r.ladders():
		if absf(l.end.y-Run.FLOOR)>1: continue
		var target := Vector2(l.get_center().x,l.end.y)
		if drive(view,target):
			climb(view,true)
			seen_ladder = absf(r.p.y-l.position.y)<.05 and r.grounded
			if seen_ladder: climb(view,false)
			break
	check(seen_ladder,"Reach generated plains ladder on foot and stand on tier (seed %d)" % seed_value)
	for i in range(2):
		var expected_here: int = r.total()
		# Each enemy is defeated with normal attacks, without modifying its life.
		# Place the hero beside subsequent enemies to keep the runtime fixture short.
		for foe in r.foes.duplicate():
			if r.state!="combat": break
			place_at_open_encounter(r,foe)
			r.face=1
			for turn in range(1500):
				if turn == 650 and r.foes.has(foe): place_at_open_encounter(r,foe)
				if r.state!="combat" or not r.foes.has(foe): break
				r.face=1 if foe.x>=r.p.x else -1
				var axis:=0.0
				if absf(r.p.x-foe.x)>90 or not r.clear_line(r.p-Vector2(0,35),r.foe_center(foe)): axis=signf(foe.x-r.p.x)
				if r.grounded and axis!=0:
					for rock in r.rocks():
						var edge: float = rock.position.x if axis>0 else rock.end.x
						var d: float = (edge-r.p.x)*axis
						if d>0 and d<35 and r.p.y>rock.position.y+4: r.jump()
				field_aid(r)
				r.ability(0);r.ability(1)
				r.advance(1.0/60,axis,true)
		check(r.kills==expected_here,"Generated stage %d actual combat (seed %d, kills %d/%d)" % [i,seed_value,r.kills,expected_here])
		if i==0:
			check(r.gate_open() and r.level>=3,"Plain clears")
			var kept_xp: int = r.xp
			var kept_level: int = r.level
			r.p=Vector2(r.gate_x(),Run.FLOOR)
			tap(view,view.GATE.get_center())
			check(PassiveFixture.on_arena(view),"Choose real portal passive before cave shop")
			check(r.state=="preparing" and r.pending_stage==1 and r.stage==0 and view.overlay=="shop","Gate opens shop before preparing the cave")
			check(r.buy("health_potion") and r.buy("health_potion") and r.buy("health_potion"),"Stock all three potions before cave combat")
			check(r.buy("heart") and r.buy("edge"),"Earned gold equips HP and damage for the cave")
			var kept_gold: int = r.shop.gold
			tap(view,view.GUIDEBACK.get_center())
			check(r.stage==1 and r.shop.gold==kept_gold and r.xp==kept_xp and r.level==kept_level and r.shop.stack_count(0)==3,"Gated cave transition carries gold/XP and potion stack")
			check(r.props().size()>5,"Decorative structures inside cave")
			check(not r.buy("health_potion"),"No purchases in cave combat")
			var cave_ladder := false
			for l in r.ladders():
				if absf(l.end.y-Run.FLOOR)>1: continue
				var target := Vector2(l.get_center().x,l.end.y)
				if drive(view,target):
					climb(view,true)
					cave_ladder = absf(r.p.y-l.position.y)<.05 and r.grounded
					if cave_ladder: climb(view,false)
					break
			check(cave_ladder,"Reach generated cave ladder on foot and stand on tier (seed %d)" % seed_value)
	check(r.stage==1 and r.gate_open(),"Cave can be cleared and leads to the third location")

func test_update() -> void:
	var view = load("res://game/arena.tscn").instantiate()
	# Keep this historical fixture on the original shop economy.
	view.model=Run.new()
	root.add_child(view)
	view.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	await process_frame
	var r = view.model
	r.start(0,27)
	var first := terrain_sign(r)
	r.start(0,27)
	check(first==terrain_sign(r),"Same seed reconstructs exact map")
	r.start(0,28)
	check(first!=terrain_sign(r),"New seed changes geometry, placements, or both")
	r.start(0,44)
	# Isolate two targets of the actual ability. A third sits outside the new area.
	var first_foe: Dictionary = r.foes[0]
	var second_foe: Dictionary = r.foes[1]
	var third_foe: Dictionary = r.foes[2]
	r.p=Vector2(133,Run.FLOOR)
	first_foe.x=260.0
	second_foe.x=314.0
	third_foe.x=620.0
	for e in [first_foe,second_foe,third_foe]:
		e.y=Run.FLOOR
		e.wind=2.0
	var hp_0: float=first_foe.hp
	var hp_1: float=second_foe.hp
	var hp_2: float=third_foe.hp
	r.ability(1)
	check(r.marks.size()==1 and absf(r.marks[0].timer-Run.MARK_DELAY)<0.001,"Mark has shorter real telegraph")
	check(r.mana==r.max_mana-65 and first_foe.hp==hp_0,"Mark spends mana; no damage before telegraph")
	for i in range(28): r.advance(1.0/60,0.0,false)
	check(hp_0-first_foe.hp==178 and hp_1-second_foe.hp==178 and third_foe.hp==hp_2,"Rank 1 mark deals 178 AoE; no damage outside radius")
	check(first_foe.hp>=0.0 and Run.MARK_DAMAGE>r.stats().damage_max*2.7,"Mark exceeds 2.7 regular high rolls")
	r.start(1,63)
	r.ability(0)
	for n in range(6): r.advance(1.0/60,0.0,false)
	r.ability(1)
	for n in range(6): r.advance(1.0/60,0.0,false)
	check(r.arrows.size()==4 and r.arrows[0].damage==Run.FROST_DAMAGE and r.arrows[3].damage==Run.VOLLEY_DAMAGE,"Archer actual increased projectile values")
	view.menu()
	tap(view,view.home_art.action_rect(0).get_center())
	tap(view,view.HERO_PICK[0].get_center())
	check(r.state=="preparing" and view.overlay=="shop","First level starts in prep")
	r.shop.add_gold(170)
	tap(view,view.PAGE_RIGHT.get_center())
	check(view.shop_page==1,"Additional passive page can be opened by touch")
	tap(view,view.item_rect(2).get_center())
	check(r.shop.equipment==["hunter_badge"],"Can buy new passive via page 2")
	tap(view,view.SHOP_TABS[1].get_center())
	check(view.shop_tab==1 and view.shop_page==0,"Touch opens consumable tab")
	tap(view,view.item_rect(0).get_center())
	tap(view,view.item_rect(0).get_center())
	tap(view,view.item_rect(1).get_center())
	check(r.shop.equipment.size()==1 and r.shop.consumables.size()==2 and r.shop.stack_count(0)==2,"Three slots and potion stack")
	tap(view,view.GUIDEBACK.get_center())
	tap(view,view.slot_rect(0).get_center())
	check(r.shop.stack_count(0)==2,"At full health slot tap does not waste potion")
	r.hp=r.max_hp-158.75
	tap(view,view.slot_rect(0).get_center())
	check(r.hp==r.max_hp and r.shop.stack_count(0)==1,"Touch uses a potion once, restores only missing HP")
	r.hp=r.max_hp-1
	var pos: Vector2=view.slot_rect(0).get_center()
	touch(view,3,pos,true)
	view.pointer_drag(3,pos)
	for i in range(10): view._physics_process(1.0/60)
	touch(view,3,pos,false)
	check(r.shop.equipment==["hunter_badge"] and r.shop.consumables==["mana_potion"] and r.shop.stack_count(0)==1,"Consumed stack compacts and held touch does not use shifted slot")
	r.mana = r.max_mana-66
	tap(view,view.slot_rect(0).get_center())
	check(r.mana==r.max_mana and r.shop.equipment.size()==1 and r.shop.consumables.is_empty(),"Mana potion works through HUD")
	for s in [27,64]:
		test_generated_route(view,s,0)
	print("BADGAME v3 ACCEPTANCE: ",errors)
	quit(1 if not errors.is_empty() else 0)
