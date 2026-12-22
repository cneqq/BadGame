extends RefCounted
## One high lookout over two climbable ice shelves. Soft blue ornaments are
## scenery only; the thick white crest and the brown scaffold carry feet.
const Route := preload("res://game/ice_slice.gd")
const FLAT := preload("res://assets/regions/ice/terrain/flat.png")
const LOWER := preload("res://assets/regions/ice/terrain/ledge.png")
const DOWN := preload("res://assets/regions/ice/terrain/down.png")
const UP := preload("res://assets/regions/ice/terrain/up.png")
const FALLS := preload("res://assets/regions/ice/background/frozen_falls.png")
const CRYSTALS := preload("res://assets/regions/ice/decor/crystals.png")
const BOULDERS := preload("res://assets/regions/ice/decor/ice_boulders.png")
const SLED := preload("res://assets/regions/ice/decor/sled.png")
const BAY := preload("res://assets/regions/ice/structures/platform.png")
# PNG crest has the high contact at y54, low contact at y213. Each diagonal
# uses its own vertical scale to meet its neighboring walkable shelf exactly.
const CREST := 54.0
const INK_RISE := 159.0
const TILE_Y_SCALE := .36
const BED := Color("#172a3d")
const LEGACY_BED := Color("#304555")
const ENTRY_FROM := 389.0
const ENTRY_TO := Route.ENTRY_RISE
const JOIN_FROM := Route.ROOMS_FROM-30.0
const JOIN_TO := Route.ROOMS_FROM+50.0
const STRIPS := 6
# Composite source: snow beam reaches >95% width near source row 7;
# its base plates and ladder rails are solid through about source row 296.
const BAY_RECT := Rect2(743.0,257.9,210.0,93.4)
const ILLUSTRATION_TONE := Color(.63,.77,.87,.69)

static func _draw(canvas:CanvasItem,art:Texture2D,r:Rect2,cam:float,tone:Color=Color.WHITE)->void:
	r.position.x-=cam
	if r.end.x<0.0 or r.position.x>960.0: return
	canvas.draw_texture_rect(art,r,false,tone)

static func distant(canvas:CanvasItem,cam:float)->void:
	# Foot seated in a low, broad ice shelf. This subdued rear silhouette
	# is visually continuous with the existing cave and never casts a shadow
	# onto the playable lane.
	if cam>1450.0: return
	var drift:=cam*.62
	_draw(canvas,FALLS,Rect2(568,241,269,180),drift,Color(.53,.72,.81,.56))
	var shelf:=PackedVector2Array([Vector2(549-drift,420),Vector2(573-drift,413),Vector2(814-drift,413),Vector2(857-drift,421),Vector2(826-drift,426),Vector2(566-drift,426)])
	canvas.draw_colored_polygon(shelf,Color(.26,.43,.48,.33))

static func structures(canvas:CanvasItem,cam:float)->void:
	# Both feet and the baked ladder are embedded in the high shelf. The
	# visually cooler decor is laid behind the active snow silhouette.
	_draw(canvas,CRYSTALS,Rect2(567,343.0,55,52.4),cam,ILLUSTRATION_TONE)
	_draw(canvas,BOULDERS,Rect2(860,326.0,41,23.5),cam,ILLUSTRATION_TONE)
	_draw(canvas,SLED,Rect2(1127,390.0,55,32.4),cam,Color(.73,.82,.87,.77))
	_draw(canvas,BAY,BAY_RECT,cam)

static func decks(_canvas:CanvasItem,_cam:float)->void:
	# Beam and ladder share the single original composite. Drawing the
	# deck again would paint double wood and a second false collision edge.
	pass

