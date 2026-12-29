extends RefCounted

const Loot = preload("res://game/loot_props.gd")
const Spawn = preload("res://game/foe_spawn.gd")
enum Kind { ALTAR, WAVES, FORGE, MERCHANT, CHESTS, MIRROR, VAULT }
const TITLES := ["Проклятый алтарь","Испытание волнами","Заброшенная кузница",
	"Тайный торговец","Сокровищница","Зеркальная арена","Тайный склеп"]
const PRICE := 105
const RADIUS := 480.0
const RETURN_TIME := 2.0
var return_by := -1.0
var kind := -1
var marsh := false
var foot := Vector2.INF
var complete := false
var wave := 0
var next_wave := -1.0
var message := ""
var message_until := 0.0
var fighters: Array[Dictionary] = []

func title() -> String:
	if marsh:
		match kind:
			Kind.CHESTS: return "Затонувший груз"
			Kind.FORGE: return "Кузница у переправы"
			Kind.VAULT: return "Склеп в трясине"
	return TITLES[kind] if kind>=0 else ""

func enter(r) -> void:
	var random := RandomNumberGenerator.new()
	random.seed=hash([r.world.run_seed,"encounters-v1"])
	var pool := range(TITLES.size()-1)
	for stage in range(r.stage+1):
		if stage==1: pool.append(Kind.VAULT)
		kind=pool.pop_at(random.randi_range(0,pool.size()-1))
	var world=r.world
	var stage: int=r.stage
	var gap=world.short_gap(stage)
	var geometry := {"rocks":r.rocks(),"scaffolds":r.scaffolds(),"ladders":r.ladders(),
		"enemies":world.enemies(stage),"props":world.props(stage)}
	var end := int(minf(r.gate_x()-540,world.crossing(stage).left-260))
	if end<=520: return
	var start := random.randi_range(520,end)
	var backup := Vector2.INF
	for step in range(0,end-245,13):
		var x := 245.0+posmod(start-245+step,end-245)
		if absf(x-world.cabin(stage))<310 or (r.tools.offer!="" and absf(x-r.tools.site.x)<145): continue
		if gap and (gap.inside(x) or gap.inside(x-130) or gap.inside(x+130)): continue
		var y: float=r.floor_y_at(x)
		if y>world.FLOOR+60 or not Loot._clear(world,stage,geometry,r.loot.objects,Loot.CHEST,x,y): continue
		if not safe_lane(r,x,y):
			if kind not in [Kind.WAVES,Kind.MIRROR] and not backup.is_finite(): backup=Vector2(x,y)
			continue
		foot=Vector2(x,y)
		return
	if backup.is_finite(): foot=backup
	elif stage==3:
		# The night camp has a level stretch before its first room.
		for x in [285.0,265.0,315.0,220.0]:
			if r.tools.offer!="" and absf(x-r.tools.site.x)<130: continue
			if safe_lane(r,x,r.floor_y_at(x)):
				foot=Vector2(x,r.floor_y_at(x))
				return

func safe_lane(r,x: float,y: float) -> bool:
	for dx in [-110,-65,0,65,110]:
		if absf(r.floor_y_at(x+dx)-y)>18: return false
	var area := Rect2(x-130,y-90,260,86)
	for obstacle in r.combat_solids:
		if obstacle.intersects(area): return false
	return true

func near(r) -> bool:
	return foot.is_finite() and not complete and wave==0 and r.state=="combat" and r.hp>0 \
		and r.grounded and not r.climbing and not r.gear_dash_active() and not r.night_controls_locked() \
		and absf(r.p.x-foot.x)<62 and absf(r.p.y-foot.y)<24 and not r.tools.active()

func payout(r) -> int:
	match kind:
		Kind.WAVES: return r.reward_amount(75+10*r.stage)
		Kind.MIRROR: return r.reward_amount(65+10*r.stage)
		Kind.FORGE: return r.reward_amount(30)
		Kind.CHESTS: return r.reward_amount(80 if marsh else 55)
		Kind.VAULT: return r.reward_amount(45)
	return 0

func options(r) -> Array:
	match kind:
		Kind.ALTAR: return [["Принять проклятие","−10% макс. здоровья, +20% урона до конца забега"]]
		Kind.WAVES: return [["Начать испытание","Выдержи три волны и получи %d золота"%payout(r)]]
		Kind.MIRROR: return [["Вызвать отражение","Победи свою копию и получи %d золота"%payout(r)]]
		Kind.FORGE:
			var rows := []
			for id in r.shop.equipment:
				var tier: int=r.shop.item_tier(id)
				if tier<3: rows.append([r.shop.item_name(id),"Бесплатно до уровня %s · основная ветка"%("II" if tier==1 else "III"),id])
			if rows.is_empty(): rows.append(["Продать металл","+%d золота"%payout(r),""])
			return rows
		Kind.MERCHANT:
			return [["Стальная кожа","−12%% входящего урона · %d золота"%PRICE,"armor"],
				["Быстрые руки","+15%% к скорости атак · %d золота"%PRICE,"speed"]]
		Kind.CHESTS:
			return [["Золотой","+%d золота"%payout(r)],
				["Лунный","+%d маны"%ceili(minf(120,r.missing_mana()))],
				["Рубиновый","+%d здоровья"%ceili(minf(220,r.max_hp-r.hp))]]
		Kind.VAULT:
			if r.tools.held=="": return []
			var reward := "+%d золота"%payout(r)
			if r.missing_mana()>0.0: reward+=" и полное восстановление маны"
			return [["Забрать клад",reward]]
	return []

