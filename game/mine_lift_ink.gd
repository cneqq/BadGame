extends RefCounted
## Pure view of the optional mine lift. The shaft stays attached to the top
## landing; only the hanging deck and the original winch crank follow travel.
const ATLAS_PATH := "res://assets/expansion/atlases/mine.webp"
# Supplied mine cells 0 (timber lift) and 1 (rope winch); separate the fixed
# beam, a chain link, and moving plank rather than drawing a second elevator.
const BEAM := Rect2(80,67,225,61)
const LINK := Rect2(106,144,26,32)
const PLANK := Rect2(89,249,207,62)
const DRUM := Rect2(431,94,204,195)
const DRUM_BASE := Rect2(635,202,85,87)
const CRANK_PIVOT := Vector2(634,155)
# Mask the handle only: its bounding rectangle would carry a chunk of the leg.
const CRANK := [Vector2(631,141),Vector2(643,141),Vector2(646,152),Vector2(645,171),
	Vector2(652,171),Vector2(661,127),Vector2(666,119),Vector2(713,121),
	Vector2(719,127),Vector2(719,139),Vector2(711,145),Vector2(674,143),
	Vector2(669,179),Vector2(665,193),Vector2(658,198),Vector2(638,199),
	Vector2(630,188)]
const ROPE_SHADE := Color("#4b535d")
const EDGE := Color("#f0c894")
const IRON := Color("#2a2530")
const BRASS := Color("#f7d88e")

var _atlas:Texture2D

static func replacement(id:String,state:Dictionary) -> bool:
	return id=="prop_route_lift" and not state.is_empty()

static func frame(state:Dictionary,cam:float,width:float) -> Dictionary:
	if state.is_empty(): return {}
	var deck:Rect2=state.deck
	deck.position.x-=cam
	if not deck.has_area() or deck.end.x< -24.0 or deck.position.x>width+24.0: return {}
	var top:=float(state.top_y)
	var travel:=float(state.bottom_y)-top
	if travel<=0.0: return {}
	var y:=deck.position.y
	var w:=deck.size.x
	var center:=deck.get_center().x
	var beam:=Rect2(center-w*.56,top-55.0,w*1.12,12.5)
	var drum_scale:=.123
	# Seat the feet of the drum on the timber. It must not move with the cab.
	var drum_origin:=Vector2(center-19.0,beam.position.y-193.0*drum_scale+2.0)
	var base:=drum_origin-DRUM.position*drum_scale
	var l:=Vector2(deck.position.x+w*.14,beam.end.y-2.0)
	var r:=Vector2(deck.end.x-w*.14,l.y)
	return {"deck":deck,"beam":beam,"left":l,"right":r,
		"drum_scale":drum_scale,"drum_base":base,
		"angle":(float(state.bottom_y)-y)/9.0,
		"direction":-1 if state.phase==&"up" else (1 if state.phase==&"down" else 0)}

func _chain(c:CanvasItem,start:Vector2,end_y:float) -> void:
	var visible:=end_y-start.y
	if visible<=0.0: return
	c.draw_line(start,Vector2(start.x,end_y),ROPE_SHADE,1.3,true)
	# Repeat a native chain link at constant size, cropping the last one.
	# Its width never stretches as the cab moves.
	var y:=start.y
	while y<end_y-.01:
		var h:=minf(6.0,end_y-y)
		c.draw_texture_rect_region(_atlas,Rect2(start.x-2.0,y,4.0,h),
			Rect2(LINK.position,Vector2(LINK.size.x,LINK.size.y*h/6.0)))
		y+=h

func _winch(c:CanvasItem,layout:Dictionary) -> void:
	var origin:Vector2=layout.drum_base
	var k:float=layout.drum_scale
	for src:Rect2 in [DRUM,DRUM_BASE]:
		c.draw_texture_rect_region(_atlas,Rect2(origin+src.position*k,src.size*k),src)
	var pivot:=origin+CRANK_PIVOT*k
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var size:=Vector2(_atlas.get_size())
	for p:Vector2 in CRANK:
		points.append(pivot+(p-CRANK_PIVOT).rotated(layout.angle)*k)
		uvs.append(p/size)
	c.draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,_atlas)

func surface(c:CanvasItem,state:Dictionary,cam:float,width:float) -> void:
	var f:=frame(state,cam,width)
	if f.is_empty(): return
	if _atlas==null: _atlas=load(ATLAS_PATH)
	var deck:Rect2=f.deck
	_chain(c,f.left,deck.position.y+2.0)
	_chain(c,f.right,deck.position.y+2.0)
	c.draw_texture_rect_region(_atlas,f.beam,BEAM)
	_winch(c,f)
	# Feet land exactly on this lip. The cabin, including its direction plate,
	# is drawn below it and spans the same width as the one-way collider.
	var cab:=Rect2(deck.position,Vector2(deck.size.x,13.0))
	c.draw_texture_rect_region(_atlas,cab,PLANK)
	c.draw_line(deck.position+Vector2(0,.5),Vector2(deck.end.x,deck.position.y+.5),EDGE,1.0)
	var mid:=Vector2(cab.get_center().x,cab.position.y+6.6)
	var direction:float=f.direction
	c.draw_rect(Rect2(mid-Vector2(5,3),Vector2(10,6)),IRON)
	if direction==0:
		c.draw_line(mid-Vector2(2.6,0),mid+Vector2(2.6,0),BRASS,1.2,true)
	else:
		c.draw_polyline(PackedVector2Array([mid+Vector2(-3,-1.2*direction),mid+Vector2(0,1.7*direction),mid+Vector2(3,-1.2*direction)]),BRASS,1.4,true)
