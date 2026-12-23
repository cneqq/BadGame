extends Node2D
# One fitted painting, two character layers and two torch-local effects. No video,
# animation frame atlases, or gameplay physics. Source painting coordinates.
const SOURCE := Vector2(1859,846)
const SCREEN := Vector2(960,540)
const ROOT_PATH := "res://assets/menu/"
const ROWS := [
	Rect2(644,277,539,123),
	Rect2(727,408,409,95),
	Rect2(806,513,251,90),
]
const ROUTES := ["heroes","settings","guide"]
const POINTERS := [Vector2(666,318),Vector2(710,432),Vector2(801,536)]
# Eight local embers share the same exact loop as the torch.
const EMBERS := [
	[Vector4(.08,1.35,49,271),.62],[Vector4(.22,.91,72,270),.81],
	[Vector4(.31,1.14,98,271),.66],[Vector4(.46,1.29,141,269),.54],
	[Vector4(.58,.75,123,271),.83],[Vector4(.71,1.66,151,272),.56],
	[Vector4(.82,1.03,89,270),.73],[Vector4(.93,1.24,102,269),.81],
]
const MATTE := Color("#101d2b")
const WarpShader = preload("res://game/menu_idle.gdshader")
const EdgeShader = preload("res://game/menu_edge_fill.gdshader")
const Geometry = preload("res://game/home_layer_geometry.gd")
static func version_label() -> String:
	var version := ""
	if FileAccess.file_exists("res://build_version.txt"):
		version = FileAccess.get_file_as_string("res://build_version.txt").strip_edges()
	elif OS.has_feature("editor"):
		var presets := ConfigFile.new()
		if presets.load("res://export_presets.cfg")==OK:
			for section in presets.get_sections():
				if presets.get_value(section,"name","")=="Android":
					version = str(presets.get_value(section+".options","version/name",""))
					break
	if version.is_empty(): version = str(ProjectSettings.get_setting("application/config/version",""))
	if version.ends_with("-alpha"): return "Альфа "+version.trim_suffix("-alpha")
	return version if not version.is_empty() else "BadGame"

var release_label := version_label()
var area := Rect2(Vector2.ZERO,SCREEN)
var safe := area
var painting := fitted()
var holder: Node2D
var edge: Sprite2D
var plate: Sprite2D
var layers: Array[Sprite2D] = []
var focal := 0
var press_id := -999
var press_row := -1
var press_inside := false
var elapsed := 0.0
const LOOP := 4.0

static func fitted(size: Vector2 = SCREEN) -> Rect2:
	var s: float = minf(size.x/SOURCE.x,size.y/SOURCE.y)
	return Rect2((size-SOURCE*s)*.5,SOURCE*s)

func source_point(p: Vector2) -> Vector2:
	return painting.position+p*(painting.size/SOURCE)

func action_rect(which: int) -> Rect2:
	var r: Rect2=ROWS[which]
	return Rect2(source_point(r.position),r.size*(painting.size/SOURCE))

func hit(p: Vector2) -> int:
	if not safe.has_point(p): return -1
	for i in ROWS.size():
		if action_rect(i).has_point(p): return i
	return -1

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	show_behind_parent=true
	edge=_sprite(self,"background",Vector2.ZERO)
	if edge:
		var extension:=ShaderMaterial.new()
		extension.shader=EdgeShader
		edge.material=extension
	holder=Node2D.new()
	add_child(holder)
	plate=_sprite(holder,"background",Vector2.ZERO)
	for i in Geometry.LAYERS.size():
		var entry: Array=Geometry.LAYERS[i]
		var piece:=_sprite(holder,entry[0],entry[1])
		if not piece: continue
		var m:=ShaderMaterial.new()
		m.shader=WarpShader
		m.set_shader_parameter("layer_kind",entry[2])
		m.set_shader_parameter("crop_origin",Vector2(entry[1]))
		m.set_shader_parameter("crop_size",piece.texture.get_size())
		piece.material=m
		layers.append(piece)
	set_view(area,safe)
	phase(0.0)

func set_view(window: Rect2, visible_safe: Rect2) -> void:
	area=window
	safe=visible_safe
	painting=fitted(area.size)
	painting.position+=area.position
	if is_instance_valid(holder):
		holder.position=painting.position
		holder.scale=painting.size/Vector2(Geometry.SIZE)
	if is_instance_valid(edge):
		edge.position=area.position
		edge.scale=area.size/Vector2(Geometry.SIZE)
		edge.visible=(area.size-painting.size).abs().length()>.0001
		var m:=edge.material as ShaderMaterial
		m.set_shader_parameter("image_origin",(painting.position-area.position)/area.size)
		m.set_shader_parameter("image_size",painting.size/area.size)
	cancel_press()
	queue_redraw()

