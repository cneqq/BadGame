extends RefCounted
## Original transparent PNGs, placed against the shared terrain surface.
## The source slope's main opaque crest is at y=58..218; grass extends higher.
const Route := preload("res://game/forest_slice.gd")
const Wood := preload("res://game/regional_wood.gd")
const TILE_H_SCALE := .30
const CREST := 58.0
const TILE_W := 160.0
const BED := Color("#17222d")
# Material fade on the existing flat ground; no changes to Route.height or
# room coordinates. The old grass/underlay keep their world tiling phase.
const SOIL_BLEND_FROM := Route.ROOMS_FROM-60.0
const SOIL_BLEND_TO := Route.ROOMS_FROM+60.0
const SOIL_STRIPS := 6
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

const PALISADE_ART := Rect2(278,358,164,74.7)
const OUTPOST_ART := Rect2(900,346,72,106)
const DISTANT_TINT := Color(.84,.89,.92,.51)
const LADDER_FOOT_CUT := 122
const POST_FOOT_CUT := 224
const LADDER_FOOT_LIMIT := 12.0
const POST_FOOT_LIMIT := 3.0
const FOOT_SINK := 1.10
static var _extensions := {}

static func _draw(canvas: CanvasItem, art: Texture2D, r: Rect2, cam: float, tint: Color=Color.WHITE) -> void:
	r.position.x-=cam
	if r.end.x<0.0 or r.position.x>960.0: return
	canvas.draw_texture_rect(art,r,false,tint)

static func distant(canvas: CanvasItem, cam: float) -> void:
	# Leave the ravine itself clear. The faint footings run behind the
	# foreground banks, not above the slope or in front of the usable ladder.
	_draw(canvas,PALISADE,PALISADE_ART,cam*.90,DISTANT_TINT)
	_draw(canvas,OUTPOST,OUTPOST_ART,cam*.90,DISTANT_TINT)

static func structures(canvas: CanvasItem, cam: float) -> void:
	# The ground is drawn next. It trims the embedded feet against the slope,
	# while the joints and all cross-rungs keep their original positions.
	for x in Route.SUPPORT_X:
		_draw_seated(canvas,FOOT,Route.support_rect(x),cam,POST_FOOT_CUT,POST_FOOT_LIMIT)
	_draw(canvas,WATCH,Route.TOWER_ART,cam)
	ladder(canvas,Route.LEFT_LADDER,cam)
	ladder(canvas,Route.TOWER_LADDER,cam)

static func decks(canvas: CanvasItem, cam: float) -> void:
	_draw(canvas,DECK,Route.LEFT_PLANK,cam)
	_draw(canvas,DECK,Route.RIGHT_PLANK,cam)

static func ladder(canvas: CanvasItem, r: Rect2, cam: float) -> void:
	var n:=maxi(1,roundi(r.size.y/46.0))
	for i in range(n):
		var art: Texture2D=RUNGS[Wood.ladder_piece(i,n)]
		var piece:=Wood.ladder_rect(r,i,n)
		if i==n-1:
			_draw_seated(canvas,art,piece,cam,LADDER_FOOT_CUT,LADDER_FOOT_LIMIT)
		else:
			_draw(canvas,art,piece,cam)

static func _draw_seated(canvas: CanvasItem, art: Texture2D, r: Rect2, cam: float, cut: int, limit: float) -> void:
	if r.end.x<cam or r.position.x>cam+960.0: return
	var extra:=foot_extension(art,r,cut,limit)
	if extra<=.01:
		_draw(canvas,art,r,cam)
		return
	var size:=art.get_size()
	var h:=r.size.y*cut/size.y
	var shift:=Vector2(cam,0)
	var pos:=r.position-shift
	canvas.draw_texture_rect_region(art,Rect2(pos,Vector2(r.size.x,h)),Rect2(0,0,size.x,cut))
	canvas.draw_texture_rect_region(art,Rect2(pos+Vector2(0,h),Vector2(r.size.x,r.size.y-h+extra)),
		Rect2(0,cut,size.x,size.y-cut))

