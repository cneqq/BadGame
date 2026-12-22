extends SceneTree

const World = preload("res://game/world.gd")
const F := World.FLOOR
const ASSETS := {"scaffold_deck":Vector2i(128,16),"prop_timber_support":Vector2i(30,80),
	"prop_ice_support":Vector2i(30,80),"prop_campfire":Vector2i(52,38)}
const OFFSETS := {"prop_campfire":Vector2(0,-18),"prop_lantern":Vector2(1,-16),"prop_ice_crystal":Vector2(4,-42)}
var world = World.new()
var failures: Array[String] = []
var count_posts := 0
var count_sources := 0

func check(ok: bool, label: String) -> void:
	if not ok and failures.size() < 12:
		failures.append("%s (seed %s)" % [label,world.run_seed])

func _initialize() -> void:
	for name in ASSETS:
		var art := Image.new()
		check(art.load_svg_from_string(FileAccess.get_file_as_string("res://assets/%s.svg" % name)) == OK and art.get_size() == ASSETS[name],"invalid new art "+name)
	for seed_value in range(128):
		world.generate(seed_value)
		for stage in range(World.NAMES.size()):
			supports(stage)
			lights(stage)
	if not failures.is_empty():
		for issue in failures: push_error(issue)
		quit(1)
		return
	print("Structural dressing: 128 seeds × 4 biomes, %s grounded/walkable-deck supports, %s typed and flame-anchored light sources. All 4 new SVGs rasterized." % [count_posts,count_sources])
	quit(0)

func supports(stage: int) -> void:
	var by_deck := {}
	var decks: Array = world.scaffolds(stage)
	for d in decks: by_deck[d] = 0
	for p in world.props(stage):
		if not p.sprite.ends_with("_support"): continue
		var meets_deck := false
		for d in decks:
			if p.x >= d.position.x+17.0 and p.x <= d.end.x-17.0 and is_equal_approx(p.y-p.h,d.position.y+7.0):
				meets_deck = true
				by_deck[d] += 1
		var grounded: bool = is_equal_approx(p.y,world.floor_y_at(stage,p.x))
		for s in world.rocks(stage)+decks:
			if is_equal_approx(s.position.y,p.y) and p.x >= s.position.x+12.0 and p.x <= s.end.x-12.0:
				grounded = true
				break
		check(meets_deck and grounded and p.h >= 27.0,"support does not rest on stage "+str(stage))
		count_posts += 1
	for d in decks:
		if stage==0 and d==World.Forest.DECK:
			# The fixed crossing uses the tower's two integral legs plus
			# explicit slope-based brace sprites, not generated posts.
			var route=World.Forest
			var foot_y=route.TOWER_ART.end.y - 2*0.60
			check(absf(foot_y-route.BOTTOM)<=1.0,"watchtower posts miss the ravine floor")
			check(route.SUPPORT_X.size()==2,"extension posts missing")
			for x in route.SUPPORT_X:
				var brace: Rect2=route.support_rect(x)
				check(x>d.position.x and x<d.end.x and is_equal_approx(brace.position.y,d.position.y+7.0)
					and is_equal_approx(brace.end.y,world.floor_y_at(stage,x)+1.0),"ravine brace not seated on the slope")
		elif not (stage in [1,2,3] and World.region_layout(stage).is_deck(d)):
			# Authored rock steps/decks and timber crossings validate their footings in the region-specific tests.
			check(by_deck[d] >= 2,"insufficient posts under deck "+str(d))

func lights(stage: int) -> void:
	var expected := {}
	var count_campfires := 0
	for p in world.props(stage):
		if not OFFSETS.has(p.sprite): continue
		var center: Vector2 = Vector2(p.x,p.y)+OFFSETS[p.sprite]
		expected[center] = true
		if p.sprite == "prop_campfire": count_campfires += 1
	if stage == 0: check(count_campfires >= 3,"outdoor campfires missing")
	var lit: Array[Dictionary] = world.lights(stage)
	check(expected.size() == lit.size() and lit.size() >= 4,"missing or duplicate light")
	for item in lit:
		check(item.x is float and item.y is float and item.radius is float and item.color is Color,"wrong light schema")
		check(expected.has(Vector2(item.x,item.y)) and item.x > 0 and item.x < world.width(stage) and item.y > 0 and item.y < world.floor_y_at(stage,item.x),"light not attached to visible emitter")
		check(item.radius >= 90.0 and item.radius <= 190.0,"unexpected light radius")
		count_sources += 1