func _sprite(holder: Node2D, name_: String, at_: Vector2) -> Sprite2D:
	var path:=ROOT_PATH+name_+".png"
	if not ResourceLoader.exists(path): return null
	var tx:=load(path) as Texture2D
	if not tx: return null
	var s:=Sprite2D.new()
	s.texture=tx
	s.centered=false
	s.position=at_
	s.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	holder.add_child(s)
	return s

func cancel_press() -> void:
	press_id=-999
	press_inside=false
	press_row=-1

func begin_press(id: int,p: Vector2) -> void:
	if press_row!=-1: return
	var n:=hit(p)
	if n<0: return
	press_id=id
	press_row=n
	press_inside=true
	focal=n

func move_pointer(id: int,p: Vector2) -> void:
	var n:=hit(p)
	if press_row!=-1:
		if id==press_id: press_inside=(n==press_row)
	elif id==-1 and n>=0: focal=n

func end_press(id: int,p: Vector2) -> int:
	if press_row==-1 or id!=press_id: return -1
	var n:=press_row if hit(p)==press_row else -1
	cancel_press()
	return n

func move_focus(step_: int) -> void:
	cancel_press()
	focal=posmod(focal+step_,ROWS.size())

func phase(seconds: float) -> void:
	elapsed=fposmod(seconds,LOOP)
	var theta:=elapsed*TAU/LOOP
	for layer in layers:
		(layer.material as ShaderMaterial).set_shader_parameter("phase",theta)

func advance(dt: float) -> void:
	if visible: phase(elapsed+dt)

func show_home(on: bool) -> void:
	if not on: cancel_press()
	visible=on

func _draw() -> void:
	if not plate: draw_rect(area,MATTE)

func paint_foreground(canvas: Node2D,font: Font) -> void:
	var turn:=elapsed/LOOP
	for spec: Array in EMBERS:
		var ember:Vector4=spec[0]
		var cycle:=fposmod(turn+ember.x,1.0)
		var fade:=pow(maxf(0.0,sin(PI*cycle)),1.45)*float(spec[1])
		if fade<.04: continue
		var xy:=Vector2(ember.z+(12+ember.y*13)*sin(5.5*cycle)+4*sin(TAU*turn+ember.x*9),ember.w-(74+ember.y*58)*cycle)
		var center:=source_point(xy*SOURCE/Vector2(Geometry.SIZE))
		var radius:=1.25 if ember.y>.99 and fade>.44 else .63
		canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-radius*1.5),center+Vector2(radius,0),center+Vector2(0,radius),center+Vector2(-radius,0)]),Color(1.0,176.0/255.0,82.0/255.0,.92*fade))

	var pressed:=press_row==focal and press_inside
	var origin: Vector2=POINTERS[focal]
	var x:=4.0 if pressed else 0.0
	var p:=source_point(origin+Vector2(x,0))
	var k:=painting.size.x/SOURCE.x
	var ink:=PackedVector2Array([p,p+Vector2(29,22)*k,p+Vector2(0,45)*k])
	canvas.draw_colored_polygon(ink,Color("#ffc276") if pressed else Color("#f85a4a"))
	canvas.draw_polyline(PackedVector2Array([ink[2],ink[0],ink[1]]),Color("#e59159") if pressed else Color("#e77344"),.8,true)
	if pressed:
		var r:=action_rect(focal)
		var y:=r.end.y-3
		var mid:=r.get_center().x
		canvas.draw_line(Vector2(mid-26,y),Vector2(mid+26,y),Color("#f8ce81"),1.8,true)
	var origin_badge:=source_point(Vector2(62,815))
	# Keep the tiny release label clear of Android cutouts and corner clipping;
	# unlike the painting it is rendered text and can move a few pixels.
	var size:=clampi(roundi(12*k/(SCREEN.x/SOURCE.x)),10,15)
	var extent:=font.get_string_size(release_label,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	origin_badge.x=clampf(origin_badge.x,safe.position.x+9,maxf(safe.position.x+9,safe.end.x-extent.x-9))
	origin_badge.y=clampf(origin_badge.y,safe.position.y+extent.y+8,maxf(safe.position.y+extent.y+8,safe.end.y-8))
	canvas.draw_string(font,origin_badge,release_label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#aaa5af"))
