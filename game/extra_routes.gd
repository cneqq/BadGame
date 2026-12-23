extends RefCounted
## An independent middle-room stream. Keep the existing room ordering, mirror
## and gap RNG, and keep every previously selected hollow-oak/lift gallery.
const Plains := preload("res://game/plains_route_variants.gd")
const Mine := preload("res://game/mine_route_variants.gd")
const Ice := preload("res://game/ice_route_variants.gd")
const Night := preload("res://game/night_route_variants.gd")
const ROOMS := [Plains.ROOMS,Mine.ROOMS,Ice.ROOMS,Night.ROOMS]

static func choice(seed_value:int,stage:int,legacy_slot:int) -> Vector2i:
	if stage<0 or stage>=2 or legacy_slot>=0:
		return Vector2i(-1,-1)
	if posmod(hash([seed_value,stage,"extra-route-v1"]),3)!=0:
		return Vector2i(-1,-1)
	return Vector2i(1+posmod(hash([seed_value,stage,"extra-route-slot-v1"]),2),posmod(hash([seed_value,stage,"extra-route-index-v1"]),2))

# Preserve the old blue_mine and ice_terrace interactive rooms. Replace
# only one independently chosen member of the other two original rooms.
static func ice_choice(seed_value:int) -> Vector2i:
	if posmod(hash([seed_value,2,"extra-route-v2"]),3)!=0: return Vector2i(-1,-1)
	return Vector2i(1+posmod(hash([seed_value,2,"extra-route-base-v2"]),2),posmod(hash([seed_value,2,"extra-route-index-v2"]),2))

# Keep the aqueduct/camp and both event-bearing third-room variants.
static func night_choice(seed_value:int,room_id:String) -> int:
	if room_id not in ["watchfire","ash_bridge"] or posmod(hash([seed_value,3,"extra-route-v2"]),2)!=0: return -1
	return posmod(hash([seed_value,3,"extra-route-index-v2"]),2)

static func prop_size(kind:String) -> Vector2:
	for catalog in [Plains.PROP_SIZE,Mine.PROP_SIZE,Ice.PROP_SIZE,Night.PROP_SIZE]:
		if catalog.has(kind): return catalog[kind]
	return Vector2.ZERO
