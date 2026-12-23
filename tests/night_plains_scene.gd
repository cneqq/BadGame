extends SceneTree
# Black-box regression for the fourth area's regional assets. Follow the real
# menu, portal, draft and shop entry points; only earlier boss damage and
# earlier travel distances are abbreviated. Isolate night geometry from AI.
const DT := 1.0 / 60.0
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
const ASSETS := [
	"backgrounds/aqueduct", "backgrounds/camp", "structures/cart", "structures/palisade",
	"structures/pier_short", "structures/pier_tall", "structures/refuge", "structures/stairs"
]
var issues: Array[String] = []
var checks := 0
var draws := 0
var loaded: Dictionary = {}
var night_taps := 0

func _initialize() -> void: call_deferred("exercise")

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		issues.append(label)
		if issues.size() <= 15: push_error(label)

func finger(v, rect: Rect2, on: bool, id: int) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = id
	ev.pressed = on
	ev.position = v.get_global_transform_with_canvas() * rect.get_center()
	v._input(ev)

func tap(v, rect: Rect2) -> void:
	finger(v,rect,true,1)
	finger(v,rect,false,1)

func inspect_frame(v) -> void:
	var before := draws
	v.queue_redraw()
	await process_frame
	await process_frame
	ck(draws > before,"night arena actually draws after camera movement")
	for key in ASSETS:
		if ResourceLoader.has_cached("res://assets/night_plains/"+key+".webp"):
			loaded[key] = true

# Never teleport between platforms. Resolve the real production colliders and
# attempt the jump at stock movement speed for each hero, including the slowest.
func walk_to(r, x: float) -> void:
	for i in range(1600):
		if absf(x-r.p.x)<.03: break
		var axis:=clampf((x-float(r.p.x))/(r.PLAYER_SPEEDS[r.hero]*DT),-1.0,1.0)
		r.move(DT,axis,0.0)

func leap_to(r, deck: Rect2) -> bool:
	var x := deck.get_center().x
	r.jump()
	for i in range(100):
		var axis:=clampf((x-float(r.p.x))/(r.PLAYER_SPEEDS[r.hero]*DT),-1.0,1.0)
		r.move(DT,axis,0.0)
		if r.grounded:
			return absf(r.p.y-deck.position.y)<.06 and absf(r.p.x-x)<20.0
	return false

func upper(hero: int) -> void:
	var r=preload("res://game/run_model.gd").new()
	r.start(hero,73); r.stage=3; r.enter_stage()
	var piers:Array[Rect2]=[]
	var steps:Array[Rect2]=[]
	for deck:Rect2 in r.scaffolds():
		if deck.get_center().x>450 and deck.get_center().x<910: piers.append(deck)
		if deck.get_center().x>1240 and deck.get_center().x<1620: steps.append(deck)
	piers.sort_custom(func(a,b): return a.position.x<b.position.x)
	steps.sort_custom(func(a,b): return a.position.x<b.position.x)
	ck(piers.size()==3 and steps.size()>=4,"authored stone ledges and steps physically exist in both scenes")
	if piers.size()!=3 or steps.size()<4: return
	walk_to(r,piers[0].get_center().x)
	for i in range(piers.size()):
		ck(leap_to(r,piers[i]),"hero %s can land on aqueduct pier %s" % [hero,i])
		walk_to(r,piers[i].end.x-2.0)
	ck(r.drop_one_level(),"can drop from an aqueduct pier instead of backtracking")
	for i in range(150): r.move(DT,0.0,0.0)
	ck(r.grounded and absf(r.p.y-r.floor_y_at(r.p.x))<.06,"underpass accessible by drop")
	for deck:Rect2 in steps:
		walk_to(r,deck.get_center().x)
		ck(absf(r.p.y-deck.position.y)<.08 and r.grounded,"small stairs ascend without jump taps for hero "+str(hero))
	steps.reverse()
	for deck:Rect2 in steps:
		walk_to(r,deck.get_center().x)
		ck(absf(r.p.y-deck.position.y)<.08 and r.grounded,"small stairs descend without jump taps for hero "+str(hero))

