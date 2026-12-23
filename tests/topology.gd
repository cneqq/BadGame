extends SceneTree

const World = preload("res://game/world.gd")
const N_SEEDS := 128
var world = World.new()
var faults: Array[String] = []
var orders := [{},{}]
var rooms_seen := [{},{}]
var signatures := [{},{}]
var min_counts := [100,100]

func check(ok: bool, why: String) -> void:
	if not ok and faults.size() < 12:
		faults.append("%s (seed %s)" % [why,world.run_seed])

func _initialize() -> void:
	for seed_value in range(N_SEEDS):
		world.generate(seed_value)
		check(world.run_seed == seed_value,"replay seed")
		var before := []
		for stage in range(2):
			validate(stage)
			before.append(snapshot(stage))
		world.generate(seed_value)
		for stage in range(2):
			check(before[stage] == snapshot(stage),"same seed did not reproduce layout, actors and art")
	for stage in range(2):
		var expected := {}
		var catalog: Array = World.PLAINS if stage==0 else World.CAVES
		for room in catalog: expected[room.id]=true
		expected[World.OptionalRoutes.ROOMS[stage].id]=true
		for room in World.ExtraRoutes.ROOMS[stage]: expected[room.id]=true
		check(rooms_seen[stage] == expected,"selected authored encounter IDs differ from the catalog")
		check(orders[stage].size() >= 40,"insufficient different room sequences")
		check(signatures[stage].size() >= 100,"insufficient different gameplay geometry")
	if not faults.is_empty():
		for issue in faults: push_error(issue)
		quit(1)
		return
	print("World: %d seeds × 2 locations; %d plain / %d cave template IDs; %s unique plain / %s cave room orders; %s / %s gameplay geometries. All ladders connected; all encounter spawns reachable. Seed replay includes decor." % [N_SEEDS,rooms_seen[0].size(),rooms_seen[1].size(),orders[0].size(),orders[1].size(),signatures[0].size(),signatures[1].size()])
	quit(0)

func snapshot(stage: int) -> String:
	return var_to_str([world.width(stage),world.gate_x(stage),world.rocks(stage),world.scaffolds(stage),world.ladders(stage),world.enemies(stage),world.props(stage),world.chunks(stage)])

# -1 = no support; 0 = ground, 1..n = platforms. Horizontal paths on level
# floor only have climbable rocks; use exact pre-existing jump/physics envelope.
func support(stage: int, x: float, y: float) -> int:
	if is_equal_approx(y,world.floor_y_at(stage,x)):
		for rock in world.rocks(stage):
			if x+19 > rock.position.x and x-19 < rock.end.x: return -1
		return 0
	var decks: Array = world.scaffolds(stage)
	for i in range(decks.size()):
		var r: Rect2 = decks[i]
		if is_equal_approx(y,r.position.y) and x >= r.position.x+19 and x <= r.end.x-19:
			return 1+i
	return -1

func validate(stage: int) -> void:
	var foes: Array = world.enemies(stage)
	var decks: Array = world.scaffolds(stage)
	var rocks: Array = world.rocks(stage)
	var width: float = world.width(stage)
	var gate: float = world.gate_x(stage)
	check(width > (3400 if stage == 0 else 2650) and gate < width-75,"playable extent")
	check(support(stage,130,World.FLOOR) == 0 and support(stage,gate,World.FLOOR) == 0,"entry or gate obstructed")
	check(foes.size()==(16 if stage==0 else 13),"includes the four ravine guards or mine boss")
	var names := []
	for room in world.chunks(stage):
		check(not names.has(room.id),"duplicate encounter in one run")
		names.append(room.id)
		rooms_seen[stage][room.id] = true
	check(names.size() == 4,"expected four room choices")
	orders[stage][str(names)] = true
	signatures[stage][var_to_str([rocks,decks,world.ladders(stage)])] = true
	for r in rocks:
		check(is_equal_approx(r.end.y, World.FLOOR) and r.size.x >= 40 and r.size.y <= 76,"not a jumpable step")
		check(r.position.x >= 320 and r.end.x < gate-60,"rock intrudes into protected pad")
	for r in decks:
		check(r.position.x > 320 and r.end.x < gate-60 and r.position.y >= 140,"platform intrudes into pad or ceiling")
	var adjacency := {}
	for i in range(decks.size()+1): adjacency[i] = []
	for ladder in world.ladders(stage):
		var x: float = ladder.get_center().x
		var bottom := support(stage,x,ladder.end.y)
		var top := support(stage,x,ladder.position.y)
		check(bottom >= 0 and top > 0 and bottom != top,"ladder without stable landing")
		if bottom < 0 or top <= 0: continue
		adjacency[bottom].append(top)
		adjacency[top].append(bottom)
		check(world.ladder_for(stage,Vector2(x,ladder.end.y),-1) == ladder,"ladder not enterable below")
		check(world.ladder_for(stage,Vector2(x,ladder.position.y),1) == ladder,"ladder not enterable above")
		for r in rocks:
			check(not ladder.intersects(r),"ladder inside rock")
	var reached := {0:true}
	var todo := [0]
	while not todo.is_empty():
		var node: int = todo.pop_back()
		for neighbor in adjacency[node]:
			if not reached.has(neighbor):
				reached[neighbor] = true
				todo.append(neighbor)
	check(reached.size() == decks.size()+1,"unreachable upper deck")
	var elevated := {}
	for i in range(foes.size()):
		var f: Array = foes[i]
		var at := support(stage,f[1],f[2])
		var expected:Array=World.SPECIES[stage]+World.EARLY_EXTRA_SPECIES[stage]+[World.EARLY_MINIBOSSES[stage]]
		if stage==1: expected.append(World.CAVE_BOSS_SPECIES)
		else: expected.append_array([2,0,1,2])
		var species:int = expected[i]
		check(f[0] == species and reached.has(at),"unreachable or unbalanced encounter")
		check(f[1] > 315 and f[1] < gate-60,"neutral inside protected pad")
		if at > 0:
			elevated[f[2]] = true
			check(f[3] <= f[1] and f[1] <= f[4] and support(stage,f[3],f[2]) == at and support(stage,f[4],f[2]) == at,"unsupported patrol")
	if stage == 1: check(elevated.size() >= 3,"cave has lost its multi-floor encounters")
	for prop in world.props(stage):
		var inset := World.Cave.LANTERN_INSET if stage==1 and prop.sprite=="prop_lantern" and prop.x>=World.Cave.DOWN_FROM and prop.x<World.Cave.ROOMS_FROM else 0.0
		check(prop.x >= prop.w/2 and prop.x <= width-prop.w/2 and prop.y >= prop.h and prop.y <= world.floor_y_at(stage,prop.x)+inset+.001,"decor outside world")
		check(prop.sprite.begins_with("prop_") and World.prop_size(prop.sprite.trim_prefix("prop_"))!=Vector2.ZERO,"unknown prop")
