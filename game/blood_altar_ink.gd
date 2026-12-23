extends RefCounted
## Pure view of the combat event. The model supplies all phase/timing data.
const Bounds := preload("res://game/expansion_bounds.gd")
const ATLAS := "res://assets/expansion/atlases/events.webp"
const WIDTH := 78.0
const LIGHT := Color("#ffa584")
const COAL := Color("#ffd097")
const BURST := .48
var _atlas:Texture2D

static func snapshot(m) -> Dictionary:
	return m.optional_blood_altar() if m.stage==3 and m.has_method("optional_blood_altar") else {}

static func frame(s:Dictionary,cam:float,width:float) -> Dictionary:
	if s.is_empty() or s.phase not in ["idle","active","spent"]: return {}
	var feet:Vector2=s.foot-Vector2(cam,0)
	if feet.x< -WIDTH or feet.x>width+WIDTH: return {}
	var active:bool=s.phase=="active" and float(s.left)>0.0
	var age:float=maxf(0.0,float(s.age))
	var fire:=smoothstep(0.0,.22,age) if active else 0.0
	var reveal:=active and age<BURST
	var result:Dictionary={"foot":feet,"fire":fire,"age":age,"reveal":reveal,
		"idle_tint":Color("#a3a5ab") if s.phase=="spent" else Color.WHITE}
	for pair:Array in [["idle",4],["lit",5]]:
		var source:Rect2=Bounds.RECTS.events[pair[1]]
		var h:=WIDTH*source.size.y/source.size.x
		result[pair[0]+"_src"]=source
		result[pair[0]+"_dst"]=Rect2(feet-Vector2(WIDTH*.5,h),Vector2(WIDTH,h))
	return result

func surface(c:CanvasItem,s:Dictionary,cam:float,width:float) -> void:
	var f:=frame(s,cam,width)
	if f.is_empty(): return
	if _atlas==null: _atlas=load(ATLAS)
	# Both original frames share the same width and bottom row. Draw the stone
	# once at full fire, otherwise crossfade the new flame over the resting art.
	if f.fire<1.0: c.draw_texture_rect_region(_atlas,f.idle_dst,f.idle_src,f.idle_tint)
	if f.fire>0.0: c.draw_texture_rect_region(_atlas,f.lit_dst,f.lit_src,Color(Color.WHITE,f.fire))

func spark(c:CanvasItem,s:Dictionary,cam:float,width:float) -> void:
	var f:=frame(s,cam,width)
	if f.is_empty() or not f.reveal: return
	var t:float=f.age
	var fade:=1.0-smoothstep(.04,BURST,t)
	var p:Vector2=f.foot
	# Four little embers at each bowl. No full-screen impact or pulsing UI.
	for side in [-1,1]:
		var origin:=p+Vector2(23.3*side,-49.0)
		for i in 4:
			var q:=origin+Vector2((i-1.5)*12.0*t+side*7.0*t,-(27.0+i*8.0)*t+15.0*t*t)
			c.draw_line(q,q+Vector2((i-1.5)*.8,-1.7),Color(COAL if i<2 else LIGHT,.74*fade),1.35,true)
