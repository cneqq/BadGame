extends RefCounted
## The approved bridge PNG contains three objects; only the deck planks of
## the rightmost object suit the retractable, 15px-high physical platform.
## The painted padlock is not part of this source region. The actual lock
## is drawn and removed by the existing crossing state, not by a sprite.
const BRIDGE_PATH := "res://assets/expansion/plains/short_locked_bridge.png"
const BRIDGE_BOARDS := Rect2(329,94,42,16)
const CART_PATH := "res://assets/expansion/mine/rideable_cart.png"
# Crop transparent padding and the nearly invisible lower alpha tail.
# The dense wheel/base ends at row 202 of the original 356x243 image.
const CART_WHEELS := Rect2(63,53,252,151)
static var _bridge:Texture2D
static var _cart:Texture2D
static var _bridge_checked := false
static var _cart_checked := false

static func cart(v:CanvasItem,anchor:Rect2,tint:Color)->bool:
	if not _cart_checked:
		_cart_checked=true
		if ResourceLoader.exists(CART_PATH):
			_cart=load(CART_PATH) as Texture2D
	if _cart==null or _cart.get_size()!=Vector2(356,243): return false
	var scale_factor:=anchor.size.x/CART_WHEELS.size.x
	var size:=CART_WHEELS.size*scale_factor
	var target:=Rect2(Vector2(anchor.position.x,anchor.end.y-size.y+1.0),size)
	v.draw_texture_rect_region(_cart,target,CART_WHEELS,tint)
	return true

static func deck(v:CanvasItem,start:Vector2,width:float,length:float)->bool:
	if not _bridge_checked:
		_bridge_checked=true
		if ResourceLoader.exists(BRIDGE_PATH):
			_bridge=load(BRIDGE_PATH) as Texture2D
	if _bridge==null or _bridge.get_size()!=Vector2(436,157): return false
	# Maintain the art's proportions while painting a strip whose end
	# follows the existing redeployment animation and exact collision span.
	var scale_factor:=15.0/BRIDGE_BOARDS.size.y
	var tile_width:=BRIDGE_BOARDS.size.x*scale_factor
	var covered:=0.0
	length=clampf(length,0,width)
	while covered<length-.0001:
		var w:=minf(length-covered,tile_width)
		v.draw_texture_rect_region(_bridge,Rect2(start+Vector2(covered,0),Vector2(w,15.0)),
			Rect2(BRIDGE_BOARDS.position,Vector2(w/scale_factor,BRIDGE_BOARDS.size.y)))
		covered+=w
	return true
