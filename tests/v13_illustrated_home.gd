extends SceneTree
# Exercise real arena input handlers and canvas draw signals. No real device required.
const Home=preload("res://game/illustrated_home.gd")
const Geom=preload("res://game/home_layer_geometry.gd")
var errors: Array[String]=[]
var paints:=0
var checks:=0

func _initialize() -> void: call_deferred("probe")
func ck(b: bool,s: String) -> void:
	checks+=1
	if not b: errors.append(s); push_error(s)

func touch(view,id: int,p: Vector2,down: bool,cancel: bool=false) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=id; e.position=view.get_global_transform_with_canvas()*(p); e.pressed=down; e.canceled=cancel
	view._input(e)

func drag(view,id: int,p: Vector2) -> void:
	var e:=InputEventScreenDrag.new()
	e.index=id; e.position=view.get_global_transform_with_canvas()*(p); view._input(e)

func key(view,code: int,shift: bool=false) -> void:
	var e:=InputEventKey.new()
	e.keycode=code; e.pressed=true; e.shift_pressed=shift; view._input(e)

func click(view,p: Vector2,down: bool) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT; e.position=view.get_global_transform_with_canvas()*(p); e.pressed=down
	view._input(e)

func probe() -> void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	var h=a.home_art
	a.draw.connect(func():paintcount())
	await process_frame
	await process_frame
	ck(h.visible and a.in_illustrated_home(),"Initial painted home")
	ck(h.plate!=null and h.plate.texture.get_size()==Vector2(Geom.SIZE),"Final illustration is imported at expected size")
	ck(h.layers.size()==4 and Geom.LAYERS.size()==4,"Only two characters, local flame, and local heat; no video")
	for i in h.layers.size():
		var piece: Sprite2D=h.layers[i]
		var row: Array=Geom.LAYERS[i]
		var material: ShaderMaterial=piece.material
		var px: Rect2=Rect2(piece.position, piece.texture.get_size())
		ck(Rect2(Vector2.ZERO,Vector2(Geom.SIZE)).encloses(px),"Effect bounded by original painting: "+str(row[0]))
		if row[0] in ["heat","flame"]:
			var native:=px.end*Home.SOURCE/Vector2(Geom.SIZE)
			ck(native.x<263.0 and native.y<423.0,"Light and shimmer are strictly local to left torch")
		ck(material.get_shader_parameter("layer_kind")==row[2],"Correct distinct effect recipe: "+str(row[0]))
		ck(piece.texture.get_size().x<Geom.SIZE.x*.5 and piece.texture.get_size().y<Geom.SIZE.y,"Compact ROI, not full-frame animation: "+str(i))
		ck(piece.position.is_equal_approx(Vector2(row[1])),"Crops anchored to exact plate coordinates: "+str(i))
		ck(piece.material and piece.material.shader!=null,"Menu shader on art layer "+str(i))
		if row[0]!="heat":
			var pixels: Image=piece.texture.get_image()
			var semis:=0
			var unmultiplied:=0
			for y in range(0,pixels.get_height(),3):
				for x in range(0,pixels.get_width(),3):
					var c:=pixels.get_pixel(x,y)
					if c.a<=0.01 or c.a>=0.97: continue
					semis+=1
					if maxf(c.r,maxf(c.g,c.b))>c.a+.005: unmultiplied+=1
			ck(semis>=5 and unmultiplied==0,"GPU bilinear interpolation sees premultiplied edge color: "+str(row[0]))

	h.phase(0.0)
	if not h.plate:
		quit(1);return
	var positions: Array[Vector2]=[]
	for piece in h.layers: positions.append(piece.global_position)
	var pos: Vector2=h.plate.global_position
	h.advance(1.0)
	ck(is_equal_approx(h.elapsed,1.0) and h.plate.global_position.is_equal_approx(pos) and h.plate.material==null,"Only foreground uniforms move, static painting transform unchanged")
	for i in h.layers.size():
		var m=h.layers[i].material
		ck(is_equal_approx(m.get_shader_parameter("phase"),TAU*.25) and h.layers[i].global_position.is_equal_approx(positions[i]),"Motion runs inside the anchored layer shader")
	h.advance(3.0)
	ck(is_zero_approx(h.elapsed),"Seamless four-second loop")
	for size in [Vector2(960,540),Vector2(1600,720),Vector2(1280,800),Vector2(1920,1080),Vector2(2400,1080)]:
		var r:=Home.fitted(size)
		ck(r.position.x>=-.01 and r.position.y>=-.01 and r.end.x<=size.x+.01 and r.end.y<=size.y+.01,"Art fully visible: "+str(size))
		ck(absf(r.size.aspect()-Home.SOURCE.aspect())<.0001,"No stretching: "+str(size))
	var centers: Array[Vector2]=[]
	for p in [Vector2(934,342),Vector2(933,455),Vector2(933,555)]:
		centers.append(h.source_point(p))
	for i in 3:
		ck(h.hit(centers[i])==i,"Baked label is inside its own action: "+str(i))
	# Wide gaps at the sides, letterbox and painted character must not navigate.
	for pt in [Vector2(30,26),Vector2(20,532),h.source_point(Vector2(400,430)),h.source_point(Vector2(1460,330))]:
		touch(a,3,pt,true);touch(a,3,pt,false)
		ck(a.overlay=="","Artwork in a non-button area is inert")
	touch(a,2,centers[0],true)
	ck(h.press_inside and a.overlay=="","Press can be seen before release")
	touch(a,5,centers[1],true);touch(a,5,centers[1],false)
	ck(h.press_row==0 and a.overlay=="","Second finger does not steal first press")
	drag(a,2,centers[2])
	ck(not h.press_inside,"Feedback follows the original contact")
	touch(a,2,centers[2],false)
	ck(a.overlay=="","Release on a different row does not navigate")
	touch(a,7,centers[0],true);touch(a,7,centers[0],false,true)
	ck(a.overlay=="" and h.press_row==-1,"System-cancelled touch cannot launch")
	for i in 3:
		touch(a,2,centers[i],true);touch(a,2,centers[i],false)
		ck(a.overlay==Home.ROUTES[i] and not h.visible,"Tap opens "+Home.ROUTES[i]+" without ghost menu")
		var t: float=h.elapsed
		a._process(.5)
		ck(is_equal_approx(h.elapsed,t),"Idle and sparks are stopped in "+Home.ROUTES[i])
		a.back()
		ck(a.overlay=="" and h.visible,"Back from "+Home.ROUTES[i]+" returns directly to menu")
	# Same transitions for desktop: mouse, keyboard with wrapping.
	click(a,centers[2],true);click(a,centers[2],false)
	ck(a.overlay=="guide" and not h.visible,"Mouse click uses the same visible area")
	key(a,KEY_ESCAPE);key(a,KEY_DOWN)
	ck(h.focal==0,"Keyboard selection wraps")
	key(a,KEY_TAB)
	key(a,KEY_ENTER)
	ck(a.overlay=="settings" and not h.visible,"Enter activates highlighted item")
	key(a,KEY_ESCAPE);key(a,KEY_TAB,true);key(a,KEY_SPACE)
	ck(a.overlay=="heroes" and not h.visible,"Shift-Tab and Space activate Play")
	touch(a,0,a.HERO_PICK[0].get_center(),true);touch(a,0,a.HERO_PICK[0].get_center(),false)
	ck(a.model.state=="preparing" and not h.visible,"Hero selection goes to real shop")
	touch(a,0,a.GUIDEBACK.get_center(),true);touch(a,0,a.GUIDEBACK.get_center(),false)
	ck(a.model.state=="combat" and not h.visible,"Original run starts; no menu art or ambient loop")
	ck(paints>0,"CanvasItem draw callback ran")
	a.menu()
	await process_frame; await process_frame
	ck(h.visible and h.focal==0,"Returning to title resets default choice")
	a.soundscape.set_muted(true)
	Engine.max_fps=60
	await create_timer(.35).timeout
	a.queue_free()
	await process_frame
	await process_frame
	print("v14 illustrated home: %d checks, %d failures." %[checks,errors.size()])
	quit(1 if not errors.is_empty() else 0)

func paintcount() -> void: paints+=1
