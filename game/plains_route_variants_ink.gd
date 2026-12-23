extends RefCounted
## Only the new props are handled here. Native planks/rails draw in front
## and remain the true collision; the source sprites supply stone and rope.
const Routes := preload("res://game/plains_route_variants.gd")
const Bounds := preload("res://game/expansion_bounds.gd")
const ATLAS_PATH := "res://assets/expansion/atlases/plains.webp"
const BRIDGE := 2
const TUNNEL := 3
const BONES := 8
const ARCH_SHADE := Color(.67,.74,.72)
const SPAN_SHADE := Color(.72,.79,.75)
const BONES_SHADE := Color(.79,.84,.80)
# Bright upper edge measured in the existing bridge sprite, relative to its
# content rect (not to the padded 384px atlas cells). Map it to the native
# flat deck and the original bottom contact to the continuous ground.
const BRIDGE_X := [0,26,52,80,103,127,153,179,201,224,250,276,302]
const BRIDGE_LIP := [160,157,157,155,151,145,139,133,126,126,128,127,131]
const BRIDGE_FOOT := 252.0
const TUNNEL_SOLID_FOOT := 240.0
const BONES_SOLID_FOOT := 266.0
static var _atlas:Texture2D
static var _bridge_meshes:Dictionary={}

static func _texture() -> Texture2D:
	if _atlas==null: _atlas=load(ATLAS_PATH) as Texture2D
	return _atlas

static func _grounded(v:CanvasItem,id:int,r:Rect2,row:float,tint:Color)->void:
	var src:Rect2=Bounds.RECTS.plains[id]
	var base_y:float=r.end.y+1.0-row*r.size.y/src.size.y
	v.draw_texture_rect_region(_texture(),Rect2(Vector2(r.position.x,base_y),r.size),src,tint)

static func bridge_mesh(id:String,size:Vector2) -> ArrayMesh:
	var key:=[id,size]
	if _bridge_meshes.has(key): return _bridge_meshes[key]
	var src:Rect2=Bounds.RECTS.plains[BRIDGE]
	var tex_size:=_texture().get_size()
	var deck_h:float=Routes.SPAN_HEIGHT[id]
	var lip_y:float=size.y-deck_h
	var flip:=id=="prop_route_plains_bridge_lower"
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()
	# Share the measured upper edge, seated foot and alpha tail across
	# adjacent strips to keep the canvas mesh continuous.
	for i in BRIDGE_X.size():
		var j:=BRIDGE_X.size()-1-i if flip else i
		var sx:float=BRIDGE_X[j]
		var dx:float=(src.size.x-sx if flip else sx)*size.x/src.size.x
		var art_lip:float=BRIDGE_LIP[j]
		for row in 4:
			var sy:float=[0.0,art_lip,BRIDGE_FOOT,src.size.y][row]
			var dy:float=[lip_y-art_lip*size.x/src.size.x,lip_y,size.y+1.0,size.y+4.0][row]
			points.append(Vector2(dx,dy))
			uvs.append((src.position+Vector2(minf(sx,src.size.x-.5),minf(sy,src.size.y-.5)))/tex_size)
		if i==0: continue
		var a:=(i-1)*4
		var b:=i*4
		for row in 3:
			indices.append_array(PackedInt32Array([a+row,b+row,b+row+1,a+row,b+row+1,a+row+1]))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_bridge_meshes[key]=mesh
	return mesh

static func draw(v:CanvasItem,id:String,r:Rect2)->bool:
	if Routes.SPAN_HEIGHT.has(id):
		var mesh:=bridge_mesh(id,r.size)
		v.draw_mesh(mesh,_texture(),Transform2D(0.0,r.position),SPAN_SHADE)
		return true
	match id:
		"prop_route_plains_tunnel_arch":
			_grounded(v,TUNNEL,r,TUNNEL_SOLID_FOOT,ARCH_SHADE)
			return true
		"prop_route_plains_bones":
			_grounded(v,BONES,r,BONES_SOLID_FOOT,BONES_SHADE)
			return true
	return false
