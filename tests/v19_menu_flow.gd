extends SceneTree
# Real arena route, InputEventScreenTouch, redraws, explicit purchase CTAs.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run = preload("res://game/run_model.gd")
const Ink = preload("res://game/hud_ink.gd")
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
	if a.model.stage in [1,2]:
		a.model.harm(a.model.foes.back(),10000.0)
		a.model.advance(1.0/60.0,0.0,false)
	a.model.p=Vector2(a.model.gate_x(),Run.FLOOR)
	tap(a.GATE.get_center())
	check(PassiveFixture.on_arena(a),"Portal choice opens the upcoming shop")

func exercise() -> void:
	a=load("res://game/arena.tscn").instantiate()
	# Keep this historical fixture on the original shop economy.
	a.model=Run.new()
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
	money=r.shop.gold
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center())
	check(r.shop.item_tier("edge")==2 and r.shop.gold==money-18,"Ice shop accepts exactly level II")
	tap(a.GUIDEBACK.get_center());gate()
	check(r.pending_stage==3,"Night preparation route")
	money=r.shop.gold
	var quote:int=r.shop.upgrade_cost("edge")
	await paint("03-forge")
	tap(a.item_rect(0).get_center());tap(a.item_rect(0).get_center())
	check(r.shop.item_tier("edge")==3 and r.shop.gold==money-quote,"Night shop charges its tier III price once")
	tap(a.GUIDEBACK.get_center())
	var anticipated_rank:=mini(r.skill_ranks[0]+1,Run.MAX_SKILL_RANK)
	r.gain_xp(r.xp_target())
	await paint("04-automatic-rank")
	tap(Vector2(915,87))
	key(KEY_U)
	check(r.skill_ranks==[anticipated_rank,anticipated_rank] and a.overlay=="","Both skills rank up without any purchase, click, or menu")
	for h in range(3):
		r.start(h,123)
		r.gain_xp(1444)
		await paint("05-hero-%d" % h)
		check(r.skill_ranks==[Run.MAX_SKILL_RANK,Run.MAX_SKILL_RANK],"Six ranks, automatically, hero %d"%h)
		for index in 2:
			var skill:=Ink.skill_icon(h,index)
			check(skill!=null and skill.get_width()>0,"Hero skill icon has imported pixels")
	check(scene_draws>=5,"Real arena emitted menu draw calls")
	print("BADGAME v19 menu scene: %d checks; %d redraws; %s"%[checks,scene_draws,failures])
	quit(0 if failures.is_empty() else 1)
