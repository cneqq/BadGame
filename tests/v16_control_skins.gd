extends SceneTree
# Skin assets and actual CanvasItem output; touch routing and model run normally.
const Skins=preload("res://game/control_skins.gd")
const Prefs=preload("res://game/ui_prefs.gd")
var checks:=0
var failures: Array[String]=[]
var draws:=0

func _initialize() -> void: call_deferred("probe")
func ck(b: bool,label: String) -> void:
	checks+=1
	if not b:
		failures.append(label)
		push_error(label)

func touch(view,pos: Vector2,pressed: bool,id: int=0) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=view.get_global_transform_with_canvas()*pos
	event.pressed=pressed
	view._input(event)

func tap(view,r: Rect2,id: int=0) -> void:
	touch(view,r.get_center(),true,id)
	touch(view,r.get_center(),false,id)

func paint(view) -> void:
	view.queue_redraw()
	await process_frame
	await process_frame

func verify_atlas() -> void:
	for hero in 2:
		var texture:=Skins.theme_for(hero)
		ck(texture.get_size()==Vector2(Skins.SIZE),"Import exact authored atlas dimensions")
		var im:=texture.get_image()
		for kind in Skins.FRAMES:
			for state in [Skins.IDLE,Skins.PRESSED] if kind!="skill" else [Skins.IDLE,Skins.PRESSED,Skins.COOLDOWN]:
				var normal:=Skins.region(kind,state,1)
				var outline:=Skins.region(kind,state,2)
				ck(normal.size==outline.size and Rect2(Vector2.ZERO,Vector2(Skins.SIZE)).encloses(normal) and Rect2(Vector2.ZERO,Vector2(Skins.SIZE)).encloses(outline),"Theme preset keeps identical logical button frame")
				var source:=Skins.FRAMES[kind] as Vector3i
				ck(normal.size==Vector2(source.y,source.z),"Padded expansion is not included in the exported region")
				var n:=im.get_region(Rect2i(normal))
				var o:=im.get_region(Rect2i(outline))
				var center:=Vector2i(normal.size*.5)
				ck(n.get_pixel(0,0).a<=.01 and n.get_pixelv(center).a>=.95,"Transparent sharp corners and a readable solid label plate")
				ck(n.get_data()!=o.get_data() and o.get_pixelv(center).a<n.get_pixelv(center).a,"Outline keeps styled edges but lowers opacity under label")
	ck(Skins.theme_for(0)!=Skins.theme_for(1),"Distinct hero-specific art resource")
	ck(Skins.tint(0,Skins.IDLE).a<Skins.tint(1,Skins.IDLE).a,"Light mode remains transparent")
	ck(Skins.state_for(false,0)==Skins.IDLE and Skins.state_for(true,0)==Skins.PRESSED and Skins.state_for(true,.1)==Skins.COOLDOWN,"Pressed and active cooldown have distinct visible states")

func probe() -> void:
	verify_atlas()
	root.size=Vector2i(960,540)
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.hero_unlocks.archer_unlocked=true
	a.draw.connect(func(): counted())
	a.appearance.save_path="user://skins_probe_%d.cfg" % OS.get_process_id()
	a.layout.setup(a.CONTROLS,"user://skins_layout_probe_%d.cfg" % OS.get_process_id())
	for hero in 2:
		a.menu()
		tap(a,a.home_art.action_rect(0))
		tap(a,a.HERO_PICK[hero])
		tap(a,a.GUIDEBACK)
		ck(a.model.hero==hero and a.model.state=="combat","Picked hero through unchanged route")
		for prep in 3:
			a.appearance.control_preset=prep
			ck(a.appearance.save(),"Old numeric appearance values still survive profile updates")
			var copy:=Prefs.new()
			copy.save_path=a.appearance.save_path
			copy.load_saved()
			ck(copy.control_preset==prep,"Preserved legacy appearance setting")
			for key in ["left","right","jump","fury","mark","attack"]:
				var r: Rect2=a.layout.rect_for(key)
				ck(a.at(r.get_center())==key and r==a.CONTROLS[key],"Themed pixels do not change gameplay hit target "+key)
			await paint(a)
		var focus_rect: Rect2=a.layout.rect_for("fury")
		var cost: float=a.model.mana_cost(0)
		var start: float=a.model.mana
		touch(a,focus_rect.get_center(),true,1)
		ck(a.held.get(1)=="fury" and a.model.cooldowns[0]>0.0 and is_equal_approx(a.model.mana,start-cost),"Normal skill tap spends exactly the existing cost and starts cooldown")
		await paint(a)
		touch(a,focus_rect.get_center(),false,1)
		tap(a,focus_rect)
		ck(is_equal_approx(a.model.mana,start-cost),"Cooldown tap never charges extra")
		a.model.cooldowns[0]=0.0
		a.model.archer_release=0.0
		a.model.mana=0.0
		tap(a,focus_rect)
		ck(a.model.mana_flash>0.0 and a.model.cooldowns[0]==0.0,"Not enough mana still rejected")
		await paint(a)
		tap(a,a.layout.rect_for("attack"))
		ck(a.model.hit_cd>0.0,"Attack texture remains regular attack")
		a.open_overlay("layout")
		var old: Rect2=a.layout.rect_for("drop")
		var moved_to:=Vector2(237,372)
		touch(a,old.get_center(),true,5)
		var drag:=InputEventScreenDrag.new()
		drag.index=5
		drag.position=a.get_global_transform_with_canvas()*moved_to
		a._input(drag)
		await paint(a)
		touch(a,moved_to,false,5)
		var moved: Rect2=a.layout.rect_for("drop")
		ck(moved.get_center().is_equal_approx(moved_to) and moved.size==old.size,"Editor can move unchanged button plate and hitbox")
		a.layout.reset_defaults()
		a.clear_overlay()
	ck(draws>=12,"Both hero themes rendered in idle, cooldown, lower mana, across legacy profiles and layout")
	a.menu()
	tap(a,a.home_art.action_rect(1))
	ck(a.overlay=="settings" and not a.home_art.visible,"Simplified settings panel opens from the unchanged fullscreen menu")
	await paint(a)
	a.soundscape.set_muted(true)
	Engine.max_fps=60
	await create_timer(.35).timeout
	a.queue_free()
	await process_frame
	await process_frame
	print("v16 combat control skins: %d checks, %d failures." %[checks,failures.size()])
	quit(1 if not failures.is_empty() else 0)

func counted() -> void: draws+=1
