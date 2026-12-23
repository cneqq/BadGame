extends RefCounted
## Use the supplied atlas's opaque bounds, not the padded 384px cells.
## The bottom row is seated exactly at the prop anchor passed by World.
## Simulated floors are the bright standard scaffolds, never this dressing.
const RoutePropArt := preload("res://game/route_prop_art.gd")
const ATLAS_PATH := "res://assets/expansion/atlases/mine.webp"
const SOURCES := {
	"prop_route_mine_depot_cart":Rect2(830,88,257,207),
	"prop_route_mine_depot_ore":Rect2(432,844,288,231),
	"prop_route_mine_adit_mouth":Rect2(1195,66,297,252),
	"prop_route_mine_adit_winch":Rect2(432,94,288,195),
}
const TINT := {
	"prop_route_mine_depot_cart":Color("#8593a3"),
	"prop_route_mine_depot_ore":Color("#8297a9"),
	"prop_route_mine_adit_mouth":Color("#637180"),
	"prop_route_mine_adit_winch":Color("#8894a1"),
}

static var _atlas:Texture2D

static func draw(v:CanvasItem,id:String,r:Rect2)->bool:
	if id=="prop_route_mine_siding_cart":
		if RoutePropArt.cart(v,r,TINT["prop_route_mine_depot_cart"]): return true
		id="prop_route_mine_depot_cart"
	if not SOURCES.has(id): return false
	if _atlas==null: _atlas=load(ATLAS_PATH)
	if _atlas==null: return false
	v.draw_texture_rect_region(_atlas,r,SOURCES[id],TINT[id])
	return true
