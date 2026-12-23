extends RefCounted
## Room-local units: X from the left edge, positive Y above the cave floor.
## The two creature slots are on genuine catwalks. The uninterrupted lower
## passage needs neither combat nor a jump. Scenery does not grant footing.
const DEPOT := {"id":"rail_depot",
	"rock":[],"deck":[[78,224,91],[344,238,91]],"rung":[[130,0,91],[530,0,91]],
	"foe":[[234,0],[420,1]],
	"prop":[["route_mine_depot_cart",228,0],["route_mine_depot_cart",450,0],
		["route_mine_depot_ore",609,0],["lantern",172,91],["lantern",494,91]]}

const ADIT := {"id":"vertical_adit",
	"rock":[],"deck":[[93,225,78],[220,220,159],[385,191,79],[295,114,245]],
	"rung":[[133,0,78],[263,78,159],[415,79,159],[527,0,79],[351,159,245]],
	"foe":[[309,1],[369,3]],
	"prop":[["route_mine_adit_mouth",332,0],["route_mine_adit_winch",340,245],
		["lantern",183,78],["lantern",478,79],["lantern",376,159]]}

const ROOMS := [DEPOT,ADIT]
const PROP_SIZE := {
	"route_mine_depot_cart":Vector2(103,83),
	"route_mine_siding_cart":Vector2(103,83),
	"route_mine_depot_ore":Vector2(68,54.5),
	"route_mine_adit_mouth":Vector2(142,120),
	"route_mine_adit_winch":Vector2(62,41.8),
}
