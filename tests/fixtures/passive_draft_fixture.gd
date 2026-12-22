extends RefCounted
## Existing test suites focus on shops/bosses/traversal, not the choice itself.
## Accept the first real offer through the running player's usual interface.
const Ink = preload("res://game/passive_draft_ink.gd")

static func on_arena(a) -> bool:
	if not a.passive_draft_active(): return false
	var options:Array[Dictionary]=a.model.passive_draft_options()
	if options.size()!=3: return false
	var btn:Rect2=Ink.place(a.hud_safe(),Ink.control(1))
	var event:=InputEventScreenTouch.new()
	event.index=12
	event.position=a.get_global_transform_with_canvas()*btn.get_center()
	event.pressed=true
	a._input(event)
	event.pressed=false
	a._input(event)
	# Test time advances explicitly for many of these suites. Finish the real
	# post-choice input lock before the next simulated press on the shop.
	a._process(Ink.SHOP_LOCK_SECONDS+.01)
	var active:Array[Dictionary]=a.model.active_passive_info()
	return a.overlay=="shop" and not active.is_empty() and active.back().id==options[0].id

static func on_model(r) -> bool:
	var options:Array[Dictionary]=r.passive_draft_options()
	return options.size()==3 and r.choose_passive(str(options[0].id))
