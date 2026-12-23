extends RefCounted
## Only the new open bridge's near-flat middle boards suit the retractable,
## 15px-high platform. The illustrated posts, rocks and bowed ends cannot
## stand on that horizontal geometry. The matching locked bridge boards are
## a fallback, not the actual lock; the lock still belongs to the model.
const BRIDGE_PATH := "res://assets/expansion/plains/short_locked_bridge.png"
const BRIDGE_BOARDS := Rect2(131,59,196,55)
const OPEN_BRIDGE_PATH := "res://assets/expansion/plains/short_open_bridge.png"
const OPEN_BRIDGE_BOARDS := Rect2(111,63,201,56)
const CART_PATH := "res://assets/expansion/mine/rideable_cart.png"
# Crop transparent padding and the nearly invisible lower alpha tail.
# The dense wheel/base ends at row 202 of the original 356x243 image.
const CART_WHEELS := Rect2(63,53,252,151)
const CrackedWall := preload("res://game/secret_cache.gd")
const WALL_PATH := "res://assets/expansion/mine/secret_wall.png"
const WALL_BOUNDS := Rect2(68,61,191,201)
const OPEN_WALL_PATH := "res://assets/expansion/mine/secret_wall_open.png"
const OPEN_WALL_BOUNDS := Rect2(27,52,309,228)
const FALLBACK_ROCK := preload("res://assets/rock.svg")
static var _bridge:Texture2D
static var _bridge_src:=BRIDGE_BOARDS
static var _cart:Texture2D
static var _bridge_checked := false
static var _cart_checked := false
static var _wall:Texture2D
static var _wall_checked := false
static var _open_wall:Texture2D
static var _open_wall_checked := false

static func wall(v:CanvasItem,foot:Vector2,revealed:=false)->void:
	if revealed:
		if not _open_wall_checked:
			_open_wall_checked=true
			if ResourceLoader.exists(OPEN_WALL_PATH):
				_open_wall=load(OPEN_WALL_PATH) as Texture2D
		# If the separate delivery is absent, showing the uncovered
		# chest alone is safer than drawing another closed wall.
		if _open_wall!=null and _open_wall.get_size()==Vector2(356,331):
			var open_size:=Vector2(CrackedWall.OPEN_WIDTH,CrackedWall.HEIGHT)
			var open_rect:=Rect2(foot-Vector2(open_size.x*.5,open_size.y-1.0),open_size)
			v.draw_texture_rect_region(_open_wall,open_rect,OPEN_WALL_BOUNDS,Color(.88,.90,.96))
		return
	if not _wall_checked:
		_wall_checked=true
		if ResourceLoader.exists(WALL_PATH):
			_wall=load(WALL_PATH) as Texture2D
	var size:=Vector2(CrackedWall.WIDTH,CrackedWall.HEIGHT)
	var rect:=Rect2(foot-Vector2(size.x*.5,size.y-1.0),size)
	# Behind the player, seated by the dense base rather than the
	# faint alpha traces of the supplied 321x326 PNG.
	if _wall!=null and _wall.get_size()==Vector2(321,326):
		v.draw_texture_rect_region(_wall,rect,WALL_BOUNDS,Color(.88,.90,.96))
	else:
		v.draw_texture_rect(FALLBACK_ROCK,rect,false,Color(.88,.90,.96))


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
		if ResourceLoader.exists(OPEN_BRIDGE_PATH):
			_bridge=load(OPEN_BRIDGE_PATH) as Texture2D
		if _bridge!=null and _bridge.get_size()==Vector2(436,157):
			_bridge_src=OPEN_BRIDGE_BOARDS
		else:
			_bridge=null
			if ResourceLoader.exists(BRIDGE_PATH): _bridge=load(BRIDGE_PATH) as Texture2D
			_bridge_src=BRIDGE_BOARDS
	if _bridge==null or _bridge.get_size()!=Vector2(436,157): return false
	# Maintain the art's proportions while painting a strip whose end
	# follows the existing redeployment animation and exact collision span.
	var scale_factor:=15.0/_bridge_src.size.y
	var tile_width:=_bridge_src.size.x*scale_factor
	var covered:=0.0
	length=clampf(length,0,width)
	while covered<length-.0001:
		var w:=minf(length-covered,tile_width)
		v.draw_texture_rect_region(_bridge,Rect2(start+Vector2(covered,0),Vector2(w,15.0)),
			Rect2(_bridge_src.position,Vector2(w/scale_factor,_bridge_src.size.y)))
		covered+=w
	return true