static func _legacy(canvas:CanvasItem,cam:float,width:float,art:Texture2D,x0:float,x1:float)->void:
	if x1<=cam or x0>=cam+960.0: return
	var lo:=maxf(x0,cam)
	var hi:=minf(width,minf(x1,cam+960.0))
	if hi<=lo: return
	if art==null:
		canvas.draw_rect(Rect2(lo-cam,Route.FLOOR,hi-lo,541.0-Route.FLOOR),LEGACY_BED)
		return
	const TILE := 256.0
	for i in range(floori(lo/TILE),ceili(hi/TILE)):
		var world_x:=i*TILE
		var cut_l:=maxf(x0-world_x,0.0)
		var cut_r:=minf(x1-world_x,TILE)
		if cut_r<=cut_l: continue
		var src:=Rect2(cut_l/TILE*art.get_width(),0,(cut_r-cut_l)/TILE*art.get_width(),art.get_height())
		canvas.draw_texture_rect_region(art,Rect2(world_x+cut_l-cam,Route.FLOOR,cut_r-cut_l,120.0),src)

static func _tile(canvas:CanvasItem,art:Texture2D,x0:float,x1:float,y0:float,y1:float,cam:float)->void:
	var dy:=absf(y1-y0)
	var sy:=dy/INK_RISE if dy>.01 else TILE_Y_SCALE
	var top:=minf(y0,y1)-CREST*sy
	_draw(canvas,art,Rect2(x0,top,x1-x0,art.get_height()*sy),cam)

static func _smooth(t:float)->float: return t*t*(3.0-2.0*t)

static func _frost_transition(canvas:CanvasItem,x0:float,x1:float,cam:float,entering:bool)->void:
	if x1<=cam or x0>=cam+960.0: return
	var art_top:=Route.FLOOR-CREST*TILE_Y_SCALE
	var art_bottom:=art_top+FLAT.get_height()*TILE_Y_SCALE
	for i in STRIPS:
		var t0:=float(i)/STRIPS
		var t1:=float(i+1)/STRIPS
		var l:=lerpf(x0,x1,t0)-cam
		var r:=lerpf(x0,x1,t1)-cam
		if r<=0.0 or l>=960.0: continue
		var a0:=_smooth(t0)
		var a1:=_smooth(t1)
		if not entering:
			a0=1.0-a0
			a1=1.0-a1
		var from_u:=t0
		var to_u:=t1
		# The exit blend is the remainder of the same flat texture, keeping
		# both color and polygon angles in continuous UV phase at JOIN_FROM.
		if not entering:
			var span:=x1-Route.FALL_END
			from_u=(x0-Route.FALL_END+t0*(x1-x0))/span
			to_u=(x0-Route.FALL_END+t1*(x1-x0))/span
		var poly:=PackedVector2Array([Vector2(l,art_top),Vector2(r,art_top),Vector2(r,art_bottom),Vector2(l,art_bottom)])
		var lower:=PackedVector2Array([Vector2(l,art_bottom),Vector2(r,art_bottom),Vector2(r,541.0),Vector2(l,541.0)])
		var uv:=PackedVector2Array([Vector2(from_u,0),Vector2(to_u,0),Vector2(to_u,1),Vector2(from_u,1)])
		var colors:=PackedColorArray([Color(Color.WHITE,a0),Color(Color.WHITE,a1),Color(Color.WHITE,a1),Color(Color.WHITE,a0)])
		canvas.draw_polygon(lower,PackedColorArray([Color(BED,a0),Color(BED,a1),Color(BED,a1),Color(BED,a0)]))
		canvas.draw_polygon(poly,colors,uv,FLAT)

