extends RefCounted
## Run-owned choices. Draft RNG never consumes the deterministic world or combat RNG.
const OFFER_COUNT := 3
const HUNTER := 0
const ARCHER := 1
const BUTCHER := 2

const BLOOD_TICKS := 3
const BLOOD_TICK_SECONDS := 1.0
const BLOOD_TICK_DAMAGE := 8.0
const BLOOD_FEAST_BONUS := 0.05
const THIRD_CUT_HIT := 3
const THIRD_CUT_MULT := 2.0
const REDLINE_HP := 0.40
const REDLINE_RECOVERY := 0.80
const BURST_DAMAGE := 40.0
const BURST_RADIUS := 110.0

const DEEP_FREEZE_TIME := 0.45
const SHATTER_MULT := 1.35
const VOLLEY_MULT := 1.20
const COLD_FOCUS_REGEN := 3.0
const ARROW_MANA := 3.0

const HEAVY_HOOK_MULT := 1.30
const MEAT_CLEAVE_MULT := 1.25
const BUTCHER_FEAST_HEAL := .12
const IRON_HIDE_MULT := .85
const SWIFT_CHAIN_REFUND := 1.5

const CARDS := [
	[
		{"id":"bloodletting","name":"Кровопускание","description":"Обычный удар вызывает кровотечение: 8 урона в секунду, 3 сек. Повторный удар лишь обновляет эффект.","icon_id":"bleed"},
		{"id":"blood_feast","name":"Кровавый пир","description":"За убийство Охотник восстанавливает 13% максимального здоровья вместо 8%.","icon_id":"heal"},
		{"id":"third_cut","name":"Третий разрез","description":"Каждый третий попавший обычный удар наносит двойной урон. Промахи не считаются.","icon_id":"attack"},
		{"id":"redline","name":"На грани","description":"При 40% здоровья или меньше задержка между обычными ударами на 20% короче.","icon_id":"speed"},
		{"id":"mark_burst","name":"Разрыв метки","description":"Убийство врага под меткой наносит 40 урона ближайшим врагам в радиусе 110. Взрыв не запускает новые взрывы.","icon_id":"mark"},
	],
	[
		{"id":"deep_freeze","name":"Глубокая заморозка","description":"Морозная стрела обездвиживает врага на 0,45 сек. дольше.","icon_id":"frost"},
		{"id":"shatter","name":"Хрупкий лёд","description":"Обычная стрела наносит на 35% больше урона обездвиженным морозом врагам.","icon_id":"attack"},
		{"id":"sharp_volley","name":"Точный глаз","description":"Прицельный выстрел наносит на 20% больше урона.","icon_id":"volley"},
		{"id":"cold_focus","name":"Холодный разум","description":"Мана восстанавливается на 3 ед./сек. быстрее.","icon_id":"mana"},
		{"id":"recover_arrow","name":"Верная рука","description":"Каждое попадание обычной стрелой возвращает 3 маны.","icon_id":"mana"},
	],
	[
		{"id":"heavy_hook","name":"Тяжёлый крюк","description":"Попадание хуком наносит на 30% больше урона.","icon_id":"hook"},
		{"id":"meat_cleave","name":"Острый тесак","description":"Тяжёлый рассекатель наносит на 25% больше урона.","icon_id":"cleave"},
		{"id":"butcher_feast","name":"Пир Мясника","description":"Убийство Тяжёлым рассекателем восстанавливает 12% максимального здоровья.","icon_id":"heal"},
		{"id":"iron_hide","name":"Железная шкура","description":"Удары и снаряды врагов наносят на 15% меньше урона.","icon_id":"guard"},
		{"id":"swift_chain","name":"Быстрая цепь","description":"Попадание хуком снимает 1,5 сек. с его оставшегося времени перезарядки.","icon_id":"hook"},
	],
	[
		{"id":"heavy_shield","name":"Тяжёлый щит","description":"Удар щитом наносит на 25% больше урона.","icon_id":"attack"},
		{"id":"shield_bell","name":"Гулкий удар","description":"Удар щитом оглушает обычных врагов на 0,25 сек. дольше.","icon_id":"cleave"},
		{"id":"steady_guard","name":"Стойкая защита","description":"Стойка длится на 0,7 сек. дольше.","icon_id":"guard"},
		{"id":"well_drilled","name":"Выучка","description":"Удар щитом перезаряжается на 1 сек. быстрее.","icon_id":"speed"},
		{"id":"calm_breath","name":"Ровное дыхание","description":"Стойка стоит на 10 маны меньше.","icon_id":"mana"},
	],
	[
		{"id":"quick_charge","name":"Концентрация","description":"Полный заряд за 1,05 секунды.","icon_id":"speed"},
		{"id":"weak_spot","name":"Уязвимость","description":"Удар в спину после пинка наносит ×2,4 урона.","icon_id":"attack"},
		{"id":"quick_kick","name":"Подсечка","description":"Перезарядка пинка сокращена до 4 секунд.","icon_id":"cleave"},
		{"id":"bond","name":"Связь","description":"Приспешники живут на 8 секунд дольше.","icon_id":"mana"},
		{"id":"rift","name":"Разлом","description":"Рывок восстанавливается на 25% быстрее.","icon_id":"speed"},
	],
]

