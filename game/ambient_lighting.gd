extends RefCounted
## Low-resolution ambient mask, rebuilt only when its world coordinates change.
## Drawn between scenery and combat; health bars, telegraphs and controls stay readable.
const GRID := Vector2i(128,72)
const VIEW := Vector2(960,540)
const DARK := [0.025,0.65,0.54,0.32]
const MAX_VISIBLE := 12
var _mask: ImageTexture
var _soft_mask: CanvasTexture
var _glow: CanvasTexture
var _backgrounds := {}
var _pixels := PackedByteArray()
var _key := Vector4i(-1,-1,-1,-1)
var _last_update := -100.0
var _last_lift_bucket := -1

func reset() -> void:
	_key=Vector4i(-1,-1,-1,-1)
	_last_update=-100.0

static func darkness(stage: int) -> float:
	return float(DARK[clampi(stage,0,DARK.size()-1)])

static func contribution(offset: Vector2, radius: float) -> float:
	if radius <= 0.0: return 0.0
	var g := maxf(0.0,1.0-offset.length_squared()/(radius*radius))
	return g*g

static func visible_lights(sources: Array, camera: float, hero_point: Vector2, stage: int, lift: float=0.0) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	if stage > 0:
		selected.append({"x":hero_point.x,"y":hero_point.y-33.0,"radius":177.0,"color":Color("#b8c2ee"),"soft":true})
	for data in sources:
		var x := float(data.x)-camera
		var r := float(data.radius)
		if x+r>=0 and x-r<=VIEW.x and data.y+lift+r>=0 and data.y+lift-r<=VIEW.y:
			selected.append(data)
			if selected.size()>=MAX_VISIBLE: break
	return selected

func background_pixels(stage: int) -> PackedByteArray:
	if not _backgrounds.has(stage):
		var pixels := PackedByteArray()
		pixels.resize(GRID.x*GRID.y*4)
		var a := roundi(darkness(stage)*255.0)
		for i in range(0,pixels.size(),4):
			pixels[i]=13
			pixels[i+1]=20
			pixels[i+2]=36
			pixels[i+3]=a
		_backgrounds[stage]=pixels
	return _backgrounds[stage]

func rebuild(camera: float, sources: Array, stage: int, lift: float=0.0) -> void:
	_pixels=background_pixels(stage).duplicate()
	var shade := darkness(stage)*255.0
	var ratio := Vector2(GRID)/VIEW
	for lamp in sources:
		var cx: float = (float(lamp.x)-camera)*ratio.x
		var cy: float = (float(lamp.y)+lift)*ratio.y
		var rx: float = maxf(1.0,float(lamp.radius)*ratio.x)
		var ry: float = maxf(1.0,float(lamp.radius)*ratio.y)
		var inv_x := 1.0/(rx*rx)
		var inv_y := 1.0/(ry*ry)
		var left := clampi(floori(cx-rx),0,GRID.x)
		var top := clampi(floori(cy-ry),0,GRID.y)
		var right := clampi(ceili(cx+rx),0,GRID.x)
		var bottom := clampi(ceili(cy+ry),0,GRID.y)
		if left>=right or top>=bottom: continue
		# The horizontal distance is shared by every row of this lamp.
		var columns := PackedFloat64Array()
		columns.resize(right-left)
		for x in range(left,right):
			var dx := float(x)+.5-cx
			columns[x-left]=1.0-dx*dx*inv_x
		for y in range(top,bottom):
			var dy := float(y)+.5-cy
			var yy := dy*dy*inv_y
			var alpha_index := 4*(y*GRID.x+left)+3
			for column in columns:
				var reach := column-yy
				if reach>0.0:
					var target_alpha := roundi(shade*(1.0-.96*reach*reach))
					if target_alpha<_pixels[alpha_index]: _pixels[alpha_index]=target_alpha
				alpha_index+=4
	var buffer := Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_RGBA8,_pixels)
	if _mask==null:
		_mask=ImageTexture.create_from_image(buffer)
		_soft_mask=CanvasTexture.new()
		_soft_mask.diffuse_texture=_mask
		_soft_mask.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		_soft_mask.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	else:
		_mask.update(buffer)

func alpha_at(view_point: Vector2) -> float:
	var xy := Vector2i(view_point*Vector2(GRID)/VIEW)
	var index := clampi(xy.y,0,GRID.y-1)*GRID.x+clampi(xy.x,0,GRID.x-1)
	return _pixels[4*index+3]/255.0

func make_glow() -> ImageTexture:
	var size := 128
	var pixels := PackedByteArray()
	pixels.resize(size*size*4)
	for y in range(size):
		for x in range(size):
			var i := 4*(y*size+x)
			pixels[i]=255
			pixels[i+1]=255
			pixels[i+2]=255
			pixels[i+3]=roundi(255.0*contribution(Vector2(x,y)-Vector2(63.5,63.5),63.5))
	return ImageTexture.create_from_image(Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,pixels))

func paint(view: CanvasItem, config: Array, stage: int, camera: float, hero_point: Vector2, clock: float, lift: float=0.0) -> void:
	var lamps := visible_lights(config,camera,hero_point,stage,lift)
	# At night there is no full-screen blur or light-object allocation. Quantized
	# movement avoids rebuilding on static/paused frames and limits uploads.
	var key := Vector4i(stage,roundi(camera/5.0),roundi(hero_point.x/5.0),roundi(hero_point.y/5.0))
	if stage>0:
		var lb := roundi(lift/3.0)
		if _key.x!=stage or ((_key!=key or _last_lift_bucket!=lb) and clock-_last_update>=.024):
			_last_lift_bucket=lb
			_key=key
			_last_update=clock
			rebuild(camera,lamps,stage,lift)
		if _mask!=null: view.draw_texture_rect(_soft_mask,Rect2(Vector2.ZERO,VIEW),false)
	else:
		view.draw_rect(Rect2(Vector2.ZERO,VIEW),Color(.20,.20,.25,darkness(stage)))
	if _glow==null:
		_glow=CanvasTexture.new()
		_glow.diffuse_texture=make_glow()
		_glow.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	for lamp in lamps:
		var r := float(lamp.radius)
		var center := Vector2(float(lamp.x)-camera,float(lamp.y)+lift)
		var color: Color = lamp.color
		var soft: bool = lamp.get("soft",false)
		var flicker := 1.0 if soft else 1.0+.045*sin(clock*4.3+float(lamp.x)*.04)
		var strength := .075 if soft else (.23 if stage>0 else .19)
		view.draw_texture_rect(_glow,Rect2(center-Vector2(r,r),Vector2(r,r)*2.0),false,Color(color,strength*flicker))