func exercise() -> void:
	for h in range(3): upper(h)
	var v = load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v)
	v.set_process(false)
	v.set_physics_process(false)
	v.soundscape.set_muted(true)
	v.draw.connect(func(): draws += 1)
	tap(v,v.home_art.action_rect(0))
	tap(v,v.HERO_PICK[0])
	var r = v.model
	ck(r.stage==0 and r.state=="combat" and v.overlay=="","intro omits the starting shop")
	for st in range(3):
		ck(r.stage == st and r.state == "combat","normal game started stage "+str(st))
		if st > 0:
			var boss: Dictionary = {}
			for e in r.foes:
				if e.get("is_boss",false) and not e.get("mini_boss",false): boss=e
			ck(not boss.is_empty(),"earlier guardian present")
			if boss.is_empty(): break
			r.harm(boss,boss.hp+100000.0,false)
			v._physics_process(DT)
		r.p = Vector2(r.gate_x(),r.floor_y_at(r.gate_x()))
		tap(v,v.GATE)
		ck(Draft.on_arena(v),"portal opens the real passive screen")
		tap(v,v.SHOP_START)
	ck(r.stage == 3 and r.state == "combat" and v.overlay == "","night entered via third shop")
	var crossing=r.world.crossing(3)
	var opened_via_touch:=false
	var foes: Array[Dictionary] = r.foes.duplicate()
	var boss: Dictionary = {}
	for e in foes:
		if e.get("is_boss",false) and not e.get("mini_boss",false) and e.style == "night_butcher": boss=e
	ck(not boss.is_empty() and not r.final_boss_defeated and not r.gate_open(),"Butcher and final victory gate unchanged")
	# Fixtures only from here: isolate actual touch/physics and original draw
	# path from attacks while measuring slopes and room-to-room connections.
	r.foes.clear()
	for dir in [1,-1]:
		var start: float = r.p.x
		var goal: float = r.gate_x() if dir == 1 else 140.0
		var key := "right" if dir == 1 else "left"
		var min_ground := INF
		var max_ground := -INF
		var left_entry := false
		var past_rooms := false
		finger(v,v.hud_control_rect(key),true,0)
		for frame in range(2500):
			var old_x: float = r.p.x
			v._physics_process(DT)
			if not opened_via_touch and r.world_action()=="bridge":
				tap(v,v.hud_action_rect("loot"))
				opened_via_touch=crossing.opened>=0.0
			var ground: float = r.floor_y_at(r.p.x)
			min_ground = minf(min_ground,ground)
			max_ground = maxf(max_ground,ground)
			if r.p.x < 400.0: left_entry=true
			if r.p.x > 1650.0: past_rooms=true
			if frame % 45 == 0: await inspect_frame(v)
			if (r.p.x-goal)*dir >= -3.0: break
			if absf(r.p.x-old_x) < .02 and r.grounded:
				tap(v,v.hud_control_rect("jump"))
				night_taps += 1
		finger(v,v.hud_control_rect(key),false,0)
		ck(absf(start-r.p.x)>1600.0 and (r.p.x-goal)*dir >= -3.0,"night traversable in direction "+str(dir))
		ck(left_entry and past_rooms and max_ground-min_ground>=15.0,"playable ravine, not painted-on ground")
	ck(opened_via_touch,"real touch opens the required fourth crossing on the outward journey")
	for key in ASSETS: ck(loaded.has(key),"playable scene must load "+key+".webp")
	if not boss.is_empty():
		r.foes.assign(foes)
		r.harm(boss,boss.hp+100000.0,false)
		v._physics_process(DT)
		ck(r.state=="won" and r.final_boss_defeated and not r.foes.is_empty(),"only boss defeat wins with optional foes alive")
	v.queue_free()
	await process_frame
	print("Night scene: ",checks," checks, ",loaded.size(),"/8 scene-owned textures, ",draws," headless arena draws, ",night_taps," jump taps, ",issues.size()," failures.")
	quit(0 if issues.is_empty() else 1)
