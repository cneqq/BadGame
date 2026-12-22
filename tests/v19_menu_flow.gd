extends SceneTree
# Real arena route, InputEventScreenTouch, redraws, explicit purchase CTAs.
const Run = preload("res://game/run_model.gd")
const Sheet = preload("res://game/menu_ink.gd")
var failures := PackedStringArray()
var checks := 0
var scene_draws := 0
var a
var probe_dir := ""

func _initialize() -> void: call_deferred("exercise")

func check(ok:bool,name:String) -> void:
	checks+=1
	if not ok:
		failures.append(name)
		push_error(name)

func tap(pos:Vector2) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=1
	event.position=a.get_global_transform_with_canvas()*pos
	event.pressed=true
	a._input(event)
	event.pressed=false
	a._input(event)

func key(code:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	a._input(event)

func paint(file:String) -> void:
	a.queue_redraw()
	await process_frame
	await process_frame
	if probe_dir!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var img:Image=root.get_texture().get_image()
		check(img!=null and not img.is_empty(),file+" viewport has image")
		if img!=null and not img.is_empty():
			check(img.save_png(probe_dir.path_join(file+".png"))==OK,"wrote "+file)

func gate() -> void:
	a.model.foes.clear()
	a.model.p=Vector2(a.model.gate_x(),Run.FLOOR)
	if a.model.stage==2: a.model.boss_defeated=true
	tap(a.GATE.get_center())

func exercise() -> void:
	a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.draw.connect(func(): scene_draws+=1)
	probe_dir=OS.get_environment("BADGAME_MENU_CAPTURES")
	if probe_dir!="": DirAccess.make_dir_recursive_absolute(probe_dir)
	var r=a.model
	a.begin(0)
	r.shop.add_gold(160)
	await paint("01-gear")
	var g:int=r.shop.gold
	tap(Vector2(134,213))
	check(r.shop.gold==g and r.shop.equipment.is_empty(),"Art tap does not accidentally spend")
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center())
	check(r.shop.gold==g-18 and r.shop.equipment==["edge"],"Gear purchase is not charged twice")
	tap(a.SHOP_TABS[1].get_center())
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center());tap(a.item_rect(1).get_center())
	check(r.shop.consumables==["health_potion","mana_potion"] and r.shop.stack_count(0)==2,"Two quick slots show two real stacks")
	var money:int=r.shop.gold
	tap(a.item_rect(2).get_center());tap(a.shop_slot_rect(0).get_center())
	check(r.shop.gold==money and r.shop.stack_count(0)==2,"Full bag rejects third potion; inventory is display-only in shop")
	await paint("02-shop")
	check(a.page_limit()==0,"No inactive pager on single consumable shelf")
	tap(a.GUIDEBACK.get_center());gate()
	tap(a.GUIDEBACK.get_center());gate()
	check(r.pending_stage==2,"Ice preparation route")
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center())
	check(r.shop.item_tier("edge")==2 and r.shop.gold==money-18,"Ice shop accepts exactly level II")
	tap(a.GUIDEBACK.get_center());gate()
	check(r.pending_stage==3,"Night preparation route")
	var quote:int=r.shop.upgrade_cost("edge")
	await paint("03-forge")
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center())
	check(r.shop.item_tier("edge")==3 and r.shop.gold==money-18-quote,"Night shop charges its tier III price once")
	tap(a.GUIDEBACK.get_center())
	r.points=3
	a.open_overlay("upgrade")
	await paint("04-skills")
	tap(Vector2(100,176))
	check(r.skill_ranks==[1,1] and r.points==3,"Reading an ability icon does not spend")
	tap(a.UPGRADE_CARDS[0].get_center())
	check(r.skill_ranks==[2,1] and r.points==2,"Explicit ability CTA spends a point")
	key(KEY_2)
	check(r.skill_ranks==[2,2] and r.points==1,"Keyboard equivalent spends same amount")
	tap(a.UPGRADE_BACK.get_center())
	check(a.overlay=="" and r.points==1,"Return to combat retains the last point")
	for h in range(3):
		r.start(h,123)
		r.points=9
		a.open_overlay("upgrade")
		await paint("05-hero-%d" % h)
		for j in range(6): tap(a.UPGRADE_CARDS[1].get_center())
		check(r.skill_ranks[1]==Run.MAX_SKILL_RANK and r.points==4,"Six ranks and disabled cap, hero %d"%h)
		for skill in Sheet.SKILLS[h]:
			check(skill!=null and skill.get_width()>0,"Hero skill icon has imported pixels")
		tap(a.UPGRADE_BACK.get_center())
	check(scene_draws>=5,"Real arena emitted menu draw calls")
	print("BADGAME v19 menu scene: %d checks; %d redraws; %s"%[checks,scene_draws,failures])
	quit(0 if failures.is_empty() else 1)
