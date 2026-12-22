extends SceneTree
# Real Godot arena route: Play/hero/shop/combat -> cleared gate -> passive card
# -> existing preparation -> next stage. Expedite battles by defeating actual actors.
const Ink = preload("res://game/passive_draft_ink.gd")
const Run = preload("res://game/run_model.gd")
var failures := PackedStringArray()
var checks := 0
var redraws := 0
var a

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures.append(what)
		push_error(what)

func input_point(where:Vector2) -> Vector2:
	return a.get_global_transform_with_canvas()*where

func touch(point:Vector2,down:bool,id:=1,canceled:=false) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=id
	ev.position=input_point(point)
	ev.pressed=down
	ev.canceled=canceled
	a._input(ev)

func tap(point:Vector2,id:=1) -> void:
	touch(point,true,id)
	touch(point,false,id)

func drag(point:Vector2,id:=1) -> void:
	var ev:=InputEventScreenDrag.new()
	ev.index=id
	ev.position=input_point(point)
	a._input(ev)

func key(code:Key,echo:=false) -> void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	ev.echo=echo
	a._input(ev)

func wait_for_draw() -> void:
	a.queue_redraw()
	await process_frame
	await process_frame

func control(id:int) -> Vector2:
	return Ink.place(a.hud_safe(),Ink.control(id)).get_center()

func options(r) -> Array:
	var result:Array=[]
	for row in r.passive_draft_options(): result.append(row.id)
	return result

func active(r) -> Array:
	var result:Array=[]
	for row in r.active_passive_info(): result.append(row.id)
	return result

func defeat_enemies(r) -> void:
	for e in r.foes.duplicate(): r.harm(e,e.max_hp*8.0)
	a._physics_process(1.0/60)

func exercise() -> void:
	a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	a.draw.connect(func(): redraws+=1)
	a.hero_unlocks.save_path="user://v26_passive_ui_%d.cfg"%OS.get_process_id()
	a.hero_unlocks.load_saved()
	var r=a.model
	a.begin(0)
	ck(a.overlay=="shop" and not r.has_passive_draft(),"Initial preparation is still the ordinary shop")
	tap(a.SHOP_START.get_center())
	ck(r.state=="combat" and r.stage==0 and active(r).is_empty(),"First stage starts with no free passive")
	r.p=Vector2(130,Run.FLOOR)
	key(KEY_F)
	ck(r.state=="combat" and not r.has_passive_draft(),"A distant portal never rolls a passive menu")
	defeat_enemies(r)
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	touch(a.hud_action_rect("gate").get_center(),true,4)
	touch(control(1),false,4)
	ck(r.state=="preparing" and r.pending_stage==1 and a.overlay=="passive_draft","Touch on portal opens passive draft, release cannot choose")
	var one:=options(r)
	ck(one.size()==3 and one[0]!=one[1] and one[0]!=one[2] and one[1]!=one[2] and active(r).is_empty(),"Portal offers three distinct, still-unselected passives")
	ck(not r.begin_prepared_stage() and not r.buy("health_potion"),"Direct shop and combat calls cannot bypass required choice")
	await wait_for_draw()
	tap(control(Ink.PAUSE))
	ck(a.shop_exit_confirm and options(r)==one,"Pause opens a leave menu without rolling new options")
	await wait_for_draw()
	tap(control(1))
	ck(active(r).is_empty() and a.shop_exit_confirm,"Exit prompt blocks cards underneath")
	key(KEY_ESCAPE)
	ck(not a.shop_exit_confirm and options(r)==one,"Cancel pause shows the exact same options")
	a.open_shop()
	ck(a.overlay=="passive_draft" and options(r)==one,"Repeat opening cannot skip or reroll a draft")
	touch(control(1),true,1)
	touch(control(2),true,2)
	touch(control(2),false,2)
	drag(Vector2(400,110),1)
	touch(control(1),false,1)
	ck(active(r).is_empty(),"Multiple fingers and dragging off do not spend a choice")
	touch(control(1),true,1)
	touch(control(1),false,1,true)
	ck(active(r).is_empty(),"An Android cancelled touch chooses nothing")
	touch(control(1),true,1)
	a.layout_view(Rect2(0,0,1240,612),Rect2(184,52,865,491))
	touch(control(1),false,1)
	var safe:Rect2=a.hud_safe()
	ck(active(r).is_empty() and safe.encloses(Ink.place(safe,Ink.control(1))) and safe.encloses(Ink.place(safe,Ink.control(3))),"Resize clears stale presses and all cards respect safe insets")
	var gold:int=r.shop.gold
	touch(control(1),true,1)
	ck(active(r).is_empty(),"Draft choice waits until release")
	touch(control(1),false,1)
	ck(a.overlay=="shop" and r.pending_stage==1 and active(r)==[one[0]],"Exactly one passive is taken and existing cave shop opens")
	tap(a.item_rect(1).get_center(),3)
	key(KEY_ENTER)
	ck(r.shop.gold==gold and r.state=="preparing","Quick follow-up contact cannot leak to buy or start")
	a._process(.17)
	tap(a.SHOP_TABS[1].get_center())
	tap(a.item_rect(0).get_center())
	ck(r.shop.gold<gold and r.shop.consumables==["health_potion"],"Existing shop accepts a later normal purchase")
	key(KEY_ENTER)
	ck(r.state=="combat" and r.stage==1 and active(r)==[one[0]],"First choice is active in the actual next location")
	defeat_enemies(r)
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	key(KEY_F)
	var two:=options(r)
	ck(a.overlay=="passive_draft" and two.size()==3 and not two.has(one[0]),"Second portal excludes the owned passive")
	key(KEY_2)
	ck(active(r).size()==1 and a.passive_draft.focus==1,"Keyboard 2 selects the middle card without spending")
	key(KEY_ENTER,true)
	ck(active(r).size()==1,"Held keyboard echo cannot pick a passive")
	key(KEY_ENTER)
	ck(active(r)==[one[0],two[1]] and a.overlay=="shop","Enter confirms the focused card and opens ice shop")
	a._process(.17)
	key(KEY_ENTER)
	ck(r.stage==2,"Ice stage starts through unchanged preparation")
	defeat_enemies(r)
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	key(KEY_F)
	var three:=options(r)
	ck(a.overlay=="passive_draft" and three.size()==3 and not three.has(one[0]) and not three.has(two[1]),"Third portal has three unowned passives")
	tap(control(3))
	a._process(.17)
	key(KEY_ENTER)
	ck(r.stage==3 and active(r)==[one[0],two[1],three[2]],"All three choices persist to night stage")
	defeat_enemies(r)
	a._process(.35)
	ck(r.state=="won" and options(r).is_empty() and not a.passive_draft_active(),"Last boss produces victory, not a fourth draft")
	tap(a.outcome_button_rect(2).get_center())
	a.begin(0)
	a.start_prepared()
	defeat_enemies(r)
	r.p=Vector2(r.gate_x(),Run.FLOOR)
	key(KEY_F)
	tap(control(Ink.PAUSE))
	tap(control(Ink.EXIT))
	ck(r.state=="menu" and a.overlay=="","Pause confirmation can abandon a pending draft to main menu")
	ck(redraws>=2,"New screen and modal went through real arena draw callbacks")
	var save:String=a.hero_unlocks.save_path
	if FileAccess.file_exists(save): DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	a.soundscape.set_muted(true)
	await create_timer(.30).timeout
	a.queue_free()
	await process_frame
	await process_frame
	print("BADGAME v26 passive draft scene: %d checks, %d draw calls, %s" % [checks,redraws,failures])
	quit(0 if failures.is_empty() else 1)
