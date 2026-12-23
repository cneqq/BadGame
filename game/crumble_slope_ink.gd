extends RefCounted
## Same line endpoints as the physics. An opaque cut of the existing rock
## texture, seated in the original high bank at one end; no new bitmap art.
const ROCK:=preload("res://assets/terrain_continuous/rock.png")
const BODY:=Rect2(34,22,62,29)
const FRAGMENT_TIME:=.47
const SHADE:=Color(.80,.83,.76)
const EDGE:=Color("#9c9b7f")

static func point(state:Dictionary,t:float,cam:float)->Vector2:
	return Vector2(state.a).lerp(state.b,t)-Vector2(cam,0)

static func slab(c:CanvasItem,state:Dictionary,cam:float)->void:
	var uvs:=ROCK.get_size()
	for i in 4:
		var p:=point(state,float(i)/4.0,cam)
		var q:=point(state,float(i+1)/4.0,cam)
		var low:float=[17.0,16.0,14.0,9.0,4.0][i]
		var end:float=[17.0,16.0,14.0,9.0,4.0][i+1]
		var uv:=BODY.position/uvs
		var u:=Vector2(BODY.size.x,0)/uvs
		var h:=Vector2(0,BODY.size.y)/uvs
		c.draw_polygon(PackedVector2Array([p,q,q+Vector2(0,end),p+Vector2(0,low)]),
			PackedColorArray([SHADE]),PackedVector2Array([uv,uv+u,uv+u+h,uv+h]),ROCK)
		c.draw_line(p,q,EDGE,1.3,true)

static func warning(c:CanvasItem,state:Dictionary,cam:float)->void:
	var t:=clampf(float(state.age)/float(state.duration),0,1)
	var sign_x:=signf(float(state.b.x)-float(state.a.x))
	# Existing ice fracture's readable warning rhythm: a bright crack line
	# and a few tiny grains falling before the contact is removed.
	for i in 3:
		var p:=point(state,.27+.25*i,cam)
		var zig:=PackedVector2Array([p,p+Vector2(3.0*sign_x,3),p+Vector2(-1.5*sign_x,7),p+Vector2(4.0*sign_x,11-i*2)])
		c.draw_polyline(zig,Color(.13,.12,.10,.9),2.7,true)
		c.draw_polyline(zig,Color(.89,.64,.31,.36+.5*t),1.2,true)
	for j in 6:
		var k:=fposmod(float(state.age)*1.8+j*.27,1.0)
		var p:=point(state,.2+j*.12,cam)+Vector2(sign_x*(j%3-1)*k*4.0,9+22*k*k)
		c.draw_circle(p,1.5,Color(.66,.53,.36,(1-k)*.74))

static func fragments(c:CanvasItem,state:Dictionary,cam:float)->void:
	if state.age>=FRAGMENT_TIME: return
	var t:=clampf(float(state.age)/FRAGMENT_TIME,0,1)
	var sign_x:=signf(float(state.b.x)-float(state.a.x))
	for i in 6:
		# Fragment tops begin below the old contact; no intact fake floor.
		var p:=point(state,.10+i*.15,cam)+Vector2(sign_x*(i-2)*t*6.0,3.0+42.0*t*t)
		var size:=Vector2(13.0-i%2*4.0,9.0-i%3)
		c.draw_texture_rect(ROCK,Rect2(p-Vector2(size.x*.5,0),size),false,Color(1,1,1,1.0-t))

# Gutter bounds are local to the same arena canvas as point(). They may
# extend left and/or right of the logical 960px board on wide displays.
static func on_screen(state:Dictionary,cam:float,bounds:Rect2)->bool:
	if state.is_empty(): return false
	return maxf(state.a.x,state.b.x)>=cam+bounds.position.x-35.0 and minf(state.a.x,state.b.x)<=cam+bounds.end.x+35.0

static func surface(c:CanvasItem,state:Dictionary,cam:float,bounds:Rect2)->void:
	if not on_screen(state,cam,bounds): return
	if state.phase=="broken":
		fragments(c,state,cam)
		return
	slab(c,state,cam)
	if state.phase=="warning": warning(c,state,cam)
