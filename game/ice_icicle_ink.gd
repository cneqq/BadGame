extends RefCounted
## Render one ice tooth, not the entire decorative cluster. All phase timing,
## world coordinates and the danger radius come from the encounter snapshot.
const ATLAS := "res://assets/expansion/atlases/ice.webp"
const CELL := Vector2(1152,384) # regions.json: ice/icicles (cell 7)
const SOURCE_TIP := Vector2(142,302)
const CROWN_Y := 89.0
const CROWN := [Vector2(94,94),Vector2(105,89),Vector2(123,90),Vector2(141,95),
	Vector2(163,97),Vector2(182,93),Vector2(190,97),Vector2(185,126),Vector2(178,143),
	Vector2(172,159),Vector2(153,154),Vector2(140,151),Vector2(121,155),
	Vector2(113,153),Vector2(106,146),Vector2(98,145),Vector2(90,128)]
# This shape excludes both neighbouring teeth. Its last visible pixel sits
# at SOURCE_TIP, so the simulated point and the ink tip share one origin.
const TOOTH := [Vector2(115,152),Vector2(135,148),Vector2(151,149),Vector2(172,157),
	Vector2(166,181),Vector2(145,291),SOURCE_TIP,Vector2(139,297),
	Vector2(124,218),Vector2(121,196),Vector2(117,177)]
const SHADOW := Color("#172a39")
const SIGNAL := Color("#ffd397")
const FROST := Color("#c4efff")
const BURST := .31
var _atlas:Texture2D
var _crown_uv:=PackedVector2Array()
var _tooth_uv:=PackedVector2Array()

static func frame(s:Dictionary,cam:float,width:float) -> Dictionary:
	if s.is_empty(): return {}
	var phase:String=s.phase
	if phase not in ["idle","warn","fall","spent"]: return {}
	var x:float=float(s.x)-cam
	var anchor:float=s.anchor_y
	var hit:float=s.impact_y
	var r:float=s.get("danger_half_width",s.radius) # model includes the hero half-width
	if r<=0.0 or hit<=anchor: return {}
	if x+maxf(r,26.0)<0.0 or x-maxf(r,26.0)>width: return {}
	var age:=maxf(0.0,float(s.age))
	var u:=clampf(age/maxf(.001,float(s.duration)),0.0,1.0)
	var top:float=s.get("ceiling_y",anchor-38.0)
	var height:=anchor-top
	if height<=0.0: return {}
	var k:=height/(SOURCE_TIP.y-CROWN_Y)
	# Keep the original facet ratios unless the small art would otherwise
	# be thinner than a readable line. Do not shift the impact footprint.
	var scale:=Vector2(clampf(k*1.10,.19,.38),k)
	var swing:=0.0
	if phase=="warn":
		# Warning motion tapers to zero before release; no snap on frame one.
		swing=1.6*sin(u*TAU*3.0)*sin(PI*u)
	return {"phase":phase,"age":age,"u":u,"mount":Vector2(x,anchor),"scale":scale,
		"tip":Vector2(x+swing,float(s.tip_y)),"impact":Vector2(x,hit),
		"radius":r,"warn":phase=="warn" or phase=="fall",
		"burst":phase=="spent" and age<BURST}

static func _uv(vertices:Array,size:Vector2)->PackedVector2Array:
	var points:=PackedVector2Array()
	for p:Vector2 in vertices: points.append((CELL+p)/size)
	return points

static func _poly(c:CanvasItem,vertices:Array,uv:PackedVector2Array,art:Texture2D,base:Vector2,scale:Vector2)->void:
	var dst:=PackedVector2Array()
	for p:Vector2 in vertices: dst.append(base+(p-SOURCE_TIP)*scale)
	c.draw_polygon(dst,PackedColorArray([Color.WHITE]),uv,art)

func draw(c:CanvasItem,s:Dictionary,cam:float,width:float)->void:
	var f:=frame(s,cam,width)
	if f.is_empty(): return
	if _atlas==null:
		_atlas=load(ATLAS)
		var size:=Vector2(_atlas.get_size())
		_crown_uv=_uv(CROWN,size)
		_tooth_uv=_uv(TOOTH,size)
	# The small bed of frost stays attached after the shard departs.
	_poly(c,CROWN,_crown_uv,_atlas,f.mount,f.scale)
	if f.warn:
		var mid:Vector2=f.impact
		var r:float=f.radius
		var a:=mid-Vector2(r,1.0)
		var b:=mid+Vector2(r,-1.0)
		var mark:=PackedVector2Array([a+Vector2(0,-4),a,b,b+Vector2(0,-4)])
		c.draw_polyline(mark,SHADOW,3.8,true)
		c.draw_polyline(mark,SIGNAL,1.55,true)
		var lift:float=9.0+(1.0-f.u)*5.0 if f.phase=="warn" else 7.0
		var h:=mid-Vector2(0,lift)
		var chevron:=PackedVector2Array([h+Vector2(-3.6,-2.8),h,h+Vector2(3.6,-2.8)])
		c.draw_polyline(chevron,SHADOW,3.5,true)
		c.draw_polyline(chevron,SIGNAL,1.6,true)
	if f.phase!="spent":
		_poly(c,TOOTH,_tooth_uv,_atlas,f.tip,f.scale)
		if f.phase=="warn":
			var seam:Vector2=f.mount+Vector2(0,-148)*Vector2(f.scale)
			var crack:=PackedVector2Array([seam+Vector2(-4,-2),seam+Vector2(-1,1),seam+Vector2(1,-1),seam+Vector2(4,1)])
			c.draw_polyline(crack,Color(FROST,.70+.30*f.u),1.25,true)
		return
	if f.burst:
		# Tiny shards spread from the surface, then disappear. No intact
		# tooth, residual hazard mark, or flash remains after the hit.
		var t:float=f.age
		var alpha:=1.0-smoothstep(.04,BURST,t)
		for i in 6:
			var side:=1 if i%2 else -1
			var arc:=maxf(0.0,(67.0+8.0*(i%3))*t-229.0*t*t)
			var p:Vector2=f.impact+Vector2(side*(2.0+(19.0+3*i)*t),-arc-2.0)
			c.draw_line(p,p+Vector2(side*2.0,-2.6-i%3),Color(FROST,alpha),1.5,true)
