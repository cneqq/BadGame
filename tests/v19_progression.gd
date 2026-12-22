extends SceneTree
# Seeded campaign routes use real enemy rewards, gate transitions, shops and skills.
# Damage is injected to isolate the economy from fight AI.
const Run=preload("res://game/run_model.gd")
const Shop=preload("res://game/shop.gd")
var checks:=0
var bad:Array[String]=[]

func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:
		bad.append(label)
		if bad.size()<=12: push_error(label)

func all_gear()->void:
	for row in Shop.CATALOG:
		var s=Shop.new()
		if row.kind!="passive":
			s.add_gold(100)
			check(s.buy(row.id) and not s.can_upgrade(row.id) and s.upgrade_cost(row.id)==0,"Consumable is separate: "+row.id)
			continue
		var price:int=row.price
		var cost3:=ceili(price*1.5)
		s.add_gold(2*price+cost3-1)
		check(s.buy(row.id) and s.item_tier(row.id)==1 and s.upgrade_cost(row.id)==price,"I / quote II: "+row.id)
		check(not s.upgrade(row.id,3,2) and s.item_tier(row.id)==1,"No skipping: "+row.id)
		check(s.upgrade(row.id,2,1) and s.item_tier(row.id)==2,"II purchase: "+row.id)
		check(s.upgrade_cost(row.id)==cost3 and not s.can_upgrade(row.id) and not s.upgrade(row.id),"III quote just out of reach: "+row.id)
		s.add_gold(1)
		check(not s.upgrade(row.id,2) and not s.upgrade(row.id,3,1) and s.gold==cost3,"Ice/stale quote cannot charge twice: "+row.id)
		var quote:String=s.upgrade_description(row.id)
		check(s.upgrade(row.id,3,2) and s.gold==0 and s.item_tier(row.id)==3,"Exactly one final payment: "+row.id)
		check(quote==s.tier_description(row.id,3) and s.upgrade_cost(row.id)==0 and s.upgrade_description(row.id)=="","Preview matches III; no further quote: "+row.id)
		s.add_gold(100)
		check(not s.upgrade(row.id) and s.gold==100 and s.equipment==[row.id],"Cannot double spend or duplicate slot")
		for stat in row.bonuses:
			check(s.bonus(stat)==row.bonuses[stat]*2,"Two times original at III (not cumulative): "+row.id+"/"+stat)

func spend_all(r)->void:
	for track in [0,1]:
		while r.points>0 and r.skill_ranks[track]<Run.MAX_SKILL_RANK: r.upgrade(track)

func campaign(hero:int,seed_value:int)->void:
	var r=Run.new()
	r.prepare_run(hero,seed_value)
	check(r.buy("edge"),"Buy edge in initial shop")
	for st in range(4):
		if st==1:
			check(r.buy("heart") and r.buy("health_potion"),"Earned gold pays for armour + potion")
		if st<2: check(not r.can_upgrade_item("edge"),"Ordinary shop does not sell an upgrade")
		if st==2 or st==3:
			var tier:int=st-1
			var missing_hp:=31.0
			r.hp=r.max_hp-missing_hp
			check(r.equipment_tier_cap()==st and r.can_upgrade_item("edge"),"Stage cap + funds")
			for id in ["edge","heart"]:
				check(r.upgrade_item(id,tier) and not r.upgrade_item(id,tier) and r.shop.item_tier(id)==st,"Prep per-tier purchase + stale protection: "+id)
			check(r.shop.stack_count(0)==1 and is_equal_approx(r.max_hp-r.hp,missing_hp),"Caps increased once; deficits and consumed-slot counts preserved")
		check(r.begin_prepared_stage(),"Natural shop start")
		check(not r.can_upgrade_item("edge") and not r.upgrade_item("edge"),"Cannot upgrade during combat")
		for e in r.foes.duplicate():
			if e.style=="night_butcher": continue
			r.harm(e,99999.0)
			r.advance(1.0/60,0,false)
			spend_all(r)
		if st==1: check(r.skill_ranks[0]==6 and r.skill_ranks[1]==1,"Focused rank VI reachable in ordinary cave")
		if st<3:
			r.p=Vector2(r.gate_x(),r.FLOOR)
			check(r.enter_gate(),"Clearing foes advances to next shop")
	check(r.foes.size()==1 and r.foes[0].style=="night_butcher" and not r.final_boss_defeated and r.skill_ranks==[6,6] and r.level==11,"Both VI earned before final boss; no XP injection")
	check(r.shop.bonus("damage")==28 and r.shop.bonus("max_hp")==300,"Full gear remains equipped")
	r.gain_xp(999999)
	check(r.points==0 and r.xp==0 and r.xp_target()==0,"No leveling/points overflow at cap")
	var saved_mana:float=r.mana
	r.ability(0)
	match hero:
		0: check(is_equal_approx(r.fury,r.fury_duration(6)) and r.fury_duration(6)>r.fury_duration(5),"Rank VI Fury triggers")
		1: check(r.frost_damage(6)>r.frost_damage(5) and is_equal_approx(r.archer_burst[0].x,r.frost_damage(6)),"Rank VI frost arrow actually queued")
		2: check(r.butcher.power_rank==6 and r.butcher_hook_damage(6)>r.butcher_hook_damage(5),"Rank VI hook uses new damage")
	check(r.mana<saved_mana and r.skill_ranks==[6,6],"Uses fully upgraded skill")
	r.prepare_run(hero,seed_value)
	check(r.skill_ranks==[1,1] and r.points==0 and r.shop.item_tier("edge")==0,"New run resets progression")

func skill_pair()->void:
	for h in range(3):
		var r=Run.new()
		r.start(h,25)
		r.gain_xp(1444)
		spend_all(r)
		match h:
			0:
				r.ability(1)
				check(r.marks.size()==1 and r.marks[0].damage==358.0 and is_equal_approx(r.marks[0].boost,.50) and is_equal_approx(r.marks[0].duration,5.75),"Rank VI mark damage, vulnerability and time in actual payload")
			1:
				r.ability(1)
				check(r.archer_burst.size()==3 and r.archer_burst[0].x==178.0 and r.archer_burst[2].x==178.0,"Rank VI volley damage per arrow, unchanged burst count")
			2:
				var target:Dictionary=r.foes[0]
				target.x=r.p.x+52.0; target.home=target.x; target.y=r.p.y; target.hover=0.0
				target.hp=1000.0; target.max_hp=1000.0; target.speed=0.0
				r.foes.assign([target]);r.combat_solids.clear()
				r.ability(1)
				for i in 12: r.advance(1.0/60,0,false)
				check(is_equal_approx(target.hp,665.0),"Rank VI cleave actually deals 335 damage")
		r.points=1
		r.upgrade(0);r.upgrade(1)
		check(r.points==1 and r.skill_ranks==[6,6],"Neither capped skill takes an extra point")

func _initialize()->void:
	all_gear()
	skill_pair()
	for h in range(3):
		for seed_value in [3,67,239]: campaign(h,seed_value)
	print("v19 progression: ",checks," checks, ",bad.size()," failed: ",bad.slice(0,8))
	quit(0 if bad.is_empty() else 1)