func description(r) -> String:
	match kind:
		Kind.ALTAR: return "Алтарь требует часть твоей жизненной силы."
		Kind.WAVES,Kind.MIRROR: return "За границей арены у тебя будет 2 секунды, чтобы вернуться."
		Kind.FORGE: return "Улучши предмет или продай металл, если улучшать нечего."
		Kind.MERCHANT: return "Выбери одно усиление до конца забега. У тебя %d золота."%r.shop.gold
		Kind.CHESTS: return "Открой один сундук. Остальные исчезнут."
		Kind.VAULT:
			match r.tools.held:
				"hook": return "Крюк-кошка цепляется за люк над запертой дверью."
				"harpoon": return "Гарпун срывает заржавевший засов."
				"lamp": return "Свет фонаря проявляет скрытую дверь."
			return "Чтобы попасть внутрь, найди любой инструмент."
	return ""

func unavailable(r,index: int) -> String:
	if kind==Kind.MERCHANT and r.shop.gold<PRICE: return "Не хватает золота"
	if kind==Kind.CHESTS:
		if index==1:
			if not r.has_mana_pool(): return "Только во второй форме"
			if r.missing_mana()<=0.0: return "Мана полна"
		if index==2 and r.hp>=r.max_hp: return "Здоровье полное"
	return ""

func choose(r,index: int) -> bool:
	if not near(r): return false
	var rows := options(r)
	if index<0 or index>=rows.size() or not unavailable(r,index).is_empty(): return false
	match kind:
		Kind.ALTAR:
			r.cursed=true
			r.refresh_equipped_caps()
		Kind.FORGE:
			if rows[index][2]=="":
				r.shop.add_gold(payout(r))
			else:
				if not r.shop.forge(rows[index][2]): return false
				r.refresh_equipped_caps()
		Kind.MERCHANT:
			if not r.shop.spend(PRICE): return false
			r.blessing=rows[index][2]
		Kind.CHESTS:
			match index:
				0: r.shop.add_gold(payout(r))
				1: r.restore_mana(120.0)
				2: r.hp=minf(r.max_hp,r.hp+220)
		Kind.VAULT:
			r.restore_mana(r.missing_mana())
			r.shop.add_gold(payout(r))
		Kind.MIRROR,Kind.WAVES:
			start_wave(r)
			return true
		_: return false
	complete=true
	message=rows[index][0]+" · "+rows[index][1] if kind==Kind.FORGE else rows[index][1]
	message_until=r.elapsed+2.4
	r.audio_cue.emit("coin")
	return true

func start_wave(r) -> void:
	wave+=1
	next_wave=-1.0
	var templates: Array[Dictionary]=[]
	Spawn.populate(r.world,r.stage,templates)
	var base: Dictionary=templates.filter(func(e): return not e.is_boss)[0]
	var count := 1 if kind==Kind.MIRROR else wave
	for i in count:
		var e := base.duplicate(true)
		var side := 1 if r.p.x<=foot.x else -1
		var dx: float=[105,-105,52][i]*side
		e.x=foot.x+dx
		e.y=r.floor_y_at(e.x)
		e.home=e.x
		e.home_y=e.y
		e.low=foot.x-450
		e.high=foot.x+450
		e.combat_id=r.elites.next_id
		r.elites.next_id+=1
		e.event_enemy=true
		e.optional_spawn=false
		e.alert=true
		e.aggro_time=8.0
		e.cooldown=.7
		e.gold=0
		e.xp=0
		e.hover=0.0
		e.style="melee"
		e.speed=108.0
		e.range=73.0
		e.windup=.58
		e.recovery=1.2
		e.h=55.0
		e.sprite="creature_mole"
		e.name="Страж"
		e.hp=100.0+35*r.stage+20*wave
		e.damage_min=16.0+6*r.stage
		if kind==Kind.MIRROR:
			e.reflection=true
			e.name="Отражение"
			e.sprite=r.hero_data().sprite
			e.h=81.0
			e.speed=r.PLAYER_SPEEDS[r.hero]*.74
			e.range=335.0 if r.hero==1 else 105.0
			e.style="bolt" if r.hero==1 else "melee"
			e.hp=r.max_hp*.82
			e.damage_min=(r.stats().damage_min+r.shop.bonus("damage"))*.74
			e.recovery=.78
		e.damage_max=e.damage_min+6
		e.max_hp=e.hp
		r.foes.append(e)
		fighters.append(e)
	r.audio_cue.emit("swing")

func step(r) -> void:
	if wave==0 or complete or r.hp<=0: return
	if r.p.distance_to(foot)<=RADIUS:
		return_by=-1.0
	elif return_by<0:
		return_by=r.elapsed+RETURN_TIME
	if return_by>=0:
		if r.elapsed<return_by: return
		for e in fighters: r.foes.erase(e)
		for i in range(r.bolts.size()-1,-1,-1):
			if r.bolts[i].get("source",{}).get("event_enemy",false): r.bolts.remove_at(i)
		fighters.clear()
		complete=true
		message="Испытание прервано"
		message_until=r.elapsed+2.0
		return
	if fighters.any(func(e): return e.hp>0): return
	fighters.clear()
	if kind==Kind.WAVES and wave<3:
		if next_wave<0: next_wave=r.elapsed+1.3
		if r.elapsed>=next_wave: start_wave(r)
		return
	complete=true
	var gold := payout(r)
	r.shop.add_gold(gold)
	message="Победа  ·  +%d золота"%gold
	message_until=r.elapsed+2.4
	r.audio_cue.emit("coin")
