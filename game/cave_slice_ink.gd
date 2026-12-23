extends RefCounted
## A small mine set: existing PNGs, no replacement of the existing cave wall
## and room art. The tiles' stable crest is at source row 55, slope height 160.
const Route := preload("res://game/cave_slice.gd")
const Wood := preload("res://game/regional_wood.gd")
const TILE_H_SCALE := .375
const CREST := 55.0
const TILE_W := 160.0
const BED := Color("#17222f")
const LEGACY_BED := Color("#273647")
const BLEND_FROM := Route.ROOMS_FROM-60.0
const BLEND_TO := Route.ROOMS_FROM+60.0
const STRIPS := 6
const FLAT := preload("res://assets/regions/cave/terrain/flat.png")
const LOWER := preload("res://assets/regions/cave/terrain/ledge.png")
const DOWN := preload("res://assets/regions/cave/terrain/down.png")
const UP := preload("res://assets/regions/cave/terrain/up.png")
const MINE := preload("res://assets/regions/cave/background/mine.png")
const STONE_TEETH := preload("res://assets/regions/cave/decor/stalactites.png")
const CART := preload("res://assets/regions/cave/decor/minecart.png")
const SUPPLIES := preload("res://assets/regions/cave/decor/supplies.png")
const HOIST := preload("res://assets/regions/cave/decor/hoist.png")
const PLANK := preload("res://assets/regions/cave/platforms/scaffold_deck.png")
const FOOT := preload("res://assets/regions/cave/platforms/prop_timber_support.png")
const RUNGS := {
	"ladder_single":preload("res://assets/regions/cave/platforms/ladder_single.png"),
	"ladder_top":preload("res://assets/regions/cave/platforms/ladder_top.png"),
	"ladder_middle":preload("res://assets/regions/cave/platforms/ladder_middle.png"),
	"ladder_bottom":preload("res://assets/regions/cave/platforms/ladder_bottom.png"),
}
const CART_RECT := Rect2(544.0,384.3,86.0,66.0)
const HOIST_RECT := Rect2(664.0,323.0,194.0,160.0)
const SUPPLIES_RECT := Rect2(861.0,274.6,58.0,40.31)
const LADDER_CUT := 122
const BRACE_CUT := 224
const FOOT_SINK := 1.15
static var _extensions := {}

static func _draw(canvas: CanvasItem, art: Texture2D,r:Rect2,cam:float,tint:Color=Color.WHITE) -> void:
	r.position.x-=cam
	if r.end.x<0.0 or r.position.x>960.0: return
	canvas.draw_texture_rect(art,r,false,tint)

static func distant(canvas:CanvasItem,cam:float) -> void:
	# The dark mine silhouette is set into the bank; hanging formations
	# meet the top of the original wall instead of floating mid-air.
	_draw(canvas,MINE,Rect2(683,357,202,128),cam*.96,Color(.77,.85,.90,.48))
	_draw(canvas,STONE_TEETH,Rect2(422,-11,240,159),cam*.91,Color(.53,.63,.74,.50))
	_draw(canvas,STONE_TEETH,Rect2(810,-19,175,116),cam*.91,Color(.53,.63,.74,.42))

static func structures(canvas:CanvasItem,cam:float) -> void:
	# Lathed wood and decor are painted before the soil/deck surfaces so
	# those surfaces cover the 1 px inset. Hoist bucket hangs from its rope.
	_draw(canvas,HOIST,HOIST_RECT,cam,Color(.54,.65,.76,.53))
	_draw(canvas,CART,CART_RECT,cam,Color(.93,.94,.98))
	_draw(canvas,SUPPLIES,SUPPLIES_RECT,cam)
	for brace in Route.BRACES:
		var x: float = brace[0]
		var upper: bool = brace[1]
		_draw_seated(canvas,FOOT,Route.support_rect(x,upper),cam,BRACE_CUT,Route.support_base(x,upper))
	for rail in Route.LADDERS:
		var n:=maxi(1,roundi(rail.size.y/46.0))
		for i in range(n):
			var art: Texture2D=RUNGS[Wood.ladder_piece(i,n)]
			var r:=Wood.ladder_rect(rail,i,n)
			if i==n-1: _draw_seated(canvas,art,r,cam,LADDER_CUT,rail.end.y)
			else: _draw(canvas,art,r,cam)

static func decks(canvas:CanvasItem,cam:float) -> void:
	for deck in Route.DECKS:
		var segments:=Wood.deck_sections(1,deck.size.x)
		var w:float=deck.size.x/segments
		for i in range(segments):
			_draw(canvas,PLANK,Rect2(deck.position+Vector2(w*i,0),Vector2(w,Wood.DECK_HEIGHT)),cam)

