extends RefCounted
## Run-local inventory. Keep this instance across location changes, not across runs.

const EQUIPMENT_SLOTS := 2
var equipment_limit:=EQUIPMENT_SLOTS
const CONSUMABLE_SLOTS := 2
const MAX_GOLD := 999999
const UPGRADE_MULTIPLIER := 1.5
const MAX_TIER := 3
const TIER_MULTIPLIERS := [0.0,1.0,UPGRADE_MULTIPLIER,2.0]
const STAT_LABELS := {
	"damage": "к урону",
	"max_hp": "к здоровью",
	"max_mana": "к мане",
	"speed": "к скорости",
}
const CATALOG: Array[Dictionary] = [
	{"id": "edge", "name": "Клык", "description": "+14 к урону", "price": 18, "kind": "passive", "max_stack": 1, "bonuses": {"damage": 14}},
	{"id": "heart", "name": "Янтарное сердце", "description": "+150 к здоровью", "price": 24, "kind": "passive", "max_stack": 1, "bonuses": {"max_hp": 150}},
	{"id": "well", "name": "Лунный осколок", "description": "+100 к мане", "price": 28, "kind": "passive", "max_stack": 1, "bonuses": {"max_mana": 100}},
	{"id": "ward", "name": "Оберег шахтёра", "description": "+105 здоровья, +65 маны", "price": 36, "kind": "passive", "max_stack": 1, "bonuses": {"max_hp": 105, "max_mana": 65}},
	{"id": "hunter_badge", "name": "Знак следопыта", "description": "+10 урона, +45 скорости", "price": 38, "kind": "passive", "max_stack": 1, "bonuses": {"damage": 10, "speed": 45}},
	{"id": "health_potion", "name": "Зелье лечения", "description": "До +200 здоровья", "price": 12, "kind": "consumable", "max_stack": 3, "hp": 200, "mana": 0},
	{"id": "mana_potion", "name": "Зелье маны", "description": "До +115 маны", "price": 10, "kind": "consumable", "max_stack": 3, "hp": 0, "mana": 115},
	{"id": "field_tonic", "name": "Походный тоник", "description": "До +125 здоровья и +80 маны", "price": 16, "kind": "consumable", "max_stack": 3, "hp": 125, "mana": 80},
]

var _gold := 0
var _equipment: Array[String] = []
var _consumables: Array[String] = []
var _counts: Dictionary[String, int] = {}
var _tiers: Dictionary[String, int] = {}

var gold: int:
	get:
		return _gold

## Occupied passive equipment slots in purchase order.
var equipment: Array[String]:
	get:
		return _equipment.duplicate()

## Occupied consumable slots in purchase order; each item ID can represent up to three.
var consumables: Array[String]:
	get:
		return _consumables.duplicate()

func add_gold(amount: int) -> void:
	if amount > 0:
		_gold += mini(amount, MAX_GOLD - _gold)

func can_buy(id: String) -> bool:
	return _can_buy(_find_row(id), id)

func buy(id: String) -> bool:
	var row := _find_row(id)
	if not _can_buy(row, id):
		return false
	if row.kind == "passive":
		_equipment.append(id)
	else:
		if not _counts.has(id):
			_consumables.append(id)
		_counts[id] = int(_counts.get(id, 0)) + 1
	_gold -= int(row.price)
	return true

## Equipment stays in its original slot throughout the run.
func item_tier(id: String) -> int:
	if not _equipment.has(id): return 0
	return _tiers.get(id,1)

static func tier_label(tier: int) -> String:
	return ["","I","II","III"][clampi(tier,0,MAX_TIER)]

func can_upgrade(id: String, cap: int=MAX_TIER, expected_tier: int=0) -> bool:
	var current:=item_tier(id)
	if current<1 or current>=mini(cap,MAX_TIER) or (expected_tier!=0 and current!=expected_tier): return false
	var cost:=upgrade_cost(id)
	return cost>0 and _gold>=cost

func upgrade(id: String, cap: int=MAX_TIER, expected_tier: int=0) -> bool:
	if not can_upgrade(id,cap,expected_tier): return false
	_gold-=upgrade_cost(id)
	_tiers[id]=item_tier(id)+1
	return true

## Each upgrade uses the base item's price, not a repeatedly rounded previous tier.
func upgrade_cost(id: String) -> int:
	var current:=item_tier(id)
	if current<1 or current>=MAX_TIER: return 0
	var price:=int(_find_row(id).price)
	return price if current==1 else ceili(1.5*price)

func is_upgraded(id: String) -> bool:
	return item_tier(id)>=2

func upgrade_description(id: String) -> String:
	var current:=item_tier(id)
	if current<1 or current>=MAX_TIER: return ""
	return tier_description(id,current+1)

func tier_description(id: String,tier: int) -> String:
	if tier<1 or tier>MAX_TIER: return ""
	var modifiers: Dictionary=_find_row(id).get("bonuses",{})
	var parts:=PackedStringArray()
	for stat: String in modifiers:
		parts.append("+%d %s" % [_tier_amount(int(modifiers[stat]),tier),STAT_LABELS.get(stat,stat)])
	return ", ".join(parts)

func item_name(id: String) -> String:
	return str(_find_row(id).get("name", ""))

func is_consumable(id: String) -> bool:
	return _find_row(id).get("kind", "") == "consumable"

## Potion stack in a dedicated consumable slot, never an equipment slot.
func stack_count(index: int) -> int:
	if index < 0 or index >= _consumables.size():
		return 0
	return _counts[_consumables[index]]

## Consume from a dedicated consumable slot (x: restored HP, y: restored mana).
## The caller applies these amounts; no useful restoration leaves the item untouched.
func use(index: int, hp_missing: int, mana_missing: int) -> Vector2i:
	if index < 0 or index >= _consumables.size():
		return Vector2i.ZERO
	var id := _consumables[index]
	var row := _find_row(id)
	if row.get("kind", "") != "consumable":
		return Vector2i.ZERO
	var restored := Vector2i(
		clampi(hp_missing, 0, int(row.hp)),
		clampi(mana_missing, 0, int(row.mana))
	)
	if restored == Vector2i.ZERO:
		return restored
	if _counts[id] == 1:
		_counts.erase(id)
		_consumables.remove_at(index)
	else:
		_counts[id] -= 1
	return restored

func bonus(stat: String) -> int:
	var total := 0
	for id in _equipment:
		var modifiers: Dictionary = _find_row(id).get("bonuses", {})
		var amount := int(modifiers.get(stat, 0))
		total += _tier_amount(amount,item_tier(id))
	return total

func _tier_amount(amount: int,tier: int) -> int:
	return ceili(float(amount)*TIER_MULTIPLIERS[clampi(tier,0,MAX_TIER)])

func _can_buy(row: Dictionary, id: String) -> bool:
	if row.is_empty() or _gold < int(row.price):
		return false
	match row.kind:
		"passive":
			return _equipment.size() < equipment_limit and not _equipment.has(id)
		"consumable":
			if _counts.has(id):
				return _counts[id] < int(row.max_stack)
			return _consumables.size() < CONSUMABLE_SLOTS
	return false

func _find_row(id: String) -> Dictionary:
	for row in CATALOG:
		if row.id == id:
			return row
	return {}


func grant_potion(id:String)->bool:
	var row:=_find_row(id)
	if row.get("kind")!="consumable": return false
	if _counts.has(id):
		if _counts[id]>=int(row.max_stack): return false
	elif _consumables.size()>=CONSUMABLE_SLOTS: return false
	else: _consumables.append(id)
	_counts[id]=int(_counts.get(id,0))+1
	return true
