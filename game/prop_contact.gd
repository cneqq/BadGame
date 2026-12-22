extends RefCounted
## Props are authored against collision tops. The painted ice, rock and plank
## profiles are not rectangular, so the bottom of a sprite can otherwise sit
## one or two pixels over bare air. Seat only crates/crystals into those tops.
const Wood := preload("res://game/regional_wood.gd")
const DRESSING := ["prop_crates","prop_crystal","prop_ice_crystal","prop_ice_formation"]
const GROUND := ["grass","cave_tile","ice_floor","night_grass"]
const INSET := 1.65
const CAP_BIAS := [0.85,0.65,0.0,0.85]

var _bottom := {}
var _top := {}

func setup(textures: Dictionary) -> void:
	for key in DRESSING:
		var texture := textures.get(key) as Texture2D
		if texture: _bottom[key] = _base(texture.get_image())
	for key in ["rock","ice_rock"]+GROUND:
		var texture := textures.get(key) as Texture2D
		if texture: _top[key] = _profile(texture.get_image())
	for stage in range(GROUND.size()):
		var texture := Wood.for_stage(stage).get("scaffold_deck") as Texture2D
		if texture: _top["deck/%s"%stage] = _profile(texture.get_image())

static func _base(image: Image) -> float:
	var h := image.get_height()
	for y in range(h-1,-1,-1):
		# Ignore wisps of glow under a solid base. A central third of the width
		# is enough to account for a narrower foot without aligning to a fleck.
		var count := 0
		for x in range(image.get_width()/3,ceili(2.0*image.get_width()/3.0)):
			if image.get_pixel(x,y).a>=.74: count+=1
		if count>=3: return float(y+1)/h
	return 1.0

static func _profile(image: Image) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(image.get_width())
	for x in range(image.get_width()):
		for y in range(image.get_height()):
			if image.get_pixel(x,y).a>=.74:
				heights[x] = float(y)/image.get_height()
				break
	return heights

func _at(surface: String, x: float, width: float, h: float, repeats: bool) -> float:
	var profile: PackedFloat32Array = _top.get(surface,PackedFloat32Array())
	if profile.is_empty() or width<=0.0: return 0.0
	var u := fposmod(x,width)/width if repeats else clampf(x/width,0.0,1.0)
	return profile[mini(floori(profile.size()*u),profile.size()-1)]*h

func _paint_top(surface: String, visual: Rect2, x: float, reach: float, repeats: bool) -> float:
	# A plank corner or metal band is not the whole platform. A median over
	# three foot samples ignores a stray high edge and one deep tile seam.
	var local := x-visual.position.x
	var a := _at(surface,local-reach,visual.size.x,visual.size.y,repeats)
	var b := _at(surface,local,visual.size.x,visual.size.y,repeats)
	var c := _at(surface,local+reach,visual.size.x,visual.size.y,repeats)
	return visual.position.y + a+b+c-minf(a,minf(b,c))-maxf(a,maxf(b,c))

static func rock_rect(r: Rect2, ice: bool) -> Rect2:
	if ice: return r
	var lift := Vector2(0,r.size.y/32.0)
	return Rect2(r.position-lift,r.size+lift)

static func _on(top: Rect2, x: float, y: float) -> bool:
	return is_equal_approx(top.position.y,y) and x>=top.position.x and x<=top.end.x

func seat(rect: Rect2, id: String, anchor: Vector2, stage: int, floor_y: float, decks: Array, rocks: Array) -> Rect2:
	if id not in DRESSING or stage<0 or stage>=GROUND.size(): return rect
	var reach := minf(13.0,rect.size.x*.16)
	var plane := anchor.y
	var matched := is_equal_approx(anchor.y,floor_y)
	if matched:
		var size := Vector2(256,120) if stage==2 else Vector2(64,32)
		plane = _paint_top(GROUND[stage],Rect2(Vector2(0,floor_y),size),anchor.x,reach,true)+float(CAP_BIAS[stage])
	else:
		for deck in decks:
			if not _on(deck,anchor.x,anchor.y): continue
			var width: float=deck.size.x/Wood.deck_sections(stage,deck.size.x)
			plane=_paint_top("deck/%s"%stage,Rect2(deck.position,Vector2(width,Wood.deck_height(stage))),anchor.x,reach,true)
			matched=true
			break
		if not matched:
			for rock in rocks:
				if not _on(rock,anchor.x,anchor.y): continue
				var ice := stage==2
				plane=_paint_top("ice_rock" if ice else "rock",rock_rect(rock,ice),anchor.x,reach,false)
				matched=true
				break
	# Don't teleport deliberately suspended decor to another elevation.
	if not matched: return rect
	var base:float = _bottom.get(id,1.0)
	return Rect2(Vector2(rect.position.x,plane+INSET-base*rect.size.y),rect.size)
