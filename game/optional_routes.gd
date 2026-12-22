extends RefCounted
## Rooms use the standard seeded room contract: grounds remain continuous;
## decks and ladders are ordinary one-way geometry. Artwork never blocks.
const PLAINS := {"id":"hollow_oak",
	"rock":[],"deck":[[119,159,72],[319,224,96]],
	"rung":[[144,0,72],[520,0,96]],"foe":[[390,1],[290,-1]],
	"prop":[["route_sign",80,0],["route_oak",328,0],["lantern",201,72],["campfire",605,0]]}
const MINE := {"id":"lift_gallery",
	"rock":[],"deck":[[107,198,84],[241,302,159],[408,153,76]],
	"rung":[[136,0,84],[270,84,159],[445,76,159],[530,0,76]],"foe":[[347,-1],[366,1]],
	"prop":[["route_lift",386,0],["route_ore",594,0],["lantern",199,84],["lantern",469,159]]}
const ROOMS := [PLAINS,MINE]
# Local XY: X from the room origin, Y as height above the ground.
const PLAINS_WELL := Vector2(247,72)
const MINE_LEVER := Vector2(485,76)
const MINE_CACHE := Vector2(502,159)

# 1/3 of seeds per supported biome select one replacement in slot two or
# three. Always consume the original room-order/mirror/gap stream separately.
static func slot(seed_value:int,stage:int) -> int:
	if stage<0 or stage>=ROOMS.size(): return -1
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed_value,stage,"optional-route-room-v1"])
	return rng.randi_range(1,2) if rng.randi_range(0,2)==0 else -1
