extends RefCounted
## The new props are scenery, not fake terrain. Darken them relative to the
## bright decking and apply the alpha foot offset to match the real floor.
const PlainsVariantsInk := preload("res://game/plains_route_variants_ink.gd")
const MineVariantsInk := preload("res://game/mine_route_variants_ink.gd")
const IceVariantsInk := preload("res://game/ice_route_variants_ink.gd")
const NightVariantsInk := preload("res://game/night_route_variants_ink.gd")
const ART := {
	"prop_route_oak":preload("res://assets/expansion/plains/hollow_oak.png"),
	"prop_route_sign":preload("res://assets/expansion/plains/sign.png"),
	"prop_route_lift":preload("res://assets/expansion/mine/lift.png"),
	"prop_route_ore":preload("res://assets/expansion/mine/ore.png"),
}
const FOOT_TAIL := {"prop_route_oak":9.0/283.0,"prop_route_sign":8.0/310.0,
	"prop_route_lift":9.0/267.0,"prop_route_ore":9.0/249.0}
const TINT := {"prop_route_oak":Color(.61,.67,.67),"prop_route_sign":Color(.84,.89,.87),
	"prop_route_lift":Color(.64,.69,.78),"prop_route_ore":Color(.83,.88,1.0)}

static func draw(v:CanvasItem,id:String,r:Rect2) -> bool:
	if PlainsVariantsInk.draw(v,id,r) or MineVariantsInk.draw(v,id,r) or IceVariantsInk.draw(v,id,r) or NightVariantsInk.draw(v,id,r): return true
	if not ART.has(id): return false
	var foot_shift:=r.size.y*float(FOOT_TAIL[id])+1.0
	v.draw_texture_rect(ART[id],Rect2(r.position+Vector2(0,foot_shift),r.size),false,TINT[id])
	return true
