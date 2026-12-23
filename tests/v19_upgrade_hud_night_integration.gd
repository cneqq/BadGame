extends SceneTree
const Run=preload("res://game/run_model.gd")
# Integrated touch flow: menu -> tier purchases -> HUD talents -> final boss.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const STEP := 1.0/60.0
var checks := 0
var errors := PackedStringArray()

func _initialize() -> void: call_deferred("_exercise")

func ck(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors.append(message)
		push_error(message)

func tap(a, r: Rect2, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = a.get_global_transform_with_canvas()*r.get_center()
	event.pressed = true
	a._input(event)
	event.pressed = false
	a._input(event)

func stage_shop(a, which: int) -> void:
	# Leave the actual gate path intact; fixture the preceding area's clearance.
	var r = a.model
	r.stage = which-1
	r.enter_stage()
	r.harm(r.foes.back(),10000.0)
	r.advance(STEP,0.0,false)
	r.p=Vector2(r.gate_x(),r.FLOOR)
	tap(a,a.GATE)
	ck(PassiveFixture.on_arena(a),"Portal choice opens the intended prep shop")
	ck(r.state=="preparing" and r.pending_stage==which and a.overlay=="shop","Real gate opens the intended prep shop")

func _exercise() -> void:
	var a = load("res://game/arena.tscn").instantiate()
	# This historical fixture asserts the original shop prices and restrictions.
	a.model=Run.new()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	await process_frame
	ck(a.font.get_font_name()=="Manrope" and a.title_font.get_font_name()=="Manrope","Both regular/bold are the installed Cyrillic font")
	for c in "Враги Мясник Умения Ёё":
		ck(a.font.has_char(c.unicode_at(0)),"Font covers Russian glyphs")
	var r = a.model
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[0])
	ck(r.state=="preparing" and r.pending_stage==0,"Start from the real hero picker")
	tap(a,a.item_rect(0))
	ck(r.shop.item_tier("edge")==1,"Starter shop purchases tier I")
	tap(a,a.GUIDEBACK)
	ck(r.state=="combat" and r.stage==0 and a.overlay=="","Continue returns to the combat HUD")
	r.shop.add_gold(180)
	stage_shop(a,2)
	tap(a,a.item_rect(0))
	tap(a,a.item_rect(0))
	ck(r.shop.item_tier("edge")==2,"Ice shop allows II and blocks buying III before night")
	tap(a,a.GUIDEBACK)
	stage_shop(a,3)
	var before: int = r.shop.gold
	tap(a,a.item_rect(0))
	ck(r.shop.item_tier("edge")==3 and r.shop.gold<before,"Night prep really upgrades item to III")
	before=r.shop.gold
	tap(a,a.item_rect(0))
	ck(r.shop.gold==before and r.shop.bonus("damage")==28.0,"Maxed item cannot be bought again and bonus remains doubled")
	tap(a,a.SHOP_TABS[1])
	tap(a,a.item_rect(0))
	ck(r.shop.stack_count(0)==1,"New consumable card buys into the quick-slot")
	tap(a,a.GUIDEBACK)
	ck(r.stage==3 and r.state=="combat","Night starts with the new gear")
	r.gain_xp(1600)
	tap(a,Rect2(Vector2(888,65)+a.hud_right_offset(),Vector2(54,44)))
	ck(r.skill_ranks==[6,6] and a.overlay=="","Both abilities earn VI from XP; former HUD location does not pause the game")
	var boss: Dictionary = r.foes[-1]
	ck(boss.style=="night_butcher" and boss.max_hp==8400.0,"High-tier night boss loads in the normal stage")
	r.foes.assign([boss])
	r.p=Vector2(float(boss.x)-264.0,boss.y)
	r.grounded=true
	boss.cooldown=0.0
	for i in range(160):
		a._physics_process(STEP)
		if r.night_hook_latched: break
	ck(r.night_hook_latched and r.night_stun_left>1.0,"Stun is already active once the reel starts")
	for i in range(35):
		a._physics_process(STEP)
		if not r.night_hook_latched: break
	ck(is_equal_approx(r.night_stun_left,1.0) and absf(r.p.x-boss.x)<63.0,"Confirmed arrival leaves one full second at the boss")
	var old_hp: float = r.hp
	tap(a,a.slot_rect(0))
	tap(a,a.layout.rect_for("attack"))
	ck(r.shop.stack_count(0)==1 and r.hp==old_hp and r.visual_attack_at<0.0,"Stun inhibits consumables and attack from the real buttons")
	for i in range(62): a._physics_process(STEP)
	ck(r.night_stun_left==0.0 and r.hp<old_hp,"Stun expires, boss has landed a follow-up")
	tap(a,a.slot_rect(0))
	ck(r.shop.stack_count(0)==0 and r.hp>old_hp-100.0,"Potion button works again when stun expires")
	await process_frame
	a.queue_free()
	await process_frame
	print("v19 integrated UI/economy/night: %d checks, %d failures." %[checks,errors.size()])
	quit(0 if errors.is_empty() else 1)
