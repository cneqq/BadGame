extends SceneTree
# Test the engine's expanded Window mode AND the real Arena at several
# landscape aspects. Positions sent to _input are Viewport-local events.
const HOME=preload("res://game/illustrated_home.gd")
const PHYSICALS := [
	Vector2i(2048,931),  # user's phone
	Vector2i(1920,1080), # 16:9
	Vector2i(2560,1080), # ultrawide
	Vector2i(1440,1080), # 4:3 tablet
	Vector2i(1280,800),  # 16:10 tablet
]
const PAINTED_LABELS := [Vector2(934,342),Vector2(933,455),Vector2(933,555)]
var total:=0
var failures: Array[String]=[]

func _initialize() -> void: call_deferred("probe")

func ck(value: bool,reason: String) -> void:
	total+=1
	if not value:
		failures.append(reason)
		push_error(reason)

func screen_point(a,p: Vector2) -> Vector2:
	return a.get_global_transform_with_canvas()*p

func touch(a,p: Vector2,pushed: bool,which: int=0) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=which
	event.position=screen_point(a,p)
	event.pressed=pushed
	a._input(event)

func tap(a,p: Vector2,id: int=0) -> void:
	touch(a,p,true,id)
	touch(a,p,false,id)

func tap_physical(a,p: Vector2) -> void:
	for pressed in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0
		e.position=root.get_final_transform()*screen_point(a,p)
		e.pressed=pressed
		root.push_input(e,false)

func probe() -> void:
	ck(root.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"Preserve canvas_items resolution-independent rendering")
	ck(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND,"Actual Window setting removes system letterboxing")
	ck(root.content_scale_size==Vector2i(960,540),"Unchanged combat design dimensions")
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	var home=a.home_art
	await process_frame
	# On headless platforms native window constraints sometimes differ.
	# get_visible_rect() and screen_transform still come from the engine,
	# not an assumed 960x540 aspect or raw phone pixel coordinates.
	for requested in PHYSICALS:
		var note:=str(requested)
		root.size=requested
		await process_frame
		await process_frame
		var vr:=root.get_visible_rect()
		var physical:=root.size
		var visible_physical: Rect2=root.get_screen_transform()*vr
		var transform_scale: Vector2=root.get_screen_transform().get_scale()
		ck(physical==requested,"Physical window fixture: "+note)
		ck((visible_physical.size-Vector2(physical)).abs().length()<=2.5,"Window fills device dimensions, no outer letterbox: "+note)
		ck(absf(transform_scale.x-transform_scale.y)<.007,"Logical pixels remain square: "+note)
		ck(home.area.size.is_equal_approx(vr.size),"Home follows Window's real viewport: "+note)
		ck((screen_point(a,Vector2(480,270))-vr.get_center()).length()<.02,"Combat/HUD 960x540 coordinate center holds: "+note)
		var art:=Rect2(screen_point(a,home.painting.position),home.painting.size)
		var paint_phys: Rect2=root.get_screen_transform()*art
		ck(vr.grow(.02).encloses(art),"Entire art and all controls fit; no crop: "+note)
		ck(absf(home.painting.size.aspect()-HOME.SOURCE.aspect())<.0001,"Painting kept at exact native aspect: "+note)
		ck(home.edge.visible==((vr.size-home.painting.size).length()>.0001),"Custom paint only for actual outside edges: "+note)
		if requested==PHYSICALS[0]:
			ck((paint_phys.size-Vector2(physical)).abs().length()<=2.5,"Phone screenshot ratio is edge-to-edge image match")
		else:
			ck(home.edge.visible,"Other aspect ratios have a matching illustrated edge fill: "+note)
		ck(home.plate.position==Vector2.ZERO and (home.holder.scale*Vector2(home.Geometry.SIZE)).is_equal_approx(home.painting.size),"Visual layer uses same fitted transform: "+note)
		for i in HOME.ROUTES.size():
			var p: Vector2=home.source_point(PAINTED_LABELS[i])
			ck(home.action_rect(i).has_point(p) and home.hit(p)==i,"Button label and hitbox share the same transform: "+note)
			tap_physical(a,p)
			ck(a.overlay==HOME.ROUTES[i] and not home.visible,"Real route from expanded menu: "+note+HOME.ROUTES[i])
			ck(a.gutter.visible,"Centered gameplay/modal gutter, no old painted menu behind it: "+note)
			tap(a,a.GUIDEBACK.get_center())
			ck(a.overlay=="" and home.visible,"Modal back uses old centered coordinates: "+note)
		# A touch on edge fill cannot hit any action, even if the image's
		# reflective rule places scenery directly under the finger.
		var corner: Vector2=home.area.position+Vector2(1,1)
		tap(a,corner)
		ck(a.overlay=="","Only visible painted labels can trigger a route: "+note)
	# Exercise a real resize while pointer is down, and a synthetic notch
	# in physical coordinates before calling the same viewport layout method.
	var p: Vector2=home.source_point(PAINTED_LABELS[0])
	touch(a,p,true)
	ck(home.press_row==0,"Valid touch is held before resize")
	root.size=Vector2i(1810,850)
	await process_frame
	await process_frame
	touch(a,home.source_point(PAINTED_LABELS[0]),false)
	ck(a.overlay=="" and home.press_row==-1,"Resize cancels stale pointer")
	var view:=root.get_visible_rect()
	var safe:=view.grow_individual(-33,-18,-9,-18)
	a.layout_view(view,safe)
	ck(home.safe.size.is_equal_approx(safe.size),"Safe rectangle follows Android notch/corner layout")
	ck(home.hit(home.area.position+Vector2(5,5))==-1,"Unsafe substrate cannot activate")
	tap(a,home.source_point(PAINTED_LABELS[0]))
	tap(a,a.HERO_PICK[0].get_center())
	tap(a,a.GUIDEBACK.get_center())
	ck(a.model.state=="combat" and not home.visible,"Real Play→Hero→Shop→Combat unchanged after viewport adaptation")
	var right: Vector2=a.layout.rect_for("right").get_center()
	touch(a,right,true,8)
	ck(a.held.get(8)=="right","Gameplay touch hitbox follows same existing 960x540 layout")
	touch(a,right,false,8)
	tap(a,a.hud_action_rect("pause").get_center())
	ck(a.overlay=="pause","Pause works in widened viewport")
	tap(a,a.PLAY.get_center())
	ck(a.overlay=="","Resume preserves gameplay ordering")
	a.soundscape.set_muted(true)
	Engine.max_fps=60
	await create_timer(.35).timeout
	a.queue_free()
	await process_frame
	await process_frame
	print("v15 window/menu: %d checks, %d failures." %[total,failures.size()])
	quit(1 if not failures.is_empty() else 0)
