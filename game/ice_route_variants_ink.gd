extends RefCounted
## Original transparent atlas artwork, seated on its opaque lower contacts.
## The bridge deck and ladders remain native: there is no hidden solid art.
const Bounds := preload("res://game/expansion_bounds.gd")
const ATLAS_PATH := "res://assets/expansion/atlases/ice.webp"
# Index, dense foot row, edge on which a player can stand (or -1 decoration),
# and ground/architecture shading. Rows are within the trimmed content rect.
const ART := {
	"prop_route_ice_watchtower":[0,329.0,188.0,Color(.68,.75,.83)],
	"prop_route_ice_ruined_arch":[2,181.0,-1.0,Color(.66,.75,.84)],
	"prop_route_ice_shards":[6,134.0,-1.0,Color(.66,.79,.90)],
	"prop_route_ice_archive_gate":[1,243.0,40.0,Color(.65,.75,.85)],
	"prop_route_ice_sled":[3,156.0,-1.0,Color(.67,.75,.84)],
	"prop_route_ice_crystals":[10,246.0,-1.0,Color(.72,.85,.96)],
}
static var _atlas:Texture2D

static func destination(id:String,r:Rect2) -> Rect2:
	if not ART.has(id): return Rect2()
	var row:Array=ART[id]
	var src:Rect2=Bounds.RECTS.ice[int(row[0])]
	# Seat the dense contact by one pixel: curtains, snow, and antialias
	# tails below that line sit behind the normal ice terrain painter.
	return Rect2(Vector2(r.position.x,r.end.y+1.0-float(row[1])*r.size.y/src.size.y),r.size)

static func draw(v:CanvasItem,id:String,r:Rect2)->bool:
	if not ART.has(id): return false
	if _atlas==null: _atlas=load(ATLAS_PATH) as Texture2D
	var row:Array=ART[id]
	v.draw_texture_rect_region(_atlas,destination(id,r),Bounds.RECTS.ice[int(row[0])],row[3])
	return true