# Overpaint only the deeper material, never the snowy contact edge. The
# continuous depth shade follows Y on both ends of each slope, dissolving
# the differently scaled PNGs before their lower rectangular edges.
static func _deep_shade(canvas:CanvasItem,cam:float,x0:float,x1:float,y0:float,y1:float,left:float=1.0,right:float=1.0)->void:
	var l:=x0-cam
	var r:=x1-cam
	if r<=0.0 or l>=960.0: return
	const SHADE_FROM := 24.0
	const SHADE_TO := 46.0
	var far_l:=Vector2(l,y0+SHADE_TO)
	var far_r:=Vector2(r,y1+SHADE_TO)
	var near_l:=Vector2(l,y0+SHADE_FROM)
	var near_r:=Vector2(r,y1+SHADE_FROM)
	canvas.draw_polygon(PackedVector2Array([near_l,near_r,far_r,far_l]),
		PackedColorArray([Color(BED,0.0),Color(BED,0.0),Color(BED,right),Color(BED,left)]))
	canvas.draw_polygon(PackedVector2Array([far_l,far_r,Vector2(r,541.0),Vector2(l,541.0)]),
		PackedColorArray([Color(BED,left),Color(BED,right),Color(BED,right),Color(BED,left)]))

static func terrain(canvas:CanvasItem,cam:float,width:float,legacy_floor:Texture2D)->void:
	# Old phase at both ends; no flat fill under the ridge, even though its
	# crest is elevated here. The translucent blends only overlap on flats.
	_legacy(canvas,cam,width,legacy_floor,0.0,ENTRY_TO)
	_legacy(canvas,cam,width,legacy_floor,JOIN_FROM,width)
	if cam>=JOIN_TO or cam+960.0<=ENTRY_FROM: return
	_frost_transition(canvas,ENTRY_FROM,ENTRY_TO,cam,true)
	if cam<Route.FALL_END:
		var earth:=PackedVector2Array([Vector2(Route.ENTRY_RISE-cam-1.0,Route.FLOOR+5.0)])
		for i in Route.RIDGE_X.size():
			earth.append(Vector2(Route.RIDGE_X[i]-cam,float(Route.RIDGE_Y[i])+5.0))
		# Extend only the hidden fill by one pixel. Adjacent polygons and
		# texture rectangles then cannot reveal the sky at a half-pixel camera.
		earth.append(Vector2(Route.FALL_END-cam+1.0,Route.FLOOR+5.0))
		earth.append(Vector2(Route.FALL_END-cam+1.0,541.0))
		earth.append(Vector2(Route.ENTRY_RISE-cam-1.0,541.0))
		canvas.draw_colored_polygon(earth,BED)
		# Fast tier, pause, longer rise, lookout plateau and long descent.
		var tiles:=[UP,LOWER,UP,LOWER,DOWN]
		for i in tiles.size():
			_tile(canvas,tiles[i],Route.RIDGE_X[i],Route.RIDGE_X[i+1],Route.RIDGE_Y[i],Route.RIDGE_Y[i+1],cam)
	if cam<JOIN_FROM and cam+960.0>Route.FALL_END:
		var x:=Route.FALL_END-cam
		var w:=JOIN_FROM-Route.FALL_END
		var top:=Route.FLOOR-CREST*TILE_Y_SCALE
		var h:=FLAT.get_height()*TILE_Y_SCALE
		canvas.draw_rect(Rect2(x,Route.FLOOR+5.0,w,541.0-Route.FLOOR-5.0),BED)
		var src:=Rect2(0,0,w/(JOIN_TO-Route.FALL_END)*FLAT.get_width(),FLAT.get_height())
		canvas.draw_texture_rect_region(FLAT,Rect2(x,top,w,h),src)
	_frost_transition(canvas,JOIN_FROM,JOIN_TO,cam,false)
	_deep_shade(canvas,cam,Route.ENTRY_RISE-30.0,Route.ENTRY_RISE,Route.FLOOR,Route.FLOOR,0.0,1.0)
	for i in range(Route.RIDGE_X.size()-1):
		_deep_shade(canvas,cam,Route.RIDGE_X[i],Route.RIDGE_X[i+1],Route.RIDGE_Y[i],Route.RIDGE_Y[i+1])
	_deep_shade(canvas,cam,Route.FALL_END,Route.FALL_END+31.0,Route.FLOOR,Route.FLOOR,1.0,0.0)
