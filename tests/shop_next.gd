extends SceneTree
# Fixed-stock prototype and actual menu/early rewards integration boundary.
# This intentionally does not suggest the production shop already uses ShopNext.
const Next := preload("res://game/shop_next.gd")
const Run := preload("res://game/run_model.gd")
const DT := 1.0/60.0
const POINTS := {
	"edge":{"key":"damage","numbers":[10,18,28],"alt":"lifesteal","value":.20,"art":"fang_vampire"},
	"heart":{"key":"max_hp","numbers":[100,180,280],"alt":"incoming_reduction","value":.20,"art":"heart_stone"},
	"well":{"key":"max_mana","numbers":[60,110,170],"alt":"ability_damage_to_mana","value":.20,"art":"shard_absorb"},
	"boots":{"key":"speed","numbers":[35,60,90],"alt":"dash","value":1.0,"art":"boots_dash"},
}
var checks:=0
var failures: PackedStringArray=[]

func _initialize() -> void: call_deferred("_exercise")

func ck(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		failures.append(msg)
		push_error(msg)

func catalog() -> void:
	var gear:=Next.stock("passive")
	var drinks:=Next.stock("consumable")
	ck(gear.map(func(x):return x.id)==["edge","heart","well","boots"],"fixed equipment catalogue and order")
	ck(drinks.map(func(x):return x.id)==["health_potion","mana_potion","field_tonic","haste_potion","guard_potion"],"fixed five consumables and order")
	ck(drinks.map(func(x):return x.price)==[25,20,35,35,40],"all five prices")
	ck(drinks[3].name=="Зелье ярости","haste drink uses requested label")
	ck(drinks.map(func(x):return [x.hp,x.mana])==[[200,0],[0,115],[125,80],[0,0],[0,0]],"restoration catalogue values")
	ck(Next.stock("unknown").is_empty(),"invalid catalog group is empty")
	for row: Dictionary in gear:
		ck(row.price==35 and row.icon.begins_with("res://assets/expansion/gear/"),"uniform purchase price and icon namespace")
	for row: Dictionary in drinks:
		ck(row.icon.begins_with("res://assets/expansion/supply/"),"supply icon namespace")
	gear[0].stats.damage=999
	drinks[0].hp=999
	ck(Next.stock("passive")[0].stats.damage==10 and Next.stock("consumable")[0].hp==200,"returned values cannot mutate stock")
	for tier: int in [1,2,3]:
		ck(Next.stats_for("heart",tier).hp_regen_bonus==[.25,.50,1.0][tier-1],"HP regeneration relative to base")
		ck(Next.stats_for("well",tier).mana_regen_bonus==[.25,.50,1.0][tier-1],"mana regeneration relative to base")
	ck(Next.stats_for("heart",2,Next.ALTERNATE).is_empty() and Next.icon_path("heart",2,Next.ALTERNATE).is_empty(),"alternative exists only as terminal")

func gear_ladder(id: String, branch: String) -> void:
	var s:=Next.new()
	var spec: Dictionary=POINTS[id]
	ck(not s.buy(id) and s.gold==0,"cannot buy from empty purse")
	s.add_gold(145)
	ck(s.buy(id) and s.gold==110 and s.item_tier(id)==1 and s.modifier(spec.key)==spec.numbers[0],"tier I and exact price")
	ck(not s.buy(id) and s.gold==110,"no second copy of slotted equipment")
	ck(not s.upgrade(id,3,1,Next.ALTERNATE) and not s.upgrade(id,1,1),"cannot branch early or bypass cap")
	var opts:=s.upgrade_options(id,2)
	ck(opts.size()==1 and opts[0].tier==2 and opts[0].price==45,"tier II only at stage cap II")
	ck(s.upgrade(id,2,1) and s.gold==65 and s.item_tier(id)==2 and s.modifier(spec.key)==spec.numbers[1],"tier II exact price")
	ck(not s.upgrade(id,2,2) and not s.upgrade(id,3,1) and not s.upgrade(id,3,2,"invalid"),"cap, stale tier and unknown branch rejected")
	opts=s.upgrade_options(id,3)
	ck(opts.size()==2 and opts[0].price==65 and opts[1].price==65,"tier III and alt have same price")
	ck(opts[1].icon.ends_with(spec.art+".png"),"alt icon corresponds to supplied PNG")
	ck(s.upgrade(id,3,2,branch) and s.gold==0 and s.item_tier(id)==3 and s.item_branch(id)==branch,"selected terminal branch charged once")
	if branch==Next.ALTERNATE:
		ck(s.modifier(spec.key)==0.0 and is_equal_approx(s.modifier(spec.alt),spec.value),"alt completely replaces tier II")
		ck(s.modifier("hp_regen_bonus")==0.0 and s.modifier("mana_regen_bonus")==0.0,"alt cannot retain regen from II")
	else:
		ck(s.modifier(spec.key)==spec.numbers[2] and s.modifier(spec.alt)==0.0,"standard keeps only its tier III stats")
	s.add_gold(100)
	ck(s.upgrade_options(id,3).is_empty() and not s.upgrade(id,3,3,Next.STANDARD) and not s.upgrade(id,3,3,Next.ALTERNATE) and s.gold==100,
		"terminal cannot be changed or purchased a second time")

func bag() -> void:
	var s:=Next.new()
	s.add_gold(9999999)
	ck(s.gold==Next.MAX_GOLD,"gold is bounded")
	ck(s.buy("edge") and s.buy("well") and not s.buy("heart") and s.equipment.size()==2,"two passive slots")
	for _i in range(3): ck(s.buy("health_potion"),"stack fills same supply slot")
	ck(not s.buy("health_potion") and s.buy("field_tonic") and not s.buy("mana_potion") and s.consumables.size()==2,"supply stacks occupy no passive slot and block a third supply")
	ck(s.consume(0,0,180).is_empty() and s.stack_count(0)==3,"do not waste HP potion at full HP")
	var v:=s.consume(0,210,90)
	ck(v.hp==200 and v.mana==0 and s.stack_count(0)==2,"one HP consumed, capped at 200")
	v=s.consume(1,63,16)
	ck(v.hp==63 and v.mana==16 and s.consumables.size()==1,"tonic caps each restoration and last item frees slot")
	ck(s.buy("mana_potion") and s.consume(1,1,150).mana==115,"reused slot and correct mana amount")
	ck(s.buy("haste_potion") and s.consume(1,0,0,false).is_empty() and s.stack_count(1)==1,"caller can decline activation without consuming")
	v=s.consume(1,0,0)
	ck(v.effect=="attack_speed" and v.seconds==10.0 and v.amount==.35,"+35% attack speed data for 10s")
	ck(s.buy("guard_potion") and s.use(1,0,0)==Vector2i.ZERO and s.stack_count(1)==1,"legacy instant use does not burn an unapplied buff")
	v=s.consume(1,0,0)
	ck(v.effect=="incoming_reduction" and v.seconds==8.0 and v.amount==.40,"40% damage protection data for 8s")
	ck(s.consume(-1,500,500).is_empty() and s.consume(12,500,500).is_empty() and not s.buy("missing"),"bad IDs and indexes are safe")

func tap(a,point: Vector2) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=a.get_global_transform_with_canvas()*point
	e.pressed=true
	a._input(e)
	e.pressed=false
	a._input(e)

func _exercise() -> void:
	catalog()
	for id: String in POINTS:
		for branch: String in [Next.STANDARD,Next.ALTERNATE]: gear_ladder(id,branch)
	bag()
	# Exercise the real front door and real run gold, then independently compare
	# affordability in a separate shop instance receiving the same winnings.
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	tap(a,a.home_art.action_rect(0).get_center())
	tap(a,a.HERO_PICK[0].get_center())
	var r=a.model
	ck(a.overlay=="shop" and r.state=="preparing" and r.shop.gold==20,"actual prep begins with 20, unchanged")
	var n:=Next.new()
	n.add_gold(r.shop.gold)
	ck(not n.can_buy("edge") and n.can_buy("mana_potion") and not n.can_buy("health_potion"),"only mana potion affordable before first level")
	tap(a,a.SHOP_START.get_center())
	ck(r.state=="combat" and r.stage==0 and r.gate_open(),"actual first portal is optional")
	for i in range(2):
		var e: Dictionary=r.foes[0]
		var before: int=r.shop.gold
		r.harm(e,99999.0,false)
		r.advance(DT,0.0,false)
		n.add_gold(r.shop.gold-before)
		ck(n.gold==r.shop.gold,"prototype mirrors an actual defeated enemy reward exactly")
		ck(n.can_buy("edge")==(i==1),"two normal rewards, not one, buy first equipment")
	a.queue_free()
	await process_frame
	print("Shop-next catalogue, transactions and real starting budget: %d checks, %d failures."%[checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
