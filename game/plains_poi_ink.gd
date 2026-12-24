extends RefCounted
## All art is the supplied transparent PNG. Rectangles omit the baked
## crate from the camp and the baked closed chest from an opened cache.
## The existing LootInk animation is then the only live reward sprite.
const Poi := preload("res://game/plains_poi.gd")
const ROOT := "res://assets/expansion/plains/"
const CAMP_PARTS := [Rect2(29,67,286,131),Rect2(29,198,25,84),
	Rect2(140,198,175,84),Rect2(54,265,86,17)]
const CACHE_PARTS := [Rect2(40,97,258,74),Rect2(40,171,86,71),
	Rect2(222,171,76,71),Rect2(126,233,96,9)]
static var _textures:Dictionary={}

static func _texture(kind:String)->Texture2D:
	if not _textures.has(kind):
		var path:=ROOT+kind+".png"
		_textures[kind]=load(path) as Texture2D if ResourceLoader.exists(path) else null
	var art:Texture2D=_textures[kind]
	if art==null or art.get_size()!=Poi.SPECS[kind].size: return null
	return art

static func _piece(v:CanvasItem,poi:Dictionary,art:Texture2D,source:Rect2,cam:float)->void:
	var rect:=Poi.destination(poi,source)
	rect.position.x-=cam
	# Match the room orientation without stretching or changing the
	# measured contacts. UVs reverse, not the physical footprint.
	var l:=source.end.x if poi.mirrored else source.position.x
	var r:=source.position.x if poi.mirrored else source.end.x
	var tex_size:=art.get_size()
	var uv:=PackedVector2Array([Vector2(l,source.position.y)/tex_size,Vector2(r,source.position.y)/tex_size,
		Vector2(r,source.end.y)/tex_size,Vector2(l,source.end.y)/tex_size])
	var points:=PackedVector2Array([rect.position,rect.position+Vector2(rect.size.x,0),rect.end,rect.position+Vector2(0,rect.size.y)])
	v.draw_polygon(points,PackedColorArray([Color(.95,.95,.93)]),uv,art)

## Returns true only for the viable closed-cache artwork that replaces the
## ordinary closed chest; if an image is unavailable, the ordinary chest
## still draws and is still accessible.
static func draw(v:CanvasItem,obj:Dictionary,cam:float,bounds:Rect2)->bool:
	if not obj.has("plains_poi"): return false
	var poi:Dictionary=obj.plains_poi
	var area:=Poi.bounds(poi)
	if area.end.x<cam+bounds.position.x-80.0 or area.position.x>cam+bounds.end.x+80.0: return false
	var art:=_texture(poi.kind)
	if art==null:return false
	match poi.kind:
		"abandoned_wagon":
			_piece(v,poi,art,Poi.SPECS[poi.kind].crop,cam)
		"ruined_camp":
			for part:Rect2 in CAMP_PARTS: _piece(v,poi,art,part,cam)
		"hidden_cache":
			if obj.state=="ready":
				_piece(v,poi,art,Poi.SPECS[poi.kind].crop,cam)
				return true
			for part:Rect2 in CACHE_PARTS: _piece(v,poi,art,part,cam)
	return false
