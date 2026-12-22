extends SceneTree
# Raster coverage of the lower part of wood where it meets the soil, plus
# the unmodified normal menu and walking/climbing route.
const Ink:=preload("res://game/forest_slice_ink.gd")
const Route:=preload("res://game/forest_slice.gd")
const Wood:=preload("res://game/regional_wood.gd")
var bad:=0
var draws:=0

func _initialize() -> void: call_deferred("exercise")

func ck(ok: bool,msg:String) -> void:
	if not ok:
		bad+=1
		push_error(msg)

func check_foot(label:String, art:Texture2D, r:Rect2, cut:int, limit:float) -> void:
	var image:=art.get_image()
	var profiles:Dictionary={}
	var old_max:=-INF
	var new_max:=-INF
	var samples:=0
	var extra:=Ink.foot_extension(art,r,cut,limit)
	for x in range(image.get_width()):
		var end:=Ink.last_foot_pixel(image,x,cut)
		if end<0: continue
		var ground:=Ink.opaque_ground_y(r.position.x+(float(x)+.5)/image.get_width()*r.size.x,profiles)
		var prev:=r.position.y+(float(end)+.5)/image.get_height()*r.size.y
		var next:=prev+extra*(float(end)+.5-cut)/(image.get_height()-cut)
		old_max=maxf(old_max,ground-prev)
		new_max=maxf(new_max,ground-next)
		samples+=1
	ck(samples>=26,"%s: both feet / solid shoe must have sampled core pixels" % label)
	ck(new_max<=.15 and new_max<=old_max+.001,"%s: light must not leak between opaque wood and bank" % label)
	ck(extra<=limit,"%s: buried tail should stay small" % label)
	print(label,": opaque gap %.2f => %.2f px; lower tail +%.2f px; %d foot columns" % [old_max,new_max,extra,samples])

func hit(view,rect: Rect2,down:bool,number:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=number
	ev.position=view.get_global_transform_with_canvas()*rect.get_center()
	ev.pressed=down
	view._input(ev)

func tap(view,rect:Rect2) -> void:
	hit(view,rect,true)
	hit(view,rect,false)

func step(view,count:int) -> void:
	for i in range(count): view._physics_process(1.0/60.0)

func exercise() -> void:
	for rail in [Route.LEFT_LADDER,Route.TOWER_LADDER]:
		var sections:=maxi(1,roundi(rail.size.y/46.0))
		var r:=Wood.ladder_rect(rail,sections-1,sections)
		ck(is_equal_approx(r.end.y,Route.height(rail.get_center().x)),"art contact cannot change ladder gameplay footing")
		check_foot("ladder x %.0f"%rail.get_center().x,Ink.RUNGS["ladder_bottom"],r,Ink.LADDER_FOOT_CUT,Ink.LADDER_FOOT_LIMIT)
	for x in Route.SUPPORT_X:
		check_foot("brace x %.0f"%x,Ink.FOOT,Route.support_rect(x),Ink.POST_FOOT_CUT,Ink.POST_FOOT_LIMIT)

	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	view.set_physics_process(false)
	view.soundscape.set_muted(true)
	view.draw.connect(func(): draws+=1)
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	tap(view,view.SHOP_START)
	ck(view.model.state=="combat" and view.model.stage==0 and view.model.p==Vector2(130,421),"normal Plains entry")
	view.model.immunity=300
	var right:Rect2=view.layout.rect_for("right")
	hit(view,right,true,1)
	for i in range(125):
		if view.model.p.x>=569.0: break
		step(view,1)
	hit(view,right,false,1)
	ck(view.model.p.x>=569.0 and absf(view.model.p.y-view.model.floor_y_at(view.model.p.x))<.035,"player still walks onto sloping foot")
	tap(view,view.layout.rect_for("jump"))
	step(view,45)
	ck(view.model.p.y==Route.DECK.position.y and view.model.grounded,"real climb reaches original deck")
	for camera in [20.0,235.0,410.0]:
		view.cam=camera
		var prev:=draws
		view.queue_redraw()
		await process_frame
		await process_frame
		ck(draws>prev,"paint real arena after foreground/background filtering")
	tap(view,view.layout.rect_for("drop"))
	step(view,60)
	ck(view.model.grounded and view.model.p.y==Route.LEFT_LADDER.end.y,"normal contextual drop lands at original hill height")
	view.queue_free()
	await process_frame
	print("Forest footing: real menu, climb, drop and three camera passes; ",bad," failures.")
	quit(0 if bad==0 else 1)