static func foot_extension(art: Texture2D, r: Rect2, cut: int, limit: float) -> float:
	# The two new ladders / two braces are at fixed world positions. Read
	# their PNGs only once, then reuse the measurement while scrolling.
	var key: Vector2=r.position
	if _extensions.has(key): return _extensions[key]
	var foot:=art.get_image()
	var profiles: Dictionary={}
	var target:=0.0
	for x in range(foot.get_width()):
		var end:=last_foot_pixel(foot,x,cut)
		if end<0: continue
		var world_x:=r.position.x+(float(x)+.5)/foot.get_width()*r.size.x
		var mainland:=opaque_ground_y(world_x,profiles)
		var present:=r.position.y+(float(end)+.5)/foot.get_height()*r.size.y
		var tail_fraction:=(float(end)+.5-cut)/(foot.get_height()-cut)
		target=maxf(target,(mainland+FOOT_SINK-present)/tail_fraction)
	_extensions[key]=minf(target,limit)
	return _extensions[key]

static func last_foot_pixel(image: Image, x: int, cut: int) -> int:
	# Ignore antialiased edge flecks, and the top of the strip near the rung.
	var y0:=cut+ceili((image.get_height()-cut)*.6)
	for y in range(image.get_height()-1,y0-1,-1):
		if image.get_pixel(x,y).a>=.82: return y
	return -1

static func opaque_ground_y(x: float, profiles: Dictionary) -> float:
	# Sample the stable grass crown, not isolated blades. Art outside a narrow
	# band would be decoration, not a suitable anchor for the structure.
	var art: Texture2D
	var u:=0.0
	if x<Route.DOWN_TO:
		art=DOWN
		u=clampf((x-Route.DOWN_FROM)/(Route.DOWN_TO-Route.DOWN_FROM),0.0,1.0)
	elif x<Route.UP_FROM:
		art=LOWER
		u=(x-Route.DOWN_TO)/(Route.UP_FROM-Route.DOWN_TO)
	else:
		art=UP
		u=clampf((x-Route.UP_FROM)/(Route.UP_TO-Route.UP_FROM),0.0,1.0)
	var center:=Route.height(x)
	var top:=Route.BOTTOM if art==LOWER else Route.FLOOR
	var expected:=roundi((center-top)/TILE_H_SCALE+CREST)
	if not profiles.has(art): profiles[art]=art.get_image()
	var image: Image=profiles[art]
	var col:=clampi(floori(u*image.get_width()),0,image.get_width()-1)
	for y in range(expected-6,expected+10):
		var count:=0
		for j in range(3):
			if image.get_pixel(col,y+j).a>=.88: count+=1
		if count==3: return top+(float(y)-CREST)*TILE_H_SCALE
	return center

static func _tile(canvas: CanvasItem, art: Texture2D, x: float, y: float, w: float, cam: float) -> void:
	var r := Rect2(x,y-CREST*TILE_H_SCALE,w,art.get_height()*TILE_H_SCALE)
	_draw(canvas,art,r,cam)

static func _legacy_tiles(canvas: CanvasItem, art: Texture2D, y: float, size: Vector2, cam: float, width: float) -> void:
	if not art: return
	var min_x:=maxf(SOIL_BLEND_FROM,cam)
	var end_x:=minf(width,cam+960.0)
	for i in range(floori(min_x/size.x),ceili(end_x/size.x)):
		var world_x:=i*size.x
		var cut:=maxf(SOIL_BLEND_FROM-world_x,0.0)
		var right:=minf(size.x,width-world_x)
		if right<=cut: continue
		var region:=Rect2(cut/size.x*art.get_width(),0,(right-cut)/size.x*art.get_width(),art.get_height())
		canvas.draw_texture_rect_region(art,Rect2(world_x+cut-cam,y,right-cut,size.y),region)

static func soil_coverage(x: float) -> float:
	var t:=clampf((x-SOIL_BLEND_FROM)/(SOIL_BLEND_TO-SOIL_BLEND_FROM),0.0,1.0)
	return 1.0-t*t*(3.0-2.0*t)

