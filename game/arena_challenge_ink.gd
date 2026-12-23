extends RefCounted
## Pure view of the authored atlas flag and its three arena states.
const Bounds := preload("res://game/expansion_bounds.gd")
const ATLAS_PATH := "res://assets/expansion/atlases/events.webp"
const FLAG_CELL := 9
const FLAG_WIDTH := 46.0
const FLUTTER_TIME := .48
const FLUTTER_SAMPLES := 12
const DUST_TIME := .34
const TINT := {"ready":Color.WHITE,"active":Color("#fff6e8"),"spent":Color("#8e929e")}
const BADGE := {"ready":Color("#f9d79c"),"active":Color("#ffd0b6"),"spent":Color("#cddcd6")}
const SHADE := Color("#202632")
var _atlas:Texture2D
var _meshes:Dictionary={}

static func snapshot(m) -> Dictionary:
	return m.optional_arena_challenge() if m.has_method("optional_arena_challenge") else {}

static func frame(s:Dictionary,cam:float,bounds:Rect2,lift:float) -> Dictionary:
	if s.is_empty() or not TINT.has(s.get("phase","")): return {}
	var foot:Vector2=s.foot-Vector2(cam,0)
	var src:Rect2=Bounds.RECTS.events[FLAG_CELL]
	var size:=src.size*(FLAG_WIDTH/src.size.x)
	var dst:=Rect2(foot-Vector2(size.x*.5,size.y),size)
	var badge:=Vector2(foot.x,dst.position.y-9.0)
	var visible:=Rect2(bounds.position-Vector2(0,lift),bounds.size)
	var draw_flag:=dst.grow(18.0).intersects(visible)
	var target:Vector2=s.target-Vector2(cam,0)
	var age:=float(s.age)
	var spawn:bool=s.phase=="active" and age>=0.0 and age<DUST_TIME and visible.grow(28.0).has_point(target)
	if not draw_flag and not spawn: return {}
	var flutter:=0
	if s.phase=="active" and age>0.0 and age<FLUTTER_TIME:
		flutter=clampi(roundi(age/FLUTTER_TIME*FLUTTER_SAMPLES),0,FLUTTER_SAMPLES)
		if flutter==FLUTTER_SAMPLES: flutter=0
	return {"phase":s.phase,"src":src,"dst":dst,"foot":foot,"badge":badge,
		"flag":draw_flag,"flutter":flutter,"target":target,"spawn":spawn,"age":age}

static func flutter_vertex(u:float,v:float,size:Vector2,t:float) -> Vector2:
	# Leave both uprights, the crossbar, knots and ground contact untouched.
	var cloth:=maxf(0.0,1.0-absf(u-.5)/.22)*smoothstep(.24,.48,v)*(1.0-smoothstep(.88,.96,v))
	var settle:=1.0-smoothstep(.50,1.0,t)
	var wave:=sin(TAU*(1.55*t-.43*v))*smoothstep(0.0,.10,t)*cloth*settle
	return size*Vector2(u,v)+Vector2(2.4,-1.0)*wave

func _flutter_mesh(src:Rect2,size:Vector2,sample:int) -> ArrayMesh:
	if _meshes.has(sample): return _meshes[sample]
	const NX := 12
	const NY := 10
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	var atlas_size:=Vector2(_atlas.get_size())
	for j in NY+1:
		for i in NX+1:
			var u:=float(i)/NX
			var v:=float(j)/NY
			points.append(flutter_vertex(u,v,size,float(sample)/FLUTTER_SAMPLES))
			uvs.append((src.position+Vector2(u,v)*src.size)/atlas_size)
			if i>0 and j>0:
				var p:=j*(NX+1)+i
				triangles.append_array(PackedInt32Array([p-NX-2,p-NX-1,p,p-NX-2,p,p-1]))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_meshes[sample]=mesh
	return mesh

func surface(c:CanvasItem,f:Dictionary) -> void:
	if not f.get("flag",false): return
	if _atlas==null: _atlas=load(ATLAS_PATH)
	if _atlas==null: return
	var shade:Color=TINT[f.phase]
	var dst:Rect2=f.dst
	if f.flutter==0: c.draw_texture_rect_region(_atlas,dst,f.src,shade)
	else:
		var texture_mesh:=_flutter_mesh(f.src,dst.size,f.flutter)
		c.draw_mesh(texture_mesh,_atlas,Transform2D(0.0,dst.position),shade)

func signals(c:CanvasItem,f:Dictionary) -> void:
	if f.get("flag",false):
		var p:Vector2=f.badge
		var shade:Color=BADGE[f.phase]
		c.draw_circle(p,7.7,SHADE,true,-1,true)
		match f.phase:
			"ready":
				c.draw_polyline(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),
					p+Vector2(-4,0),p+Vector2(0,-4)]),shade,1.4,true)
			"active":
				c.draw_line(p+Vector2(-3.2,-3.3),p+Vector2(3.2,3.3),shade,1.65,true)
				c.draw_line(p+Vector2(3.2,-3.3),p+Vector2(-3.2,3.3),shade,1.65,true)
			"spent":
				c.draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,2.8),
					p+Vector2(4,-3.1)]),shade,1.7,true)
				if f.age>=0.0 and f.age<.42:
					var progress:float=smoothstep(0.0,.42,f.age)
					c.draw_arc(p,8.0+6.0*progress,0,TAU,24,Color(shade,.68*(1.0-progress)),1.0,true)
	if f.get("spawn",false):
		# Just two low dust strokes on each side, without a damage-sized ring.
		var q:Vector2=f.target
		var t:=clampf(float(f.age)/DUST_TIME,0.0,1.0)
		var shade:=Color("#e7bd92")
		shade.a=.56*(1.0-smoothstep(.12,1.0,t))
		for side in [-1,1]:
			for i in 2:
				var origin:=q+Vector2(float(side)*(8.0+float(i)*4.0+11.0*t),-3.0-float(i)*2.0-5.0*t)
				c.draw_line(origin,origin+Vector2(5.5*side,-1.0),shade,1.15,true)
