extends RefCounted
## Render-only dimensions in the 960px board. Decks grow downward, ladder
## sections share both end points, and posts retain their generated feet.
const DECK_HEIGHT := 18.0
const POST_WIDTH_SCALE := 1.12
const WOOD := {
	"forest": {
		"scaffold_deck": preload("res://assets/wood/forest/scaffold_deck.png"),
		"prop_timber_support": preload("res://assets/wood/forest/prop_timber_support.png"),
		"ladder_single": preload("res://assets/wood/forest/ladder_single.png"),
		"ladder_top": preload("res://assets/wood/forest/ladder_top.png"),
		"ladder_middle": preload("res://assets/wood/forest/ladder_middle.png"),
		"ladder_bottom": preload("res://assets/wood/forest/ladder_bottom.png"),
	},
	"cave": {
		"scaffold_deck": preload("res://assets/wood/cave/scaffold_deck.png"),
		"prop_timber_support": preload("res://assets/wood/cave/prop_timber_support.png"),
		"ladder_single": preload("res://assets/wood/cave/ladder_single.png"),
		"ladder_top": preload("res://assets/wood/cave/ladder_top.png"),
		"ladder_middle": preload("res://assets/wood/cave/ladder_middle.png"),
		"ladder_bottom": preload("res://assets/wood/cave/ladder_bottom.png"),
	},
	"ice": {
		"scaffold_deck": preload("res://assets/wood/ice/scaffold_deck.png"),
		"prop_timber_support": preload("res://assets/wood/ice/prop_timber_support.png"),
		"ladder_single": preload("res://assets/wood/ice/ladder_single.png"),
		"ladder_top": preload("res://assets/wood/ice/ladder_top.png"),
		"ladder_middle": preload("res://assets/wood/ice/ladder_middle.png"),
		"ladder_bottom": preload("res://assets/wood/ice/ladder_bottom.png"),
	},
}

static func for_stage(stage: int) -> Dictionary:
	if stage == 1: return WOOD.cave
	if stage == 2: return WOOD.ice
	if stage == 0 or stage == 3: return WOOD.forest
	return {}

static func prop_key(stage: int, sprite: String) -> String:
	# Leave the generated biome label and every prop anchor unchanged.
	return "prop_timber_support" if stage == 2 and sprite == "prop_ice_support" else sprite

static func deck_height(stage: int) -> float:
	return 24.0 if stage == 2 else DECK_HEIGHT

static func deck_sections(stage: int, width: float) -> int:
	return maxi(1,roundi(width/(140.0 if stage==2 else 120.0)))

static func ladder_piece(i: int, n: int) -> String:
	if n == 1: return "ladder_single"
	if i == 0: return "ladder_top"
	return "ladder_bottom" if i == n - 1 else "ladder_middle"

static func ladder_rect(r: Rect2, i: int, n: int) -> Rect2:
	# Round only shared boundaries, not segment heights: no gaps or drift.
	var y0 := roundf(r.size.y * float(i) / n)
	var y1 := roundf(r.size.y * float(i + 1) / n)
	return Rect2(r.position + Vector2(0,y0),Vector2(r.size.x,y1-y0))