var _hero := HUNTER
var _seed := 0
var _offered_stage := -1
var _chosen_stage := -1
var _cards: Array[Dictionary] = []
var _owned: Array[String] = []
var _landed_swings := 0

func reset(hero: int, seed: int) -> void:
	_hero=hero
	_seed=seed
	_offered_stage=-1
	_chosen_stage=-1
	_cards.clear()
	_owned.clear()
	_landed_swings=0

func has(id: String) -> bool:
	return id in _owned

func needs_choice(next_stage: int) -> bool:
	return next_stage>0 and next_stage>_chosen_stage

func options(next_stage: int) -> Array[Dictionary]:
	if not needs_choice(next_stage): return []
	if _offered_stage!=next_stage:
		var pool: Array[Dictionary] = []
		for card in CARDS[_hero]:
			if not has(card.id): pool.append(card)
		var draw_rng := RandomNumberGenerator.new()
		draw_rng.seed=hash([_seed,_hero,next_stage])
		_cards.clear()
		for i in mini(OFFER_COUNT,pool.size()):
			var idx := draw_rng.randi_range(0,pool.size()-1)
			_cards.append(pool[idx])
			pool.remove_at(idx)
		_offered_stage=next_stage
	return _cards.duplicate(true)

func choose(next_stage: int, id: String) -> bool:
	for card in options(next_stage):
		if card.id!=id: continue
		_owned.append(id)
		_chosen_stage=next_stage
		_cards.clear()
		return true
	return false

func active_info() -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	for id in _owned:
		for card in CARDS[_hero]:
			if card.id==id:
				selected.append(card.duplicate(true))
				break
	return selected

func hunter_swing_multiplier() -> float:
	if not has("third_cut"): return 1.0
	_landed_swings=(_landed_swings+1)%THIRD_CUT_HIT
	return THIRD_CUT_MULT if _landed_swings==0 else 1.0

func hunter_swing_recovery(hp: float, cap: float) -> float:
	return REDLINE_RECOVERY if hp<=cap*REDLINE_HP and has("redline") else 1.0

func refresh_bleed(e: Dictionary, elapsed: float) -> void:
	if not has("bloodletting") or e.hp<=0.0: return
	if int(e.get("blood_ticks_left",0))==0:
		e.blood_tick_at=elapsed+BLOOD_TICK_SECONDS
	e.blood_ticks_left=BLOOD_TICKS

func tick_bleeds(r) -> void:
	if not has("bloodletting"): return
	for e in r.foes:
		while e.hp>0.0 and int(e.get("blood_ticks_left",0))>0 and r.elapsed+.000001>=e.blood_tick_at:
			e.blood_ticks_left-=1
			e.blood_tick_at+=BLOOD_TICK_SECONDS
			r.harm(e,BLOOD_TICK_DAMAGE,false,"passive_bleed")

func flush_death_bursts(r) -> void:
	if not has("mark_burst"): return
	for source in r.foes:
		if source.hp>0.0 or not source.get("pending_mark_burst",false): continue
		source.pending_mark_burst=false
		var origin: Vector2 = r.foe_center(source)
		r.effects.append({"pos":origin,"kind":"mark_burst","life":.38,"amount":0})
		for other in r.foes:
			if other.hp<=0.0: continue
			var target: Vector2 = r.foe_center(other)
			if origin.distance_squared_to(target)<=BURST_RADIUS*BURST_RADIUS and r.clear_line(origin,target):
				r.harm(other,BURST_DAMAGE,false,"passive_mark_burst")

func kill_heal_for(shot_kind: String) -> float:
	if has("blood_feast"): return BLOOD_FEAST_BONUS
	if shot_kind=="butcher_cleave" and has("butcher_feast"): return BUTCHER_FEAST_HEAL
	return 0.0
