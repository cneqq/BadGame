extends RefCounted
## Two screen-space backplates share the exact same moon and framing. The
## foreground stays in world space so the painted rims never drift off the feet.
const Route := preload("res://game/night_route.gd")
const AQUEDUCT := preload("res://assets/night_plains/backgrounds/aqueduct.webp")
const CAMP := preload("res://assets/night_plains/backgrounds/camp.webp")
const SHORT := preload("res://assets/night_plains/structures/pier_short.webp")
const TALL := preload("res://assets/night_plains/structures/pier_tall.webp")
const CART := preload("res://assets/night_plains/structures/cart.webp")
const REFUGE := preload("res://assets/night_plains/structures/refuge.webp")
const STAIRS := preload("res://assets/night_plains/structures/stairs.webp")
const FENCE := preload("res://assets/night_plains/structures/palisade.webp")
const STONE := Color(.80,.84,.91)
const DECOR := Color(.62,.67,.76)
const BED := Color("#473a42")
static var white_4 := PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE])

static func background(c:CanvasItem,cam:float,width:float) -> void:
	var w:=540.0*AQUEDUCT.get_width()/AQUEDUCT.get_height()
	var drift:=clampf(cam/maxf(1.0,width-960.0),0.0,1.0)*112.0
	var dest:=Rect2((960.0-w+112.0)*.5-drift,0,w,540)
	var blend:=smoothstep(935.0,1175.0,cam+480.0)
	if blend<1.0: c.draw_texture_rect(AQUEDUCT,dest,false)
	if blend>0.0: c.draw_texture_rect(CAMP,dest,false,Color(1.0,1.0,1.0,blend))

static func _art(c:CanvasItem,tex:Texture2D,rect:Rect2,cam:float,tint:Color) -> void:
	if rect.end.x<cam or rect.position.x>cam+960: return
	rect.position.x-=cam
	c.draw_texture_rect(tex,rect,false,tint)

static func structures(c:CanvasItem,cam:float) -> void:
	_art(c,FENCE,Route.FENCE,cam,DECOR)
	_art(c,CART,Route.CART,cam,DECOR)
	_art(c,SHORT,Route.SHORT_A,cam,STONE)
	_art(c,TALL,Route.TALL,cam,STONE)
	_art(c,SHORT,Route.SHORT_B,cam,STONE)
	_art(c,REFUGE,Route.REFUGE,cam,STONE)
	_art(c,STAIRS,Route.STAIRS,cam,STONE)

static func _strip(c:CanvasItem,tex:Texture2D,x:float,y0:float,y1:float,h:float,cam:float,u0:float,u1:float) -> void:
	var points:=PackedVector2Array([Vector2(x-cam,y0),Vector2(x+64.0-cam,y1),Vector2(x+64.0-cam,y1+h),Vector2(x-cam,y0+h)])
	c.draw_polygon(points,white_4,PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)]),tex)

static func terrain(c:CanvasItem,cam:float,grass:Texture2D,underlay:Texture2D,end_x:float=INF) -> void:
	# Profile corners align to tile boundaries, so the continuous collision
	# line is exactly the top edge of each quad, even on an inclined bank.
	# Once past the authored swales, keep the same cheap flat tile painter.
	var first:=maxi(0,floori(cam/64.0))
	for i in range(first,ceili(minf(end_x,cam+960.0)/64.0)):
		var x:=float(i*64)
		var y0:=Route.height(x)
		var y1:=Route.height(x+64.0)
		var base:=maxf(y0,y1)+32.0
		c.draw_rect(Rect2(x-cam,base,64.0,560.0-base),BED)
		var u0:=float(i%3)/3.0
		if is_equal_approx(y0,y1):
			c.draw_texture_rect_region(underlay,Rect2(x-cam,y0+32,64,88),Rect2(underlay.get_width()*u0,0,underlay.get_width()/3.0,underlay.get_height()))
			c.draw_texture_rect(grass,Rect2(x-cam,y0,64,32),false)
		else:
			_strip(c,underlay,x,y0+32,y1+32,88,cam,u0,u0+1.0/3.0)
			_strip(c,grass,x,y0,y1,32,cam,0.0,1.0)
