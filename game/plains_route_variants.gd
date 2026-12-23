extends RefCounted
## Each room replaces one middle choice, using normal one-way decks, rails
## and the old two spawn slots. Coordinates/indices follow World._emit.
## Neither route adds a wall, portal, loot rule or new required encounter.
const TUNNEL := {"id":"route_plains_tunnel",
	"rock":[],"deck":[[214,232,185]],
	"rung":[[238,0,185],[422,0,185]],
	"foe":[[331,0],[542,-1]],
	"prop":[["route_plains_tunnel_arch",330,0],["route_plains_bones",148,0],
		["lantern",366,185]]}

const BROKEN_SPAN := {"id":"route_plains_broken_span",
	"rock":[],"deck":[[126,180,86],[364,188,115]],
	"rung":[[152,0,86],[526,0,115]],
	"foe":[[451,1],[94,-1]],
	"prop":[["route_plains_bridge_lower",216,0],["route_plains_bridge_upper",458,0],
		["route_plains_bones",331,0],["lantern",268,86],["lantern",408,115]]}

const ROOMS := [TUNNEL,BROKEN_SPAN]
const PROP_SIZE := {
	"route_plains_tunnel_arch":Vector2(294.0,223.04),
	"route_plains_bridge_lower":Vector2(180.0,187.0),
	"route_plains_bridge_upper":Vector2(188.0,218.0),
	"route_plains_bones":Vector2(48.0,43.72),
}
# These are the levels the actual bridge lips are baked onto. They match
# the heights of the native planks above, not the source painting's slope.
const SPAN_HEIGHT := {"prop_route_plains_bridge_lower":86.0,"prop_route_plains_bridge_upper":115.0}