static func _flat_tail(canvas: CanvasItem, cam: float) -> void:
	var start_x:=Route.UP_TO
	var width:=SOIL_BLEND_TO-start_x
	var image_top:=Route.FLOOR-CREST*TILE_H_SCALE
	var image_height:=FLAT.get_height()*TILE_H_SCALE
	var bottom:=image_top+image_height
	var hold:=SOIL_BLEND_FROM-start_x
	if cam<SOIL_BLEND_FROM and cam+960.0>start_x:
		canvas.draw_rect(Rect2(start_x-cam,bottom,hold,541.0-bottom),BED)
		var src:=Rect2(0,0,hold/width*FLAT.get_width(),FLAT.get_height())
		canvas.draw_texture_rect_region(FLAT,Rect2(start_x-cam,image_top,hold,image_height),src)
	var span:=SOIL_BLEND_TO-SOIL_BLEND_FROM
	for i in range(SOIL_STRIPS):
		var x0:=SOIL_BLEND_FROM+span*float(i)/SOIL_STRIPS
		var x1:=SOIL_BLEND_FROM+span*float(i+1)/SOIL_STRIPS
		if x1<=cam or x0>=cam+960.0: continue
		var s0:=x0-cam
		var s1:=x1-cam
		var a0:=soil_coverage(x0)
		var a1:=soil_coverage(x1)
		var lower:=PackedVector2Array([Vector2(s0,bottom),Vector2(s1,bottom),Vector2(s1,541),Vector2(s0,541)])
		var lower_color:=PackedColorArray([Color(BED,a0),Color(BED,a1),Color(BED,a1),Color(BED,a0)])
		canvas.draw_polygon(lower,lower_color)
		# Only the flat soil overlaps, and once per pixel. The sky and terrain
		# silhouette stay at the same height; the tail has the original UVs.
		var top:=PackedVector2Array([Vector2(s0,image_top),Vector2(s1,image_top),Vector2(s1,bottom),Vector2(s0,bottom)])
		var colors:=PackedColorArray([Color(Color.WHITE,a0),Color(Color.WHITE,a1),Color(Color.WHITE,a1),Color(Color.WHITE,a0)])
		var u0:=(x0-start_x)/width
		var u1:=(x1-start_x)/width
		var uv:=PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)])
		canvas.draw_polygon(top,colors,uv,FLAT)

static func terrain(canvas: CanvasItem, cam: float, width: float, grass: Texture2D, underlay: Texture2D) -> void:
	# The fixed pilot crosses into old materials on a short flat overlap.
	# Legacy tiles are clipped at its left edge but not moved or rescaled.
	if cam+960.0>SOIL_BLEND_FROM:
		var old_x:=maxf(0.0,SOIL_BLEND_FROM-cam)
		canvas.draw_rect(Rect2(old_x,Route.FLOOR,maxf(0.0,minf(960.0,width-cam)-old_x),540.0-Route.FLOOR),Color("#473a42"))
		_legacy_tiles(canvas,underlay,Route.FLOOR+32.0,Vector2(192,88),cam,width)
		_legacy_tiles(canvas,grass,Route.FLOOR,Vector2(64,32),cam,width)
	if cam>=SOIL_BLEND_TO: return
	if cam<Route.UP_TO:
		# Fill only beneath the top. A rectangular fill at the legacy height
		# would paint a false surface across the whole open ravine.
		var fill := PackedVector2Array([
			Vector2(-cam,Route.FLOOR+7.0),Vector2(Route.DOWN_FROM-cam,Route.FLOOR+7.0),
			Vector2(Route.DOWN_TO-cam,Route.BOTTOM+7.0),Vector2(Route.UP_FROM-cam,Route.BOTTOM+7.0),
			Vector2(Route.UP_TO-cam,Route.FLOOR+7.0),Vector2(Route.UP_TO-cam,541),Vector2(-cam,541)])
		canvas.draw_colored_polygon(fill,BED)
		for i in range(3):
			var x:=i*TILE_W
			_tile(canvas,FLAT,x,Route.FLOOR,minf(TILE_W,Route.DOWN_FROM-x),cam)
		_tile(canvas,DOWN,Route.DOWN_FROM,Route.FLOOR,Route.DOWN_TO-Route.DOWN_FROM,cam)
		_tile(canvas,LOWER,Route.DOWN_TO,Route.BOTTOM,Route.UP_FROM-Route.DOWN_TO,cam)
		_tile(canvas,UP,Route.UP_FROM,Route.FLOOR,Route.UP_TO-Route.UP_FROM,cam)
	if cam+960.0>Route.UP_TO: _flat_tail(canvas,cam)
