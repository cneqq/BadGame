extends SceneTree
# Keyboard/mouse emulation is not needed: this goes through real screen touch dispatch.
const Ink=preload("res://game/hud_ink.gd")
var checks:=0
var failures:=PackedStringArray()
var frames:=0

func _initialize()->void: call_deferred("_exercise")

func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures.append(msg)
		push_error(msg)

func tap(a,r:Rect2)->void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=a.get_global_transform_with_canvas()*r.get_center()
	e.pressed=true
	a._input(e)
	e.pressed=false
	a._input(e)

func paint(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func test_art()->void:
	var jump:=Ink.action_glyph("jump",0)
	var down:=Ink.action_glyph("drop",0)
	var climb:=Ink.action_glyph("jump",0,true)
	ck(jump.resource_path.ends_with("traverse_jump.svg") and down.resource_path.ends_with("traverse_down.svg"),"Traversal uses the new boot and down-arrow glyphs")
	ck(climb.resource_path.ends_with("g_climb.png"),"Ladder approach is a distinct, preserved glyph")
	for tex in [jump,down,climb]:
		var image:Image=tex.get_image()
		image.resize(24,24,Image.INTERPOLATE_LANCZOS)
		var count:=0
		for x in 24:
			for y in 24:
				if image.get_pixel(x,y).a>.60: count+=1
		ck(count>=42 and image.get_pixel(0,0).a<.2,"Travelling glyph remains present and transparent-edged at 24px")

func _exercise()->void:
	test_art()
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func(): frames+=1)
	var m=a.model
	await process_frame
	for window in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=window
		await process_frame
		await process_frame
		var view:=root.get_visible_rect()
		var safe:=view if window.x==1280 else view.grow_individual(-145,-15,-13,-9)
		a.layout_view(view,safe)
		a.menu()
		tap(a,a.home_art.action_rect(0))
		tap(a,a.HERO_PICK[0])
		ck(m.state=="preparing","Fullscreen play/hero selection still opens shop")
		tap(a,a.SHOP_START)
		ck(m.state=="combat","Shop start returns to HUD")
		var jump:Rect2=a.hud_control_rect("jump")
		var drop:Rect2=a.hud_control_rect("drop")
		ck(a.at(jump.get_center())=="jump" and a.at(drop.get_center())=="","Jump remains actionable and unsupported drop hidden")
		await paint(a)
		tap(a,jump)
		ck(not m.grounded and m.v.y<0.0,"Jump boot still launches the real hero")
		m.stage=1
		m.enter_stage()
		m.foes.clear()
		var deck_ok:=false
		for deck in m.scaffolds():
			m.p=Vector2(deck.get_center().x,deck.position.y)
			m.grounded=true
			if m.can_drop():
				deck_ok=true
				break
		ck(deck_ok and a.at(drop.get_center())=="drop","Drop control becomes active at a one-way platform")
		await paint(a)
		tap(a,drop)
		ck(m.dropping_through and not m.grounded and m.v.y>0.0,"Down glyph still drops the player through the original platform")
		m.enter_stage()
		var rail:Rect2=m.ladders()[0]
		m.p=Vector2(rail.get_center().x,rail.end.y)
		m.grounded=true
		ck(m.ascent_candidate()!=null,"Real ladder brings up the climb variant")
		await paint(a)
		tap(a,jump)
		ck(m.climbing and m.ascent_rail==rail,"Shared control still climbs from the foot of the ladder")
	ck(frames>=12,"Real CanvasItem drew both sizes in free, platform and ladder contexts")
	a.queue_free()
	await process_frame
	print("v25 traversal HUD: %d checks, %d failures." %[checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
