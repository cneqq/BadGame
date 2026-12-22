extends RefCounted
## Original transparent PNGs, placed against the shared terrain surface.
## The source slope's main opaque crest is at y=58..218; grass extends higher.
const Route := preload("res://game/forest_slice.gd")
const Wood := preload("res://game/regional_wood.gd")
const TILE_H_SCALE := .30
const CREST := 58.0
const TILE_W := 160.0
const BED := Color("#17222d")
const FLAT := preload("res://assets/regions/forest/terrain/flat.png")
const LOWER := preload("res://assets/regions/forest/terrain/ledge.png")
const DOWN := preload("res://assets/regions/forest/terrain/down.png")
const UP := preload("res://assets/regions/forest/terrain/up.png")
const OUTPOST := preload("res://assets/regions/forest/background/outpost.png")
const PALISADE := preload("res://assets/regions/forest/background/palisade.png")
const WATCH := preload("res://assets/regions/forest/structures/watchtower.png")
const DECK := preload("res://assets/regions/forest/platforms/scaffold_deck.png")
const FOOT := preload("res://assets/regions/forest/platforms/prop_timber_support.png")
const RUNGS := {
	"ladder_single":preload("res://assets/regions/forest/platforms/ladder_single.png"),
	"ladder_top":preload("res://assets/regions/forest/platforms/ladder_top.png"),
	"ladder_middle":preload("res://assets/regions/forest/platforms/ladder_middle.png"),
	"ladder_bottom":preload("res://assets/regions/forest/platforms/ladder_bottom.png"),
}

static func _draw(canvas: CanvasItem, art: Texture2D, r: Rect2, cam: float) -> void:
	r.position.x-=cam
	if r.end.x<0.0 or r.position.x>960.0: return
	canvas.draw_texture_rect(art,r,false)

static func distant(canvas: CanvasItem, cam: float) -> void:
	# Quiet silhouettes; no floor/props or other colliders in this layer.
	_draw(canvas,PALISADE,Rect2(439,333,246,112),cam*.90)
	_draw(canvas,OUTPOST,Rect2(788,265,90,133),cam*.90)

static func structures(canvas: CanvasItem, cam: float) -> void:
	for x in Route.SUPPORT_X:
		_draw(canvas,FOOT,Route.support_rect(x),cam)
	_draw(canvas,WATCH,Route.TOWER_ART,cam)

static func decks(canvas: CanvasItem, cam: float) -> void:
	_draw(canvas,DECK,Route.LEFT_PLANK,cam)
	_draw(canvas,DECK,Route.RIGHT_PLANK,cam)

static func ladder(canvas: CanvasItem, r: Rect2, cam: float) -> void:
	var n:=maxi(1,roundi(r.size.y/46.0))
	for i in range(n):
		_draw(canvas,RUNGS[Wood.ladder_piece(i,n)],Wood.ladder_rect(r,i,n),cam)

static func _tile(canvas: CanvasItem, art: Texture2D, x: float, y: float, w: float, cam: float) -> void:
	var r := Rect2(x,y-CREST*TILE_H_SCALE,w,art.get_height()*TILE_H_SCALE)
	_draw(canvas,art,r,cam)

static func _legacy_tiles(canvas: CanvasItem, art: Texture2D, y: float, size: Vector2, cam: float, width: float) -> void:
	if not art: return
	var min_x:=maxf(Route.ROOMS_FROM,cam)
	var end_x:=minf(width,cam+960.0)
	for i in range(floori(min_x/size.x),ceili(end_x/size.x)):
		var world_x:=i*size.x
		var cut:=maxf(Route.ROOMS_FROM-world_x,0.0)
		var right:=minf(size.x,width-world_x)
		if right<=cut: continue
		var region:=Rect2(cut/size.x*art.get_width(),0,(right-cut)/size.x*art.get_width(),art.get_height())
		canvas.draw_texture_rect_region(art,Rect2(world_x+cut-cam,y,right-cut,size.y),region)

static func terrain(canvas: CanvasItem, cam: float, width: float, grass: Texture2D, underlay: Texture2D) -> void:
	# The fixed pilot ends before the unchanged seeded grass rooms. Crop the
	# single tile that crosses the seam instead of moving the old tile grid.
	if cam+960.0>Route.ROOMS_FROM:
		var old_x:=maxf(0.0,Route.ROOMS_FROM-cam)
		canvas.draw_rect(Rect2(old_x,Route.FLOOR,960.0-old_x,540.0-Route.FLOOR),Color("#473a42"))
		_legacy_tiles(canvas,underlay,Route.FLOOR+32.0,Vector2(192,88),cam,width)
		_legacy_tiles(canvas,grass,Route.FLOOR,Vector2(64,32),cam,width)
	if cam>=Route.ROOMS_FROM: return
	# Fill only beneath the top. A rectangular fill at the legacy height would
	# paint a false surface across the whole open ravine.
	var fill := PackedVector2Array([
		Vector2(-cam,Route.FLOOR+7.0),Vector2(Route.DOWN_FROM-cam,Route.FLOOR+7.0),
		Vector2(Route.DOWN_TO-cam,Route.BOTTOM+7.0),Vector2(Route.UP_FROM-cam,Route.BOTTOM+7.0),
		Vector2(Route.UP_TO-cam,Route.FLOOR+7.0),Vector2(Route.ROOMS_FROM-cam,Route.FLOOR+7.0),
		Vector2(Route.ROOMS_FROM-cam,541),Vector2(-cam,541)])
	canvas.draw_colored_polygon(fill,BED)
	if cam<Route.UP_TO:
		for i in range(3):
			var x:=i*TILE_W
			_tile(canvas,FLAT,x,Route.FLOOR,minf(TILE_W,Route.DOWN_FROM-x),cam)
		_tile(canvas,DOWN,Route.DOWN_FROM,Route.FLOOR,Route.DOWN_TO-Route.DOWN_FROM,cam)
		_tile(canvas,LOWER,Route.DOWN_TO,Route.BOTTOM,Route.UP_FROM-Route.DOWN_TO,cam)
		_tile(canvas,UP,Route.UP_FROM,Route.FLOOR,Route.UP_TO-Route.UP_FROM,cam)
	_tile(canvas,FLAT,Route.UP_TO,Route.FLOOR,Route.ROOMS_FROM-Route.UP_TO,cam)
