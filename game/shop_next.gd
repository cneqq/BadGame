extends RefCounted
## Run-local inventory shared by the merchant and the shops between stages.
const EQUIPMENT_SLOTS := 2
var equipment_limit:=EQUIPMENT_SLOTS
const CONSUMABLE_SLOTS := 2
const MAX_GOLD := 999999
const MAX_STACK := 3  # Retain today's per-slot stack cap.
const MAX_TIER := 3
const BUY := 50
const SECOND := 65
const FINAL := 90
const DASH_SIGIL := "dash_sigil"
const DASH_PRICE := BUY+SECOND+FINAL
const SEEKER_DASH_FACTOR := 0.75
const STANDARD := "standard"
const ALTERNATE := "alternate"

const GEAR := {
	"edge":{"name":"Клык","values":[{"damage":10},{"damage":18},{"damage":28}],
		"alternate_name":"Кровавый клык","alternate":{"lifesteal":0.20}},
	"heart":{"name":"Сердце","values":[{"max_hp":100,"hp_regen_bonus":0.25},{"max_hp":180,"hp_regen_bonus":0.50},{"max_hp":280,"hp_regen_bonus":1.00}],
		"alternate_name":"Каменное сердце","alternate":{"incoming_reduction":0.20}},
	"well":{"name":"Осколок","values":[{"max_mana":60,"mana_regen_bonus":0.25},{"max_mana":110,"mana_regen_bonus":0.50},{"max_mana":170,"mana_regen_bonus":1.00}],
		"alternate_name":"Осколок поглощения","alternate":{"ability_damage_to_mana":0.20}},
}
const GEAR_ORDER := ["edge","heart","well"]
const GEAR_ICON := {"edge":"fang","heart":"heart","well":"shard"}
const ALTERNATE_ICON := {"edge":"fang_vampire","heart":"heart_stone","well":"shard_absorb"}
const DRINKS := {
	"health_potion":{"name":"Зелье лечения","price":35,"hp":200,"mana":0},
	"mana_potion":{"name":"Зелье маны","price":30,"hp":0,"mana":115},
	"field_tonic":{"name":"Походный тоник","price":50,"hp":125,"mana":80},
	"haste_potion":{"name":"Зелье ярости","price":50,"hp":0,"mana":0,"effect":"attack_speed","seconds":10.0,"amount":0.35},
	"guard_potion":{"name":"Зелье защиты","price":55,"hp":0,"mana":0,"effect":"incoming_reduction","seconds":8.0,"amount":0.40},
}
const DRINK_ORDER := ["health_potion","mana_potion","field_tonic","haste_potion","guard_potion"]
const DRINK_ICON := {"health_potion":"health","mana_potion":"mana","field_tonic":"tonic","haste_potion":"rage","guard_potion":"defense"}

var dash_sigil := false
var _gold := 0
var _equipment: Array[String] = []
var _consumables: Array[String] = []
var _counts: Dictionary[String,int] = {}
var _tiers: Dictionary[String,int] = {}
var _alternate: Dictionary[String,bool] = {}

var gold: int:
	get: return _gold

var equipment: Array[String]:
	get: return _equipment.duplicate()

var consumables: Array[String]:
	get: return _consumables.duplicate()

func add_gold(amount: int) -> void:
	if amount>0: _gold+=mini(amount,MAX_GOLD-_gold)

func spend(amount: int) -> bool:
	if amount<=0 or amount>_gold: return false
	_gold-=amount
	return true

func forge(id: String) -> bool:
	var tier := item_tier(id)
	if tier!=1 and tier!=2: return false
	_tiers[id]=tier+1
	return true

func snapshot() -> Dictionary:
	var gear := []
	for id in _equipment:
		gear.append([id,item_tier(id),item_branch(id)])
	var stacks := []
	for id in _consumables: stacks.append([id,_counts[id]])
	return {"gold":gold,"gear":gear,"stacks":stacks,"sigil":dash_sigil}

## Rebuild a fresh shop through its usual slot, branch and stack rules.
func restore(data: Dictionary) -> bool:
	if not data.has_all(["gold","gear","stacks","sigil"]): return false
	if data.gold<0 or data.gold>MAX_GOLD: return false
	_gold = MAX_GOLD
	for row in data.gear:
		if row.size()!=3 or not GEAR.has(row[0]) or not buy(row[0]): return false
		if row[1] not in range(1,MAX_TIER+1): return false
		if row[1]>=2 and not upgrade(row[0]): return false
		if row[1]==3 and not upgrade(row[0],MAX_TIER,2,row[2]): return false
	for row in data.stacks:
		if row.size()!=2 or row[1] not in range(1,MAX_STACK+1): return false
		for i in row[1]:
			if not grant_potion(row[0]): return false
	dash_sigil = data.sigil
	_gold = data.gold
	return true

