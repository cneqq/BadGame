extends SceneTree
# Run with: godot --headless --path . --script res://tests/test_shop.gd

const Shop = preload("res://game/shop.gd")
const V4_PRICES := {
	"edge": 18, "heart": 24, "well": 28, "boots": 32, "ward": 36,
	"hunter_badge": 38, "health_potion": 12, "mana_potion": 10, "field_tonic": 16,
}

var checked := 0
var failures := 0

func expect(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		printerr("FAIL: ", label)
		failures += 1

func _initialize() -> void:
	var bag := Shop.new()
	expect(bag.gold == 0 and bag.equipment.is_empty() and bag.consumables.is_empty(), "new run is empty")
	expect(Shop.EQUIPMENT_SLOTS == 2 and Shop.CONSUMABLE_SLOTS == 2, "two equipment and two consumable slots")
	var catalog_ids: Array[String] = []
	var passives := 0
	var consumables := 0
	for row in Shop.CATALOG:
		expect(not catalog_ids.has(row.id) and not str(row.name).is_empty() and not str(row.description).is_empty() and row.price > 0, "valid unique catalog entry " + str(row.id))
		catalog_ids.append(row.id)
		expect(row.price == V4_PRICES.get(row.id, -1), "unchanged price for " + str(row.id))
		expect(bag.item_name(row.id) == row.name, "catalog label " + str(row.id))
		if row.kind == "passive":
			passives += 1
			expect(not bag.is_consumable(row.id) and row.max_stack == 1, "permanent gear cannot stack")
			for stat: String in row.bonuses:
				expect(bag.bonus(stat) == 0, "starts without modifiers")
				expect(str(row.description).contains("+%d" % row.bonuses[stat]), "description matches " + str(row.id) + " effect " + stat)
		elif row.kind == "consumable":
			consumables += 1
			expect(bag.is_consumable(row.id) and row.max_stack == 3 and row.hp >= 0 and row.mana >= 0 and row.hp + row.mana > 0, "valid consumable " + str(row.id))
			for amount: int in [row.hp, row.mana]:
				if amount > 0:
					expect(str(row.description).contains("+%d" % amount), "description matches " + str(row.id) + " restoration")
	expect(passives == 6 and consumables == 3, "six passive items and three consumables")

	_test_buy(bag)
	_test_stacks()
	_test_restoration()
	_test_upgrades()
	print("SHOP: ", checked-failures, "/", checked, " checks passed")
	quit(0 if failures == 0 else 1)

func _test_buy(bag: RefCounted) -> void:
	bag.add_gold(-5)
	bag.add_gold(0)
	expect(bag.gold == 0, "invalid gold ignored")
	bag.add_gold(17)
	expect(not bag.can_buy("edge") and not bag.buy("edge"), "cannot buy with too little gold")
	expect(bag.gold == 17 and bag.equipment.is_empty() and bag.consumables.is_empty(), "decline leaves both bags untouched")
	bag.add_gold(1)
	expect(bag.can_buy("edge") and bag.buy("edge"), "exact payment accepted")
	expect(bag.gold == 0 and bag.equipment == ["edge"] and bag.bonus("damage") == 14, "one debit, one effect")
	bag.add_gold(120)
	expect(not bag.buy("edge") and not bag.buy("missing"), "duplicate and unknown rejected")
	expect(bag.gold == 120 and bag.equipment == ["edge"], "invalid purchase does not consume resources")
	expect(bag.buy("well") and bag.equipment == ["edge","well"], "equipment order stable")
	expect(bag.gold == 92 and bag.bonus("max_mana") == 100, "correct remainder and effects")
	expect(not bag.can_buy("boots") and not bag.buy("boots"), "equipment capacity enforced despite gold and empty consumable slots")
	var gear_snapshot: Array[String] = bag.equipment
	gear_snapshot.clear()
	expect(bag.gold == 92 and bag.equipment.size() == 2 and bag.bonus("speed") == 0, "editing equipment snapshot never mutates inventory")
	expect(bag.stack_count(0) == 0 and bag.use(0, 100, 100) == Vector2i.ZERO and bag.equipment.size() == 2, "equipment index does not stand in for a consumable slot")
	expect(bag.buy("health_potion") and bag.consumables == ["health_potion"] and bag.equipment == ["edge","well"], "full equipment bag does not block a new potion")
	var fresh := Shop.new()
	fresh.add_gold(110)
	expect(fresh.buy("boots") and fresh.bonus("speed") == 64 and fresh.bonus("damage") == 0, "new instance has independent build")
	expect(fresh.buy("hunter_badge"), "new composite equipment")
	expect(fresh.bonus("damage") == 10 and fresh.bonus("speed") == 109, "combined item bonuses add once")
	fresh.add_gold(9223372036854775807)
	fresh.add_gold(9223372036854775807)
	expect(fresh.gold == Shop.MAX_GOLD, "large rewards saturate without overflow")

func _test_stacks() -> void:
	var bag := Shop.new()
	bag.add_gold(135)
	expect(bag.buy("health_potion") and bag.buy("mana_potion"), "two dedicated consumable slots filled first")
	expect(not bag.can_buy("field_tonic") and not bag.buy("field_tonic") and bag.gold == 113, "third consumable rejected even with room for equipment")
	expect(bag.buy("edge") and bag.buy("heart") and bag.equipment == ["edge","heart"], "full consumable pockets do not block equipment")
	expect(bag.can_buy("health_potion") and bag.buy("health_potion") and bag.buy("health_potion"), "potion can top off stack even when both bags are full")
	expect(bag.consumables == ["health_potion","mana_potion"] and bag.stack_count(0) == 3 and bag.gold == 47, "stack uses one slot and each purchase debits once")
	expect(not bag.can_buy("health_potion") and not bag.buy("health_potion") and not bag.buy("field_tonic"), "full stack and new type with full slots refused")
	expect(bag.gold == 47 and bag.stack_count(0) == 3, "full purchases preserve state")
	expect(bag.buy("mana_potion") and bag.stack_count(1) == 2 and bag.gold == 37, "second stack can refill too")
	var potion_snapshot: Array[String] = bag.consumables
	potion_snapshot.clear()
	expect(bag.consumables == ["health_potion","mana_potion"], "editing consumable snapshot never mutates inventory")
	expect(bag.use(1, 200, 300) == Vector2i(0,115) and bag.stack_count(1) == 1 and bag.stack_count(0) == 3, "slot one uses the second consumable only")
	expect(bag.use(0, 0, 90) == Vector2i.ZERO and bag.use(0, -50, 0) == Vector2i.ZERO and bag.stack_count(0) == 3, "healing does not spend on full HP, even with missing mana")
	expect(bag.use(0, 19, 40) == Vector2i(19, 0) and bag.stack_count(0) == 2, "one potion heals only missing HP")
	expect(bag.use(0, 1000, 1000) == Vector2i(200,0) and bag.stack_count(0) == 1, "one potion heals up to configured cap")
	expect(bag.use(0, 200, 30) == Vector2i(200,0) and bag.consumables == ["mana_potion"] and bag.stack_count(0) == 1, "last potion releases its consumable slot and compacts other stack")
	expect(bag.use(1, 200, 30) == Vector2i.ZERO and bag.equipment == ["edge","heart"] and bag.bonus("damage") == 14, "empty potion slot never targets equipment")
	expect(bag.can_buy("field_tonic") and bag.buy("field_tonic") and bag.stack_count(1) == 1 and bag.gold == 21, "released slot reused once")
	expect(bag.use(-1, 200, 30) == Vector2i.ZERO and bag.use(2, 200, 30) == Vector2i.ZERO and bag.stack_count(-1) == 0 and bag.stack_count(2) == 0, "invalid slots safely refused")

func _test_restoration() -> void:
	var bag := Shop.new()
	bag.add_gold(27)
	expect(bag.buy("mana_potion") and bag.buy("field_tonic"), "carried mana and mixed potions in separate slots")
	expect(not bag.can_buy("mana_potion") and not bag.buy("mana_potion") and bag.stack_count(0) == 1 and bag.gold == 1, "broke stack purchase leaves state unchanged")
	expect(bag.use(0, 500, 300) == Vector2i(0,115) and bag.consumables == ["field_tonic"], "mana restores no HP")
	expect(bag.use(0, 0, 0) == Vector2i.ZERO and bag.stack_count(0) == 1, "mixed tonic at full HP and mana is not consumed")
	expect(bag.use(0, 0, 20) == Vector2i(0,20) and bag.consumables.is_empty(), "mixed tonic requires only one useful stat")
	expect(bag.use(0, 50, 50) == Vector2i.ZERO and bag.gold == 1, "empty slot is safe")
	bag.add_gold(32)
	expect(bag.buy("field_tonic") and bag.buy("field_tonic") and bag.stack_count(0) == 2, "mixed tonic can stack")
	expect(bag.use(0, 320, 180) == Vector2i(125,80) and bag.stack_count(0) == 1, "mixed tonic restores both up to caps")
	expect(bag.use(0, 47, 21) == Vector2i(47,21) and bag.consumables.is_empty(), "mixed tonic clamps both to missing amounts")
	expect(bag.bonus("damage") == 0 and bag.bonus("max_hp") == 0 and bag.bonus("max_mana") == 0 and bag.bonus("speed") == 0, "consumables have no passive bonuses")


func _test_upgrades() -> void:
	var bag := Shop.new()
	bag.add_gold(18)
	expect(not bag.can_upgrade("edge") and not bag.upgrade("edge"), "cannot upgrade unowned gear")
	expect(not bag.can_upgrade("missing") and not bag.upgrade("missing") and bag.upgrade_cost("missing") == 0 and bag.upgrade_description("missing").is_empty(), "invalid item cannot be upgraded")
	expect(bag.gold == 18 and bag.equipment.is_empty() and bag.consumables.is_empty(), "invalid upgrades leave empty bag unchanged")
	expect(bag.buy("edge") and bag.upgrade_cost("edge") == 18 and not bag.is_upgraded("edge"), "buy starts at tier I")
	bag.add_gold(17)
	expect(not bag.can_upgrade("edge") and not bag.upgrade("edge"), "cannot upgrade without enough gold")
	expect(bag.gold == 17 and bag.bonus("damage") == 14 and bag.equipment == ["edge"], "insufficient gold leaves tier I unchanged")
	bag.add_gold(1)
	expect(bag.can_upgrade("edge") and bag.upgrade("edge"), "exact payment accepted for upgrade")
	expect(bag.is_upgraded("edge") and bag.gold == 0 and bag.equipment == ["edge"] and bag.stack_count(0) == 0, "upgrade debits once without replacing slot")
	expect(bag.bonus("damage") == 21 and bag.tier_description("edge",bag.item_tier("edge")) == "+21 к урону", "tier II replaces base bonus, full tier II preview")
	bag.add_gold(110)
	expect(not bag.can_upgrade("edge",2) and not bag.upgrade("edge",2) and not bag.buy("edge") and bag.gold == 110, "ice tier ceiling and duplicate purchase reject even with surplus")
	expect(bag.buy("ward") and bag.buy("health_potion") and bag.buy("health_potion") and bag.buy("mana_potion"), "both inventories full before upgrade")
	var gear_snapshot: Array[String] = bag.equipment
	var potion_snapshot: Array[String] = bag.consumables
	expect(bag.gold == 40 and bag.upgrade("ward"), "can upgrade in place with all four slots occupied")
	expect(bag.equipment == gear_snapshot and bag.consumables == potion_snapshot and bag.stack_count(0) == 2 and bag.stack_count(1) == 1 and bag.gold == 4, "upgrade retains slot order and unrelated stack count")
	expect(bag.bonus("damage") == 21 and bag.bonus("max_hp") == 158 and bag.bonus("max_mana") == 98, "combined upgrade rounds each stat up")
	expect(bag.tier_description("ward",bag.item_tier("ward")) == "+158 к здоровью, +98 к мане", "preview matches combined actual tier II")
	expect(not bag.can_upgrade("health_potion") and not bag.upgrade("health_potion") and bag.upgrade_cost("health_potion") == 0 and bag.upgrade_description("health_potion").is_empty(), "owned consumable excluded from upgrades")
	expect(bag.gold == 4 and bag.use(0, 300, 10) == Vector2i(200, 0), "failed potion upgrade does not debit or weaken the potion")

	var another_run := Shop.new()
	another_run.add_gold(18)
	expect(another_run.buy("edge") and not another_run.is_upgraded("edge") and another_run.bonus("damage") == 14, "upgrades persist on current instance only")

	const EXPECTED_TIER_TWO := {
		"edge": {"damage": 21}, "heart": {"max_hp": 225}, "well": {"max_mana": 150},
		"boots": {"speed": 96}, "ward": {"max_hp": 158, "max_mana": 98}, "hunter_badge": {"damage": 15, "speed": 68},
	}
	for id: String in EXPECTED_TIER_TWO:
		var single := Shop.new()
		single.add_gold(2 * V4_PRICES[id])
		expect(single.buy(id) and single.upgrade(id) and single.gold == 0, "tier II price stable for " + id)
		for stat: String in EXPECTED_TIER_TWO[id]:
			var amount: int = EXPECTED_TIER_TWO[id][stat]
			expect(single.bonus(stat) == amount and single.tier_description(id,single.item_tier(id)).contains("+%d" % amount), "tier II amount accurate for " + id + " " + stat)
