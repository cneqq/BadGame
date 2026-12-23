extends RefCounted
## An independent middle-room stream. Keep the existing room ordering, mirror
## and gap RNG, and keep every previously selected hollow-oak/lift gallery.
const Plains := preload("res://game/plains_route_variants.gd")
const Mine := preload("res://game/mine_route_variants.gd")
const ROOMS := [Plains.ROOMS,Mine.ROOMS]

static func choice(seed_value:int,stage:int,legacy_slot:int) -> Vector2i:
	if stage<0 or stage>=ROOMS.size() or legacy_slot>=0:
		return Vector2i(-1,-1)
	if posmod(hash([seed_value,stage,"extra-route-v1"]),3)!=0:
		return Vector2i(-1,-1)
	return Vector2i(1+posmod(hash([seed_value,stage,"extra-route-slot-v1"]),2),posmod(hash([seed_value,stage,"extra-route-index-v1"]),2))

static func prop_size(kind:String) -> Vector2:
	if Plains.PROP_SIZE.has(kind): return Plains.PROP_SIZE[kind]
	return Mine.PROP_SIZE.get(kind,Vector2.ZERO)
