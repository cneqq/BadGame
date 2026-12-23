extends RefCounted
## Pure view of the existing optional ice bridge collision rectangle.
const Bounds := preload("res://game/expansion_bounds.gd")
const ATLAS := "res://assets/expansion/atlases/ice.webp"
const FRAMES := {"idle":4,"crack":5,"broken":6}
const DEBRIS_TIME := .47
const SHADE := Color("#172334")
const WARNING := Color("#ffe4aa")
const WARNING_EDGE := Color("#f8ba70")
var _atlas: Texture2D

static func on_screen(deck:Rect2,width:float) -> bool:
	return deck.has_area() and deck.end.x>=-30.0 and deck.position.x<=width+30.0

static func frame(deck:Rect2,phase:String,age:float) -> Dictionary:
	if not deck.has_area() or not FRAMES.has(phase): return {}
	var index:int=FRAMES[phase]
	var region:Rect2=Bounds.RECTS.ice[index]
	if phase=="broken":
		if age>=DEBRIS_TIME: return {}
		var k:=clampf(age/DEBRIS_TIME,0.0,1.0)
		var width:=deck.size.x*lerpf(.82,.66,k)
		var height:=clampf(width*region.size.y/region.size.x,11.0,30.0)
		# Never offer a visible collision lip after the floor is gone. Falling
		# shards begin below it, recede, and disappear before the next scene.
		var drop:=4.0+42.0*k*k
		return {"src":region,"dst":Rect2(deck.get_center().x-width*.5,deck.position.y+drop,width,height),"alpha":1.0-smoothstep(.03,1.0,k),"index":index}
	# Keep the snowy top and icicles of the user's atlas, not the tall rock
	# backing beneath them. The same slice and baseline hold in both phases.
	region.size.y=94.0
	var h:=clampf(deck.size.y+12.0,21.0,29.0)
	return {"src":region,"dst":Rect2(deck.position-Vector2(0,h*.36),Vector2(deck.size.x,h)),"alpha":1.0,"index":index}

func surface(c:CanvasItem,state:Dictionary,camera_x:float,viewport_width:float) -> void:
	if state.is_empty(): return
	var deck:Rect2=state.rect
	deck.position.x-=camera_x
	if not on_screen(deck,viewport_width): return
	var sample:=frame(deck,state.phase,float(state.age))
	if sample.is_empty(): return
	if _atlas==null: _atlas=load(ATLAS)
	c.draw_texture_rect_region(_atlas,sample.dst,sample.src,Color(1.0,1.0,1.0,sample.alpha))

func warning(c:CanvasItem,state:Dictionary,camera_x:float,viewport_width:float) -> void:
	if state.get("phase","")!="crack": return
	var deck:Rect2=state.rect
	deck.position.x-=camera_x
	if not on_screen(deck,viewport_width): return
	var t:=clampf(float(state.age)/maxf(.001,float(state.get("duration",.9))),0.0,1.0)
	var contact:=deck.position.y
	var center:=Vector2(deck.get_center().x,contact-25.0)
	# A constant caution glyph and filling edge, not brightness pulsing.
	# Draw above the darkness and below heroes, never over the HUD.
	var sign:=PackedVector2Array([center+Vector2(0,-11),center+Vector2(10,8),center+Vector2(-10,8)])
	c.draw_colored_polygon(sign,SHADE)
	sign.append(sign[0])
	c.draw_polyline(sign,WARNING,1.8,true)
	c.draw_line(center+Vector2(0,-5),center+Vector2(0,1),WARNING,1.8,true)
	c.draw_circle(center+Vector2(0,4.4),1.1,WARNING,true)
	var pad:=minf(4.0,deck.size.x*.25)
	var p:=Vector2(deck.position.x+pad,contact+1.5)
	var q:=Vector2(deck.end.x-pad,contact+1.5)
	c.draw_line(p,q,Color(SHADE,.78),3.0,true)
	c.draw_line(p,q,Color(WARNING_EDGE,.58),1.2,true)
	if t>0.0: c.draw_line(p,p.lerp(q,t),WARNING,1.9,true)