static func stock(kind:String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if kind=="passive":
		for id: String in GEAR_ORDER:
			list.append({"id":id,"kind":kind,"name":GEAR[id].name,"price":BUY,"stats":GEAR[id].values[0].duplicate(),"icon":icon_path(id,1)})
	elif kind=="consumable":
		for id: String in DRINK_ORDER:
			var row: Dictionary=DRINKS[id].duplicate()
			row.id=id
			row.kind=kind
			row.max_stack=MAX_STACK
			row.icon=icon_path(id)
			list.append(row)
	return list

static func dash_offer(hero:int) -> Dictionary:
	var descriptions:=["Перезарядка рывка на %d%% короче." % roundi(100.0*(1.0-SEEKER_DASH_FACTOR)),
			"Во время рывка атаки врагов не задевают.",
			"Рывок бьёт каждого задетого врага один раз.",
			"Во время Стойки рывок перезаряжается за 2,5 сек."]
	return {"id":DASH_SIGIL,"kind":"technique","name":"Печать рывка","price":DASH_PRICE,
			"description":descriptions[clampi(hero,0,descriptions.size()-1)]}

func can_buy(id: String) -> bool:
	if id==DASH_SIGIL: return not dash_sigil and _gold>=DASH_PRICE
	if GEAR.has(id): return _gold>=BUY and _equipment.size()< equipment_limit and not _tiers.has(id)
	if not DRINKS.has(id) or _gold<int(DRINKS[id].price): return false
	if _counts.has(id): return _counts[id]<MAX_STACK
	return _consumables.size()<CONSUMABLE_SLOTS

func buy(id: String) -> bool:
	if not can_buy(id): return false
	if id==DASH_SIGIL:
		_gold-=DASH_PRICE
		dash_sigil=true
	elif GEAR.has(id):
		_gold-=BUY
		_equipment.append(id)
		_tiers[id]=1
	else:
		_gold-=int(DRINKS[id].price)
		if not _counts.has(id): _consumables.append(id)
		_counts[id]=int(_counts.get(id,0))+1
	return true

func grant_potion(id:String)->bool:
	if not DRINKS.has(id): return false
	if _counts.has(id):
		if _counts[id]>=MAX_STACK: return false
	elif _consumables.size()>=CONSUMABLE_SLOTS: return false
	else: _consumables.append(id)
	_counts[id]=int(_counts.get(id,0))+1
	return true

func is_consumable(id: String) -> bool: return DRINKS.has(id)
func item_tier(id: String) -> int: return _tiers.get(id,0)
func is_upgraded(id: String) -> bool: return item_tier(id)>=2

func item_branch(id: String) -> String:
	if item_tier(id)!=MAX_TIER: return ""
	return ALTERNATE if _alternate.get(id,false) else STANDARD

func item_name(id: String) -> String:
	if DRINKS.has(id): return DRINKS[id].name
	if not GEAR.has(id): return ""
	return GEAR[id].alternate_name if item_branch(id)==ALTERNATE else GEAR[id].name

func upgrade_cost(id: String) -> int:
	match item_tier(id):
		1: return SECOND
		2: return FINAL
		_: return 0

## Use the same expected-tier guard for either final branch, even on repeat taps.
func can_upgrade(id: String, cap: int=MAX_TIER, expected_tier: int=0, branch: String=STANDARD) -> bool:
	var tier:=item_tier(id)
	if tier<1 or tier>=mini(cap,MAX_TIER) or (expected_tier!=0 and tier!=expected_tier): return false
	if branch!=STANDARD and (branch!=ALTERNATE or tier!=2): return false
	return _gold>=upgrade_cost(id)

func upgrade(id: String, cap: int=MAX_TIER, expected_tier: int=0, branch: String=STANDARD) -> bool:
	if not can_upgrade(id,cap,expected_tier,branch): return false
	_gold-=upgrade_cost(id)
	_tiers[id]=item_tier(id)+1
	if branch==ALTERNATE: _alternate[id]=true
	return true

func upgrade_options(id: String,cap: int=MAX_TIER) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	var tier:=item_tier(id)
	if tier<1 or tier>=mini(cap,MAX_TIER): return result
	for branch: String in ([STANDARD] if tier==1 else [STANDARD,ALTERNATE]):
		result.append({"branch":branch,"tier":tier+1,"price":upgrade_cost(id),"available":can_upgrade(id,cap,tier,branch),
			"name":GEAR[id].alternate_name if branch==ALTERNATE else GEAR[id].name,
			"stats":stats_for(id,tier+1,branch),"icon":icon_path(id,tier+1,branch)})
	return result

static func icon_path(id: String,tier: int=1,branch: String=STANDARD) -> String:
	if DRINK_ICON.has(id): return "res://assets/expansion/supply/%s.png"%DRINK_ICON[id]
	if not GEAR_ICON.has(id) or tier<1 or tier>MAX_TIER: return ""
	if branch==ALTERNATE:
		return "res://assets/expansion/gear/%s.png"%ALTERNATE_ICON[id] if tier==MAX_TIER else ""
	if branch!=STANDARD: return ""
	return "res://assets/expansion/gear/%s_%d.png"%[GEAR_ICON[id],tier]

static func stats_for(id: String,tier: int,branch: String=STANDARD) -> Dictionary:
	return _stats(id,tier,branch).duplicate()

static func _stats(id: String,tier: int,branch: String) -> Dictionary:
	if tier<1 or tier>MAX_TIER or not GEAR.has(id): return {}
	if branch==ALTERNATE: return GEAR[id].alternate if tier==MAX_TIER else {}
	if branch!=STANDARD: return {}
	return GEAR[id].values[tier-1]

func modifier(stat: String) -> float:
	var amount:=0.0
	for id in _equipment:
		var branch:=ALTERNATE if _alternate.get(id,false) else STANDARD
		amount+=float(_stats(id,item_tier(id),branch).get(stat,0))
	return amount

## Existing scalar stat callers add this amount to damage, HP, mana and speed.
func bonus(stat: String) -> int: return roundi(modifier(stat))

static func tier_label(tier: int) -> String:
	return ["","I","II","III"][clampi(tier,0,MAX_TIER)]

static func describe(data: Dictionary) -> String:
	var out := PackedStringArray()
	for key: String in data:
		var value: float = data[key]
		match key:
			"damage": out.append("+%d к урону"%value)
			"max_hp": out.append("+%d здоровья"%value)
			"max_mana": out.append("+%d маны"%value)
			"speed": out.append("+%d к скорости"%value)
			"hp_regen_bonus": out.append("регенерация HP +%d%%"%roundi(100.0*value))
			"mana_regen_bonus": out.append("регенерация маны +%d%%"%roundi(100.0*value))
			"lifesteal": out.append("%d%% нанесённого урона лечит героя"%roundi(100.0*value))
			"incoming_reduction": out.append("−%d%% получаемого урона"%roundi(100.0*value))
			"ability_damage_to_mana": out.append("%d%% урона способностей возвращает ману"%roundi(100.0*value))
	return "; ".join(out)

func stack_count(index: int) -> int:
	return _counts[_consumables[index]] if index>=0 and index<_consumables.size() else 0

## Proposed activation transaction. Caller applies restoration or times a buff.
## When both restoration amounts would be zero, reserve the instant item.
## buff_accepted=false lets the caller enforce its own active-effect rules.
func consume(index: int, hp_missing: int, mana_missing: int,buff_accepted: bool=true) -> Dictionary:
	if index<0 or index>=_consumables.size(): return {}
	var id:=_consumables[index]
	var row: Dictionary=DRINKS[id]
	var effect: String=row.get("effect","")
	var hp:=clampi(hp_missing,0,row.hp)
	var mana:=clampi(mana_missing,0,row.mana)
	if effect.is_empty() and hp==0 and mana==0: return {}
	if not effect.is_empty() and not buff_accepted: return {}
	_counts[id]-=1
	if _counts[id]==0:
		_counts.erase(id)
		_consumables.remove_at(index)
	return {"id":id,"hp":hp,"mana":mana,"effect":effect,"seconds":row.get("seconds",0.0),"amount":row.get("amount",0.0)}

## Compatibility for an unmodified RunModel exercising instant drinks only.
## Existing callers cannot consume a timed effect until they opt into consume().
func use(index: int, hp_missing: int, mana_missing: int) -> Vector2i:
	var result:=consume(index,hp_missing,mana_missing,false)
	return Vector2i(result.get("hp",0),result.get("mana",0))

func net_worth()->int:
	var total:=gold+(DASH_PRICE if dash_sigil else 0)
	for id in _equipment:
		total+=BUY
		if item_tier(id)>=2: total+=SECOND
		if item_tier(id)>=3: total+=FINAL
	for i in _consumables.size():
		total+=int(DRINKS[_consumables[i]].price)*stack_count(i)
	return total
