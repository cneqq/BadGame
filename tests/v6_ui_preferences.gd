extends SceneTree
const Run=preload("res://game/run_model.gd")
# Real input dispatch through the normal entry; headless CanvasItem draw, not device pixels.
const Prefs = preload("res://game/ui_prefs.gd")
var checks := 0
var failures := PackedStringArray()
var draws := 0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		push_error(label)

func touch(view,pos: Vector2, down: bool, id: int=0) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id
	event.position=view.get_global_transform_with_canvas()*(pos)
	event.pressed=down
	view._input(event)

func tap(view, r: Rect2, id: int=0) -> void:
	touch(view,r.get_center(),true,id)
	touch(view,r.get_center(),false,id)

func drag(view,p: Vector2,id: int) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=id
	event.position=view.get_global_transform_with_canvas()*(p)
	view._input(event)

func key(view,code) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	view._input(event)

func paint(view) -> void:
	view.queue_redraw()
	await process_frame
	await process_frame

func exercise() -> void:
	var view=load("res://game/arena.tscn").instantiate()
	# Keep this historical fixture on the original shop economy.
	view.model=Run.new()
	root.add_child(view)
	view.set_physics_process(false)
	view.draw.connect(func(): draws+=1)
	var id:=str(Time.get_ticks_usec())
	var opts_path:="user://ui_probe_"+id+".cfg"
	view.appearance.save_path=opts_path
	view.appearance.load_saved()
	var layout_path:="user://layout_probe_"+id+".cfg"
	view.layout.setup(view.CONTROLS,layout_path)
	view.layout.set_forbidden([Rect2(0,0,960,128)])
	var original: Rect2=view.layout.rect_for("left")
	check(view.appearance.control_preset==0,"Default style without prior settings")
	await paint(view)
	tap(view,view.home_art.action_rect(2))
	check(view.overlay=="guide","Updated guide from home still reachable")
	await paint(view)
	tap(view,view.GUIDEBACK)
	tap(view,view.home_art.action_rect(1))
	check(view.overlay=="settings","Main Settings touch target")
	var fresh=Prefs.new()
	fresh.save_path=opts_path
	fresh.control_preset=2
	check(fresh.save(),"Existing profile includes a legacy appearance value")
	view.appearance.load_saved()
	for former in [Vector2(183,212),Vector2(480,212),Vector2(777,212)]:
		touch(view,former,true)
		touch(view,former,false)
	check(view.overlay=="settings" and view.appearance.control_preset==2 and view.layout.rect_for("left")==original,"No hidden style controls remain at the former targets")
	tap(view,view.LAYOUT_MENU)
	check(view.overlay=="layout","Settings offers an explicit layout editor without style selection")
	var relocated:=Vector2(70,344)
	touch(view,original.get_center(),true,1)
	drag(view,relocated,1)
	touch(view,relocated,false,1)
	check(view.layout.rect_for("left").get_center().is_equal_approx(relocated),"Button drag still reaches new active hitbox")
	await paint(view)
	tap(view,view.LAYBACK)
	tap(view,view.AUDIO_MENU)
	check(view.overlay=="audio","Audio has dedicated settings screen")
	await paint(view)
	tap(view,view.AUDIO_OPTIONS[1])
	check(view.appearance.muted,"Mute action updates profile")
	var left: Vector2=view.MASTER_VOLUME.position+Vector2(view.MASTER_VOLUME.size.x*.25,25)
	var right: Vector2=view.MASTER_VOLUME.position+Vector2(view.MASTER_VOLUME.size.x*.58,25)
	touch(view,left,true,1);drag(view,right,1);touch(view,right,false,1)
	check(is_equal_approx(view.appearance.volume,.58),"Master volume uses drag between direct endpoints")
	fresh.load_saved()
	check(is_equal_approx(fresh.volume,.58) and fresh.muted and fresh.control_preset==2,"Audio preferences persist without erasing the legacy style value")
	if view.soundscape!=null:
		check(view.soundscape.muted and is_equal_approx(view.soundscape.volume,.58),"Master audio settings applied to player")
	tap(view,view.AUDIO_OPTIONS[0]);tap(view,view.GUIDEBACK)
	check(view.overlay=="settings" and not view.appearance.muted,"Unmute works and audio back returns to Settings")
	tap(view,view.GUIDEBACK)
	tap(view,view.home_art.action_rect(0));await paint(view)
	tap(view,view.HERO_PICK[0])
	check(view.model.state=="preparing","Main Play and hero selection still open prep")
	var r=view.model
	r.shop.add_gold(50)
	tap(view,view.item_rect(0))
	tap(view,view.SHOP_TABS[1]);tap(view,view.item_rect(0));tap(view,view.item_rect(1))
	check(r.shop.equipment==["edge"] and r.shop.consumables==["health_potion","mana_potion"],"Prep purchases populate separate groups")
	await paint(view)
	tap(view,view.GUIDEBACK)
	check(view.at(relocated)=="left" and view.at(view.equipment_rect(0).get_center())=="","Moved control hitbox and passive equipment isolation")
	check(view.at(view.slot_rect(0).get_center())=="slot_0" and view.at(view.slot_rect(1).get_center())=="slot_1","Two quick-slot touch hits")
	r.hp-=200.0
	r.mana-=100.0
	tap(view,view.equipment_rect(0))
	key(view,KEY_3)
	check(r.shop.consumables.size()==2,"Equipment and old third shortcut cannot consume a potion")
	tap(view,view.slot_rect(0))
	key(view,KEY_1)
	check(r.shop.consumables.is_empty() and r.shop.equipment==["edge"],"Touch and key consume only compacting potion bag")
	await paint(view)
	tap(view,view.HUD_ACTIONS.pause);await paint(view)
	tap(view,view.PLAY)
	check(view.overlay=="","Styled pause still resumes via Play")
	r.gain_xp(r.xp_target())
	key(view,KEY_U)
	check(r.skill_ranks==[2,2] and view.overlay=="","Old shortcut does nothing; both skills rank up automatically")
	r.state="lost"
	view._process(.34)
	await paint(view)
	tap(view,view.outcome_button_rect(2))
	check(r.state=="menu","Styled results exit returns home")
	tap(view,view.home_art.action_rect(1)); tap(view,view.LAYOUT_MENU)
	view.layout.setup(view.CONTROLS,layout_path)
	check(view.layout.rect_for("left").get_center().is_equal_approx(relocated),"Existing relocated controls reload unchanged")
	tap(view,view.LAYRESET)
	view.layout.setup(view.CONTROLS,layout_path)
	check(view.layout.rect_for("left")==original,"Reset returns to defaults and persists")
	check(draws>=9,"Main and secondary screens dispatched CanvasItem draw")
	# Let the Dummy mixer process pending voice stops before freeing players.
	view.soundscape.set_muted(true)
	Engine.max_fps=60
	await create_timer(.35).timeout
	view.queue_free()
	await process_frame
	await process_frame
	r = null
	print("BADGAME v6 UI: %d checks, %s" % [checks,failures])
	quit(0 if failures.is_empty() else 1)
