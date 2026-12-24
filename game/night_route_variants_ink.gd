extends RefCounted
## Use the supplied atlas's opaque bounds, not its padded cells. Draw the
## decoration on the exact signed foot from World, behind the standard
## bright catwalks that actually collide.
const ATLAS_PATH := "res://assets/expansion/atlases/night.webp"
const SOURCES := {
	"prop_route_night_belfry":Rect2(66,25,250,332),
	"prop_route_night_castle":Rect2(418,49,317,285),
	"prop_route_night_idol":Rect2(472,413,208,324),
	"prop_route_night_siege_cart":Rect2(804,464,314,221),
	"prop_route_night_brazier":Rect2(1193,421,302,308),
	"prop_route_night_crypt":Rect2(1199,33,288,316),
	"prop_route_night_crypt_tree":Rect2(431,804,290,311),
	"prop_route_night_crypt_banner":Rect2(825,804,270,311),
}
const TINT := {
	"prop_route_night_belfry":Color("#77778c"),
	"prop_route_night_castle":Color("#79798a"),
	"prop_route_night_idol":Color("#858094"),
	"prop_route_night_siege_cart":Color("#8b8290"),
	"prop_route_night_brazier":Color("#959099"),
	"prop_route_night_crypt":Color("#77778c"),
	"prop_route_night_crypt_tree":Color("#777285"),
	"prop_route_night_crypt_banner":Color("#948395"),
}

static var _atlas:Texture2D

static func draw(v:CanvasItem,id:String,r:Rect2)->bool:
	if not SOURCES.has(id): return false
	if _atlas==null: _atlas=load(ATLAS_PATH)
	if _atlas==null: return false
	v.draw_texture_rect_region(_atlas,r,SOURCES[id],TINT[id])
	return true
