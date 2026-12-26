extends RefCounted

const Loot := preload("res://game/loot_props.gd")
const HARPOON := "harpoon"
const HOOK := "hook"
const LAMP := "lamp"
const IDS := [HARPOON,HOOK,LAMP]
const NAMES := {HARPOON:"Гарпун",HOOK:"Крюк-кошка",LAMP:"Фонарь искателя"}
const HINT := {HARPOON:"Притягивает тебя к врагу впереди.",HOOK:"Подтягивает тебя на верхний настил.",LAMP:"Подсвечивает ящики и сундуки рядом."}
const COOLDOWN := {HARPOON:5.0,HOOK:4.0}
const REACH := 360.0
const SPEED := 800.0
var held := ""
var offer := ""
var site := Vector2.ZERO
var ready_at := 0.0
var anchor := Vector2.ZERO
var aim := Vector2.INF
var _next_aim := 0.0
var _target: Dictionary = {}
var _deck := Rect2()
var _until := 0.0

# Shuffle the three tools and a blank stage independently of map and combat RNG.
func enter(r) -> void:
	stop()
	aim = Vector2.INF
	_next_aim = 0.0
	offer = ""
	if held!="": return
	var random := RandomNumberGenerator.new()
	random.seed = hash([r.world.run_seed,"field-tools-v1"])
	var order := IDS.duplicate()
	while order.size()<r.World.NAMES.size(): order.append("")
	for i in range(order.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var prev = order[i]
		order[i] = order[j]
		order[j] = prev
	if order[r.stage]=="": return
	offer = order[r.stage]
	var world = r.world
	var stage: int = r.stage
	var gap = world.short_gap(stage)
	var end := int(minf(r.gate_x()-450,world.crossing(stage).left-150))
	var start := random.randi_range(400,maxi(400,end))
	var geometry := {"rocks":r.rocks(),"scaffolds":r.scaffolds(),"ladders":r.ladders(),
		"enemies":world.enemies(stage),"props":world.props(stage)}
	for dx in range(0,maxi(1,end-380),28):
		var x := 380.0+posmod(start-380+dx,maxi(1,end-380))
		if absf(x-world.cabin(stage))<260 or (gap and gap.inside(x)): continue
		var y: float = r.floor_y_at(x)
		if y>world.FLOOR+65 or not Loot._clear(world,stage,geometry,r.loot.objects,Loot.CHEST,x,y): continue
		site = Vector2(x,y)
		return
	# Spawn is always accessible, even if a future map has no free sites.
	site = Vector2(180,r.floor_y_at(180))

func nearby(r) -> bool:
	return offer!="" and held=="" and r.state=="combat" and r.hp>0 and r.grounded and not r.climbing \
		and not r.night_controls_locked() and not r.gear_dash_active() and absf(r.p.x-site.x)<=68 \
		and absf(r.p.y-site.y)<=26 and r.clear_line(r.p-Vector2(0,32),site-Vector2(0,26))

func take(r) -> bool:
	if not nearby(r): return false
	held = offer
	offer = ""
	r.audio_cue.emit("coin")
	return true

func active() -> bool:
	return _until>0

func stop() -> void:
	_until = 0.0
	_target = {}
	_deck = Rect2()

func _enemy(r) -> Dictionary:
	var best := REACH
	var result := {}
	for e in r.foes:
		if e.hp<=0 or (e.x-r.p.x)*r.face<54: continue
		var center: Vector2 = r.foe_center(e)
		var origin: Vector2 = r.p-Vector2(0,34)
		var distance := origin.distance_to(center)
		if distance>best or absf(center.y-origin.y)>150 or not r.clear_line(origin,center): continue
		result = e
		best = distance
	return result

func _ledge(r) -> Dictionary:
	var result := {}
	var best := REACH
	for deck: Rect2 in r.scaffolds():
		var height: float = r.p.y-deck.position.y
		if height<38 or height>240 or deck.size.x<32: continue
		var x := clampf(r.p.x+r.face*100,deck.position.x+14,deck.end.x-14)
		var point := Vector2(x,deck.position.y)
		var distance := point.distance_to(r.p)
		if (x-r.p.x)*r.face<0 or distance>best: continue
		if r.segment_limit(r.p-Vector2(0,25),point-Vector2(0,25),true)<1.0: continue
		best = distance
		result = {"deck":deck,"point":point}
	return result

# Preview is throttled. Activation always checks the live geometry again.
func preview(r) -> void:
	if held=="" or held==LAMP or r.elapsed<ready_at or r.elapsed<_next_aim: return
	_next_aim = r.elapsed+0.1
	aim = Vector2.INF
	if held==HOOK:
		aim = _ledge(r).get("point",Vector2.INF)
	else:
		var foe := _enemy(r)
		if not foe.is_empty(): aim = r.foe_center(foe)

func use(r) -> String:
	if held=="" or r.state!="combat" or r.hp<=0 or r.elapsed<ready_at or active(): return ""
	if held==LAMP: return "Фонарь работает постоянно"
	if r.night_controls_locked() or r.gear_dash_active() or r.diving or r.climbing or r.ascent_rail.has_area() \
		or r.gust_push!=0 or r.archer_plant>0 or not r.butcher.action.is_empty() or r._mine_lift.moving and r._mine_lift.occupied:
		return "Сейчас нельзя"
	if held==HARPOON:
		_target = _enemy(r)
		if _target.is_empty(): return "Впереди нет доступной цели"
		anchor = r.foe_center(_target)
	else:
		var ledge := _ledge(r)
		if ledge.is_empty(): return "Впереди нет настила выше"
		_deck = ledge.deck
		anchor = ledge.point
	r._swing.detach(r)
	r._crumble.detach(r)
	r.creep_ride.leave(r)
	r._ice_slide.reset()
	r.dropping_through = false
	r.clear_dash_taps()
	r.audio_cue.emit("swing")
	aim = Vector2.INF
	_until = r.elapsed+0.6
	ready_at = r.elapsed+COOLDOWN[held]
	return ""

# Only supply velocity. The normal movement sweep resolves walls, banks and feet.
func pull(r,dt: float) -> void:
	if not active(): return
	if dt<=0 or r.elapsed>=_until or r.gust_push!=0 or r.night_controls_locked() or r.gear_dash_active() or r.diving or r.climbing:
		stop()
		return
	var destination: Vector2
	if held==HARPOON:
		if _target.is_empty() or _target.hp<=0:
			stop()
			return
		anchor = r.foe_center(_target)
		if absf(anchor.x-r.p.x)<=47 or not r.clear_line(r.p-Vector2(0,34),anchor):
			stop()
			return
		destination = anchor+Vector2(-46*signf(anchor.x-r.p.x),34)
	else:
		if not r.scaffolds().has(_deck):
			stop()
			return
		destination = anchor-Vector2(0,4)
	var offset: Vector2 = destination-r.p
	if offset.length()<=SPEED*dt:
		r.v = offset/dt
		stop()
	else:
		r.v = offset.normalized()*SPEED
