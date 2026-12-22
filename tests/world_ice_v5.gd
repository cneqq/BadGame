extends SceneTree

const World = preload("res://game/world.gd")
const F := World.FLOOR
const ICE := 2
const SAMPLE_COUNT := 128
const PLAYER_RADIUS := 19.0
const ASSETS := {"ice_bg":Vector2i(960,540), "ice_floor":Vector2i(256,120),
	"ice_rock":Vector2i(128,80), "ice_scaffold":Vector2i(192,24),
	"prop_ice_arch":Vector2i(232,180), "prop_ice_crystal":Vector2i(88,76), "prop_ice_formation":Vector2i(112,164)}
var failures: Array[String] = []
var orders := {}
var tiles := {}
var world = World.new()

func check(ok: bool, label: String) -> void:
	if not ok and failures.size() < 12:
		failures.append("%s (seed %s)" % [label,world.run_seed])

func _initialize() -> void:
	check(World.NAMES.size() >= 3 and World.NAMES[ICE] == "Ледяная пещера","third level name")
	for asset in ASSETS:
		var svg := FileAccess.get_file_as_string("res://assets/%s.svg" % asset)
		var art := Image.new()
		check(art.load_svg_from_string(svg) == OK and art.get_size() == ASSETS[asset],"missing/unreadable texture "+asset)
	for i in range(SAMPLE_COUNT):
		var seed_value := i if i % 2 == 0 else -i
		world.generate(seed_value)
		validate_ice()
		var layout := snapshot()
		world.generate(seed_value)
		check(layout == snapshot(),"identical seed changed layout")
	check(orders.size() >= 20 and tiles.size() >= 100,"ice layouts do not vary enough")
	if not failures.is_empty():
		for label in failures: push_error(label)
		quit(1)
		return
	print("Ice generation: %s seeds, %s room orders, %s tower/ladder layouts, all 8 neutrals and one end boss reachable; %s SVGs rasterized." % [SAMPLE_COUNT,orders.size(),tiles.size(),ASSETS.size()])
	quit(0)

func snapshot() -> String:
	return var_to_str([world.width(ICE),world.gate_x(ICE),world.rocks(ICE),world.scaffolds(ICE),world.ladders(ICE),world.enemies(ICE),world.props(ICE)])

func support(x: float, y: float) -> int:
	if is_equal_approx(y,world.floor_y_at(ICE,x)):
		for rock in world.rocks(ICE):
			if x+PLAYER_RADIUS > rock.position.x and x-PLAYER_RADIUS < rock.end.x: return -1
		return 0
	var decks: Array = world.scaffolds(ICE)
	for i in range(decks.size()):
		var d: Rect2 = decks[i]
		if is_equal_approx(y,d.position.y) and x >= d.position.x+PLAYER_RADIUS and x <= d.end.x-PLAYER_RADIUS:
			return 1+i
	return -1

func validate_ice() -> void:
	var foes: Array = world.enemies(ICE)
	var rocks: Array = world.rocks(ICE)
	var decks: Array = world.scaffolds(ICE)
	var width: float = world.width(ICE)
	var terminal: float = world.gate_x(ICE)
	var names := []
	for room in world.chunks(ICE):
		check(not names.has(room.id),"duplicate ice room")
		names.append(room.id)
	check(names.size() == 4,"missing ice room")
	orders[str(names)] = true
	tiles[var_to_str([rocks,decks,world.ladders(ICE)])] = true
	check(foes.size() == 9 and foes.back()[0] == 5,"wrong boss placement/count")
	var boss: Array = foes.back()
	check(boss[2] == F and boss[3] == 0 and boss[4] == 0,"boss must stand on ground")
	check(boss[1]+250.0 < terminal and terminal+100.0 < width,"not enough retreat room behind boss")
	check(support(130,F) == 0,"blocked entrance")
	var terminal_clear := Rect2(boss[1]-480,0,width-boss[1]+480,F+1)
	for rock in rocks:
		check(rock.size.y <= 76 and rock.end.y == F and not terminal_clear.intersects(rock),"rock too high or inside the boss clearing")
	for deck in decks:
		check(not terminal_clear.intersects(deck),"platform inside the boss clearing")
	var edges := {}
	for i in range(decks.size()+1): edges[i] = []
	for rung in world.ladders(ICE):
		var x: float = rung.get_center().x
		var b := support(x,rung.end.y)
		var t := support(x,rung.position.y)
		check(t > 0 and b >= 0 and t != b and not terminal_clear.intersects(rung),"disconnected or misplaced ladder")
		if t <= 0 or b < 0: continue
		edges[t].append(b)
		edges[b].append(t)
		check(world.ladder_for(ICE,Vector2(x,rung.end.y),-1) == rung,"blocked ladder bottom")
		check(world.ladder_for(ICE,Vector2(x,rung.position.y),1) == rung,"blocked ladder top")
	var reached := {0:true}
	var todo := [0]
	while not todo.is_empty():
		var node: int = todo.pop_back()
		for neighbor in edges[node]:
			if not reached.has(neighbor):
				reached[neighbor] = true
				todo.append(neighbor)
	check(reached.size() == decks.size()+1,"elevated platform not connected")
	for i in range(foes.size()):
		var e: Array = foes[i]
		var at := support(e[1],e[2])
		check(reached.has(at),"actor has no reachable deck")
		if i < foes.size()-1:
			check(e[0] == World.SPECIES[ICE][i] and e[1] < boss[1]-475,"regular foe inside clearing or incorrect roster")
		if at > 0:
			check(support(e[3],e[2]) == at and support(e[4],e[2]) == at,"patrol outside platform")
	for p in world.props(ICE):
		check(p.w*0.5 <= p.x and p.x+p.w*0.5 <= width and p.h <= p.y and p.y <= world.floor_y_at(ICE,p.x)+.001,"art outside bounds")
