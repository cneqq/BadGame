extends RefCounted
## Registration of ground-creep art, not a terrain query or a new hitbox.
## Each sole coordinate is the bottom edge of the last row with ≥3 pixels
## at alpha ≥.38 in its 144×132 cell. Keep a small overlap at
## that edge to eliminate a light seam when the mobile view is scaled.
const BASELINE := 114.0
const EDGE_OVERLAP := 1.5
# [Idle/step, windup, attack/recover]. Both sheets share the same grid, but
# the approved raster and fallback vector rigs articulate differently.
const PAINTED := {
	"creature_ram":[111,111,111,111,111,110,110,110, 111,111,111,111,111,111,111,111, 111,112,112,112,112,112,111,111],
	"creature_mole":[111,111,110,111,111,111,111,111, 111,111,111,112,112,112,112,112, 111,111,111,111,111,111,111,111],
	"creature_toad":[112,112,112,112,112,108,106,108, 112,112,112,112,112,112,112,112, 112,112,112,112,112,112,112,112],
}
const VECTOR := {
	"creature_ram":[111,111,110,111,111,111,110,111, 111,111,111,111,111,112,112,112, 110,110,110,111,111,111,111,111],
	"creature_mole":[108,109,109,107,106,107,109,109, 109,110,110,110,110,111,111,111, 109,109,109,109,109,109,110,109],
	"creature_toad":[109,109,109,102,100,102,109,109, 108,109,109,109,110,110,110,110, 108,108,108,108,108,108,109,108],
}
# Stable clearance above the whole animated silhouette. The bars don't
# wobble with the limbs, and the added breathing room is in screen units.
const PAINTED_CROWN := {"creature_ram":80.0,"creature_mole":67.0,"creature_toad":75.0}
const VECTOR_CROWN := {"creature_ram":86.0,"creature_mole":76.0,"creature_toad":82.0}
const STATIC_SOLE := {"creature_ram":62.0,"creature_mole":61.0,"creature_toad":60.0}
const STATIC_CROWN := {"creature_ram":54.0,"creature_mole":45.0,"creature_toad":47.0}

static func _painted(atlas:Texture2D)->bool:
	return atlas.resource_path.begins_with("res://assets/creep_motion/")

static func ground(e:Dictionary)->bool:
	return (not e.get("is_boss",false) or e.get("mini_boss",false)) and e.hover<=0.0 and PAINTED.has(e.sprite)

static func atlas_rect(sprite:String, h:float, frame:Vector2i, atlas:Texture2D, floor_contact:bool)->Rect2:
	var s:=h/96.0
	var sole:=BASELINE
	if floor_contact:
		var table:Dictionary=PAINTED if _painted(atlas) else VECTOR
		sole=table[sprite][frame.y*8+frame.x]
	var edge:=EDGE_OVERLAP if floor_contact else 0.0
	return Rect2(-72.0*s,-sole*s+edge,144.0*s,132.0*s)

static func static_rect(sprite:String,h:float)->Rect2:
	return Rect2(-h*.5,-STATIC_SOLE[sprite]*h/64.0+EDGE_OVERLAP,h,h)

static func bar_offset(sprite:String,h:float,atlas:Texture2D)->float:
	if atlas==null: return STATIC_CROWN[sprite]*h/64.0+13.0
	var crowns:=PAINTED_CROWN if _painted(atlas) else VECTOR_CROWN
	return crowns[sprite]*h/96.0+13.0