static func opaque_top(x:float, y:float, images:Dictionary) -> float:
	var art:Texture2D
	var u:=0.0
	var top:=y
	var expected:=int(CREST)
	var scale:=TILE_H_SCALE
	if is_equal_approx(y,Route.LOWER_DECK.position.y):
		var w:=Route.LOWER_DECK.size.x/Wood.deck_sections(1,Route.LOWER_DECK.size.x)
		u=fposmod(x-Route.LOWER_DECK.position.x,w)/w
		art=PLANK
		expected=3
		scale=Wood.DECK_HEIGHT/PLANK.get_height()
	elif x<Route.DOWN_TO:
		if x<Route.DOWN_FROM: return y
		art=DOWN
		scale=(Route.TERRACE-Route.FLOOR)/160.0
		u=clampf((x-Route.DOWN_FROM)/(Route.DOWN_TO-Route.DOWN_FROM),0.0,1.0)
		top=Route.FLOOR-CREST*scale
		expected+=roundi(u*160.0)
	elif x<Route.CUT_FROM:
		art=FLAT
		u=(x-Route.DOWN_TO)/(Route.CUT_FROM-Route.DOWN_TO)
		top=Route.TERRACE-CREST*scale
	elif x<Route.CUT_TO:
		art=DOWN
		scale=(Route.BOTTOM-Route.TERRACE)/160.0
		u=(x-Route.CUT_FROM)/(Route.CUT_TO-Route.CUT_FROM)
		top=Route.TERRACE-CREST*scale
		expected+=roundi(u*160.0)
	elif x<Route.UP_FROM:
		art=LOWER
		u=(x-Route.CUT_TO)/(Route.UP_FROM-Route.CUT_TO)
		top=Route.BOTTOM-CREST*scale
	else:
		art=UP
		u=clampf((x-Route.UP_FROM)/(Route.UP_TO-Route.UP_FROM),0.0,1.0)
		top=Route.FLOOR-CREST*scale
		expected+=roundi((1.0-u)*160.0)
	if not images.has(art): images[art]=art.get_image()
	var img: Image=images[art]
	var col:=clampi(floori(u*img.get_width()),0,img.get_width()-1)
	for at in range(maxi(0,expected-5),mini(img.get_height()-2,expected+10)):
		if img.get_pixel(col,at).a>=.88 and img.get_pixel(col,at+1).a>=.88 and img.get_pixel(col,at+2).a>=.88:
			return top+float(at)*scale
	return y

static func last_foot_pixel(image:Image,x:int,cut:int) -> int:
	for y in range(image.get_height()-1,cut+ceili((image.get_height()-cut)*.6)-1,-1):
		if image.get_pixel(x,y).a>=.82: return y
	return -1

static func foot_extension(art:Texture2D,r:Rect2,cut:int,anchor:float) -> float:
	if _extensions.has(r.position): return _extensions[r.position]
	var foot:=art.get_image()
	var images: Dictionary={}
	var needed:=0.0
	for col in range(foot.get_width()):
		var end:=last_foot_pixel(foot,col,cut)
		if end<0: continue
		var x:=r.position.x+(float(col)+.5)/foot.get_width()*r.size.x
		var y:=anchor if is_equal_approx(anchor,Route.LOWER_DECK.position.y) else Route.height(x)
		var current:=r.position.y+(float(end)+.5)/foot.get_height()*r.size.y
		var frac:=(float(end)+.5-cut)/(foot.get_height()-cut)
		needed=maxf(needed,(opaque_top(x,y,images)+FOOT_SINK-current)/frac)
	_extensions[r.position]=minf(needed,12.0)
	return _extensions[r.position]

static func _draw_seated(canvas:CanvasItem,art:Texture2D,r:Rect2,cam:float,cut:int,anchor:float) -> void:
	if r.end.x<cam or r.position.x>cam+960.0: return
	var extra:=foot_extension(art,r,cut,anchor)
	if extra<=.01:
		_draw(canvas,art,r,cam)
		return
	var size:=art.get_size()
	var h:=r.size.y*cut/size.y
	var pos:=r.position-Vector2(cam,0)
	canvas.draw_texture_rect_region(art,Rect2(pos,Vector2(r.size.x,h)),Rect2(0,0,size.x,cut))
	canvas.draw_texture_rect_region(art,Rect2(pos+Vector2(0,h),Vector2(r.size.x,r.size.y-h+extra)),
		Rect2(0,cut,size.x,size.y-cut))

static func _tile(canvas:CanvasItem,art:Texture2D,x:float,y:float,w:float,cam:float,scale:float=TILE_H_SCALE) -> void:
	var r := Rect2(x,y-CREST*scale,w,art.get_height()*scale)
	_draw(canvas,art,r,cam)

