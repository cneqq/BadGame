extends RefCounted
## Only the glossy horizontal lip from the supplied slope drawing. Its
## diagonal rocky body belongs to a future actual slope, not a flat collider.
const PATH := "res://assets/expansion/ice/slide_ramp.png"
const FLAT_LIP := Rect2(44,70,78,15)
static var _texture:Texture2D
static var _checked := false

static func draw(v:CanvasItem,layout:Dictionary,cam:float,bounds:Rect2)->void:
	if layout.is_empty(): return
	if not _checked:
		_checked=true
		if ResourceLoader.exists(PATH): _texture=load(PATH) as Texture2D
	var rect:Rect2=layout.rect
	rect.position.x-=cam
	if rect.end.x<bounds.position.x-80.0 or rect.position.x>bounds.end.x+80.0: return
	if _texture!=null and _texture.get_size()==Vector2(376,259):
		v.draw_texture_rect_region(_texture,rect,FLAT_LIP)
	else:
		# An unmistakable slippery surface even before an art import.
		v.draw_rect(rect,Color("#6eaec9"))
		v.draw_line(rect.position,rect.position+Vector2(rect.size.x,0),Color("#d4f4ff"),2.0)