static func _legacy_tiles(canvas:CanvasItem,art:Texture2D,y:float,size:Vector2,cam:float,width:float) -> void:
	if not art: return
	var start:=maxf(BLEND_FROM,cam)
	var end:=minf(width,cam+960.0)
	for i in range(floori(start/size.x),ceili(end/size.x)):
		var world_x:=i*size.x
		var cut:=maxf(BLEND_FROM-world_x,0.0)
		var right:=minf(size.x,width-world_x)
		if right<=cut: continue
		var region:=Rect2(cut/size.x*art.get_width(),0,(right-cut)/size.x*art.get_width(),art.get_height())
		canvas.draw_texture_rect_region(art,Rect2(world_x+cut-cam,y,right-cut,size.y),region)

static func coverage(x:float) -> float:
	var t:=clampf((x-BLEND_FROM)/(BLEND_TO-BLEND_FROM),0.0,1.0)
	return 1.0-t*t*(3.0-2.0*t)

static func _quad(x0:float,x1:float,y0:float,y1:float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)])

static func _fade(color:Color,a0:float,a1:float) -> PackedColorArray:
	return PackedColorArray([Color(color,a0),Color(color,a1),Color(color,a1),Color(color,a0)])

static func _tail(canvas:CanvasItem,cam:float) -> void:
	var start_x:=Route.UP_TO
	var width:=BLEND_TO-start_x
	var image_top:=Route.FLOOR-CREST*TILE_H_SCALE
	var image_height:=FLAT.get_height()*TILE_H_SCALE
	var bottom:=image_top+image_height
	var hold:=BLEND_FROM-start_x
	if cam<BLEND_FROM and cam+960.0>start_x:
		canvas.draw_rect(Rect2(start_x-cam,bottom,hold,541.0-bottom),BED)
		var src:=Rect2(0,0,hold/width*FLAT.get_width(),FLAT.get_height())
		canvas.draw_texture_rect_region(FLAT,Rect2(start_x-cam,image_top,hold,image_height),src)
	var span:=BLEND_TO-BLEND_FROM
	for i in range(STRIPS):
		var x0:=BLEND_FROM+span*float(i)/STRIPS
		var x1:=BLEND_FROM+span*float(i+1)/STRIPS
		if x1<=cam or x0>=cam+960.0: continue
		var a0:=coverage(x0)
		var a1:=coverage(x1)
		canvas.draw_polygon(_quad(x0-cam,x1-cam,bottom,541),_fade(BED,a0,a1))
		var uv:=_quad((x0-start_x)/width,(x1-start_x)/width,0,1)
		canvas.draw_polygon(_quad(x0-cam,x1-cam,image_top,bottom),_fade(Color.WHITE,a0,a1),uv,FLAT)

static func terrain(canvas:CanvasItem,cam:float,width:float,legacy_grass:Texture2D,legacy_underlay:Texture2D) -> void:
	if cam+960.0>BLEND_FROM:
		var old_x:=maxf(0.0,BLEND_FROM-cam)
		canvas.draw_rect(Rect2(old_x,Route.FLOOR,maxf(0.0,minf(960.0,width-cam)-old_x),540.0-Route.FLOOR),LEGACY_BED)
		_legacy_tiles(canvas,legacy_underlay,Route.FLOOR+32.0,Vector2(192,88),cam,width)
		_legacy_tiles(canvas,legacy_grass,Route.FLOOR,Vector2(64,32),cam,width)
	if cam>=BLEND_TO: return
	if cam<Route.UP_TO:
		var fill:=PackedVector2Array([Vector2(-cam,Route.FLOOR+7.0)])
		for x in Route.BREAKS: fill.append(Vector2(float(x)-cam,Route.height(x)+7.0))
		fill.append(Vector2(Route.UP_TO-cam,541))
		fill.append(Vector2(-cam,541))
		canvas.draw_colored_polygon(fill,BED)
		for i in range(3):
			var x:=i*TILE_W
			_tile(canvas,FLAT,x,Route.FLOOR,minf(TILE_W,Route.DOWN_FROM-x),cam)
		_tile(canvas,DOWN,Route.DOWN_FROM,Route.FLOOR,Route.DOWN_TO-Route.DOWN_FROM,cam,(Route.TERRACE-Route.FLOOR)/160.0)
		_tile(canvas,FLAT,Route.DOWN_TO,Route.TERRACE,Route.CUT_FROM-Route.DOWN_TO,cam)
		_tile(canvas,DOWN,Route.CUT_FROM,Route.TERRACE,Route.CUT_TO-Route.CUT_FROM,cam,(Route.BOTTOM-Route.TERRACE)/160.0)
		_tile(canvas,LOWER,Route.CUT_TO,Route.BOTTOM,Route.UP_FROM-Route.CUT_TO,cam)
		_tile(canvas,UP,Route.UP_FROM,Route.FLOOR,Route.UP_TO-Route.UP_FROM,cam)
	if cam+960.0>Route.UP_TO: _tail(canvas,cam)
