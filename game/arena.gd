extends Node2D
const CabinInk = preload("res://game/cabin_ink.gd")
const EncounterInk = preload("res://game/encounter_ink.gd")
const ToolInk = preload("res://game/field_tool_ink.gd")
const TerrainInk=preload("res://game/terrain_ink.gd")
const HallInk=preload("res://game/hidden_hall_ink.gd")
const MarshInk=preload("res://game/swamp/chapter_ink.gd")
const HumanInk=preload("res://game/human_ink.gd")
const GhostInk=preload("res://game/ghost_ink.gd")
const DebugHitboxInk=preload("res://game/debug_hitbox_ink.gd")
const ActionInk=preload("res://game/action_ink.gd")
const Weather=preload("res://game/weather.gd")
const Venom=preload("res://game/venom_ink.gd")

const CreepCombatInk := preload("res://game/creep_combat_ink.gd")
const WorldInk = preload("res://game/world_ink.gd")
const ForestInk = preload("res://game/forest_slice_ink.gd")
const CaveInk = preload("res://game/cave_slice_ink.gd")
const IceInk = preload("res://game/ice_slice_ink.gd")
const REGION_INK := [ForestInk,CaveInk,IceInk]
const CreepInk = preload("res://game/creep_ink.gd")
const EliteInk = preload("res://game/elite_ink.gd")
const OptionalRoutesInk := preload("res://game/optional_routes_ink.gd")
const BloodAltarInk := preload("res://game/blood_altar_ink.gd")
const ArenaChallengeInk := preload("res://game/arena_challenge_ink.gd")
const MineSecretRoomInk := preload("res://game/mine_secret_room_ink.gd")
const LootInk := preload("res://game/loot_ink.gd")
const MineLiftInk := preload("res://game/mine_lift_ink.gd")
const IceIcicleInk := preload("res://game/ice_icicle_ink.gd")
const PathForkInk := preload("res://game/path_fork_ink.gd")
const TimedIceRoomInk := preload("res://game/timed_ice_room_ink.gd")
const IceBridgeInk := preload("res://game/ice_bridge_ink.gd")
const SwingPlatformInk := preload("res://game/swing_platform_ink.gd")
const CrumbleSlopeInk := preload("res://game/crumble_slope_ink.gd")
const NightInk := preload("res://game/night_route_ink.gd")
const NightPainter = preload("res://game/night_painter.gd")
const WoodInk = preload("res://game/regional_wood.gd")
const PropContact = preload("res://game/prop_contact.gd")
const StunInk = preload("res://game/status_stun_ink.gd")
const HomeArt = preload("res://game/illustrated_home.gd")
const Gutter = preload("res://game/arena_gutter.gd")
const HudInk = preload("res://game/hud_ink.gd")
const BOARD := Vector2(960,540)
const FX = preload("res://game/combat_fx.gd")
const Motion = preload("res://game/actor_motion.gd")
const HeroInk = preload("res://game/illustrated_heroes.gd")
const ShieldInk = preload("res://game/shieldbearer_ink.gd")
const ButcherInk = preload("res://game/butcher_player_ink.gd")
const Run = preload("res://game/run_model.gd")
const IceSlideInk := preload("res://game/ice_slide_ink.gd")
const AmbientLighting = preload("res://game/ambient_lighting.gd")
const GameSoundscape = preload("res://game/soundscape.gd")
const Unlocks = preload("res://game/hero_unlocks.gd")
const Layout = preload("res://game/control_layout.gd")
const Shop = preload("res://game/shop.gd")
const Preferences = preload("res://game/ui_prefs.gd")
const ControlSkins = preload("res://game/control_skins.gd")
const GUIDE := Rect2(337,364,286,65)
const MenuInk = preload("res://game/menu_ink.gd")
const ShopNext = preload("res://game/shop_next.gd")
const ShopTree = preload("res://game/shop_tree_ink.gd")
const OutcomeInk = preload("res://game/outcome_ink.gd")
const DraftInk = preload("res://game/passive_draft_ink.gd")
const SHOP_TABS := [Rect2(32,87,135,48),Rect2(177,87,136,48),Rect2(325,87,126,48)]
const PAGE_LEFT := Rect2(540,89,47,44)
const PAGE_RIGHT := Rect2(601,89,47,44)
const SHOP_EXIT := Rect2(34,469,119,50)
const SHOP_EXIT_STAY := Rect2(255,305,208,61)
const SHOP_EXIT_QUIT := Rect2(497,305,208,61)
const GATE := Rect2(674,156,268,45)
const SHOP_START := Rect2(704,469,222,50)
const OVERLAY_BACK := Rect2(362,458,236,58)
var challenge=Run.Challenge.new()
const LAYOUT_MENU := Rect2(157,132,310,108)
const AUDIO_MENU := Rect2(493,132,310,108)
const DEBUG_SETTING := Rect2(157,390,310,44)
const GHOST_SETTING := Rect2(493,390,310,44)
const MOVE_OPTION = preload("res://assets/hud/settings_reposition.svg")
const SOUND_OPTION = preload("res://assets/hud/settings_audio.svg")
const AUDIO_OPTIONS := [Rect2(206,150,260,46),Rect2(494,150,260,46)]
const MASTER_VOLUME := Rect2(431,210,303,52)
const MUSIC_VOLUME := Rect2(431,272,303,52)
const SHAKE_OPTIONS := [Rect2(206,380,174,47),Rect2(393,380,174,47),Rect2(580,380,174,47)]
var music_drag := false
const LAYBACK := Rect2(788,15,144,48)
const LAYRESET := Rect2(618,15,156,48)
const NORMAL_MODE:=Rect2(28,15,186,48)
const CLASSIC_MODE:=Rect2(224,15,210,48)
const SMALLER:=Rect2(226,70,61,48)
const BIGGER:=Rect2(373,70,61,48)
const BUTTON_NAMES:={"left":"Влево","right":"Вправо","jump":"Прыжок","drop":"Спуск","attack":"Атака","fury":"Умение 1","mark":"Умение 2"}
const HERO_PICK := [Rect2(207,150,176,280),Rect2(392,150,176,280),Rect2(577,150,176,280),Rect2(762,150,176,280),Rect2(22,150,176,280)]
const GUIDE_HERO := [Rect2(26,138,155,43),Rect2(189,138,228,43),Rect2(425,138,149,43),Rect2(582,138,180,43),Rect2(770,138,164,43)]
const BUTCHER_ACCENT:=Color("#e6bc89")
const DARK := Color("#172130")
const LIGHT := Color("#f1f3eb")
const MUTED := Color("#b7c3ca")
const RED := Color("#fa655f")
const BLUE := Color("#68bafa")
const GOLD := Color("#f3cd71")
const PLAY := Rect2(337,184,286,70)
const SETTINGS := Rect2(337,274,286,70)
const CONTROLS := {
	"left":Rect2(23,449,82,72),"right":Rect2(113,449,82,72),
	"drop":Rect2(306,449,68,72),
	"jump":Rect2(583,450,81,69),"fury":Rect2(673,450,78,69),
	"mark":Rect2(760,450,78,69),"attack":Rect2(847,440,92,81),
	}
const HUD_ACTIONS := {"pause":Rect2(888,14,54,44),"gate":GATE,"loot":GATE}
var home_art = HomeArt.new()
var gutter = Gutter.new()
var layout = Layout.new()
var layout_note := ""
var shop_note := ""
var shop_exit_confirm := false
var shop_tab := 0
var shop_page := 0
var shop_preview_id := ""
var shop_art_cache: Dictionary[String,Texture2D] = {}
var use_note := ""
var use_note_time := 0.0
# One physical attack gesture at a time for the Human. Touch IDs are
# nonnegative, -1 is mouse, -2 is keyboard; -3 means no owner.
var human_attack_owner := -3
var hero_focus := 4
var hero_unlocks = Unlocks.new()
var hero_unlocked_notice := false
var newest_unlock := -1
var guide_focus := 0
var model = Run.new(true)
var checkpoint := preload("res://game/run_checkpoint.gd").new()
var saved_run: Dictionary = {}
var checkpoint_ok := true
const RESUME_RUN := Rect2(295,253,370,58)
const NEW_RUN := Rect2(295,327,370,54)
const CANCEL_RUN := Rect2(355,415,250,51)
# Compatibility for shared back/start routes: the main, guide, settings and audio
# screens keep their original Back target; only the shop moves its start button.
var GUIDEBACK:Rect2:
	get: return SHOP_START if model.state=="preparing" else OVERLAY_BACK
var blood_altar_ink := BloodAltarInk.new()
var ambient_lighting = AmbientLighting.new()
var mine_lift_ink := MineLiftInk.new()
var ice_icicle_ink := IceIcicleInk.new()
var ice_bridge_ink := IceBridgeInk.new()
var swing_ink := SwingPlatformInk.new()
var prop_contact = PropContact.new()
var soundscape = null
var battle := preload("res://game/battle_ink.gd").new()
var tex: Dictionary = {}
var font: Font = preload("res://assets/fonts/Manrope_400Regular.ttf")
var expansion_motion = preload("res://game/expansion_motion.gd").new()
var purchase_age := 1.0
var purchase_at := Vector2.ZERO
var purchase_kind := "purchase"
var clock := 0.0
var cam := 0.0
# Keep most of the view tied to the floor. Ordinary jumps never move the camera.
const LIFT_DEAD_Y := 280.0
const MAX_CAMERA_LIFT := 48.0
var camera_lift := 0.0
var arena_challenge_ink := ArenaChallengeInk.new()
var _world_draw_y := 0.0
var stride_turns := 0.0
# Presentation-only latch: once a planted shot has handed over to locomotion,
# releasing the direction button cannot resurrect the old bow-recovery pose.
var ink_moving_shot := -1.0
var ink_move_age := -1.0
var ink_turned_shot := -1.0
var landing_compress := 0.0
var frost_trails: Array[Dictionary] = []
var boot_dust: Array[Dictionary] = []
var held: Dictionary = {}
# Only an unfinished pointer can revoke its own direction press (-1 mouse, -2 none).
var dash_tap_owner := -2
# A tap between the last airborne physics tick and contact must not be lost.
# Remember only a falling press, never the held state (no auto-repeat).
const LANDING_TAP_WINDOW := 0.10
var landing_tap_until := -1.0
var landing_tap_owner := -2
# At a short bridge the feet can still visibly overlap the bank after the
# centre point has stepped over it. Only a real walking departure gets grace.
const BANK_JUMP_WINDOW := 0.05
const BANK_JUMP_FALL_LIMIT := 4.0
const BANK_JUMP_EDGE_PAD := 0.01
var bank_jump_gap = null
var bank_jump_lip := Vector2.ZERO
var bank_jump_since := -1.0

var overlay := ""
var outcome := OutcomeInk.new()
var passive_draft := DraftInk.new()
var appearance = Preferences.new()
var audio_drag_id := -2
var ui_styles: Dictionary = {}
var title_font := FontVariation.new()

func _ready() -> void:
	var field_ink:=ShaderMaterial.new()
	field_ink.shader=preload("res://game/field_ink.gdshader")
	material=field_ink
	challenge.load_data()
	Venom.prepare()
	get_tree().quit_on_go_back = false
	add_child(home_art)
	add_child(gutter)
	get_viewport().size_changed.connect(layout_window)
	layout_window()
	update_home_visibility()
	title_font.base_font = preload("res://assets/fonts/Manrope_700Bold.ttf")
	hero_unlocks.load_saved()
	appearance.load_saved()
	setup_audio()
	layout.setup(CONTROLS)
	layout.set_forbidden([Rect2(0,0,960,128)])
	for filename in ["hunter","hunter_run","archer","archer_run","plain","grass","rock","cave","cave_tile","scaffold","ladder","ladder_top","ladder_middle","ladder_bottom","ladder_single","coin","shop","gate","prop_ruin","prop_tower","prop_camp","prop_crystal","prop_cave_arch","prop_crates","prop_lantern","prop_rope","item_edge","item_heart","item_well","item_ward","item_hunter_badge","item_health_potion","item_mana_potion","item_field_tonic","creature_moth","creature_ram","creature_mole","creature_bird","creature_toad"]:
		var path := "res://assets/%s.svg" % filename
		if ResourceLoader.exists(path):
			var loaded = load(path)
			if loaded is Texture2D: tex[filename] = loaded

	for tile in ["prop_night_ruin","night_plain","night_grass","underlay_night","boss_night_butcher","underlay_plain","underlay_cave","ice_bg","ice_floor","ice_rock","ice_scaffold","prop_ice_crystal","prop_ice_arch","prop_ice_formation"]:
		var path := "res://assets/%s.svg" % tile
		if ResourceLoader.exists(path):
			var layer = load(path)
			if layer is Texture2D: tex[tile] = layer

	for key in ["boss_night_butcher","boss_night_butcher_hook"]:
		var png:="res://assets/%s.png"%key
		if ResourceLoader.exists(png):
			var painted:=load(png) as Texture2D
			if painted: tex[key]=painted
	var night_sheet := "res://assets/boss_night_butcher_motion.png"
	if ResourceLoader.exists(night_sheet):
		var boss_frames := load(night_sheet) as Texture2D
		if boss_frames and boss_frames.get_size()==NightPainter.CELL*Vector2(8,5):
			tex["boss_night_butcher_motion"]=boss_frames

	if not ButcherInk.install(tex): push_error("Could not load playable Butcher atlas")
	for sprite in Motion.HERO_SPRITES:
		if HeroInk.install(tex,sprite): continue
		for suffix in ["_legs","_body"]:
			var key: String = sprite+suffix
			tex[key] = load("res://assets/%s.svg" % key)
	for sprite in Motion.ENEMY_SPRITES:
		var key: String = sprite+"_motion"
		var path := "res://assets/creep_motion/%s.png" % key
		var sheet := load(path) as Texture2D if ResourceLoader.exists(path) else null
		if not sheet or sheet.get_size()!=Motion.FOE_CELL*Vector2(8,3):
			sheet = load("res://assets/%s.svg" % key) as Texture2D
		tex[key] = sheet

	for scenery in ["scaffold_deck","prop_timber_support","prop_ice_support","prop_campfire"]:
		var path := "res://assets/%s.svg" % scenery
		if ResourceLoader.exists(path):
			var texture = load(path)
			if texture is Texture2D: tex[scenery] = texture
	prop_contact.setup(tex)

func setup_audio() -> void:
	soundscape=GameSoundscape.new()
	add_child(soundscape)
	model.audio_cue.connect(_cue)
	model.impact_cue.connect(battle.strike)
	if has_method("apply_audio_preferences"): call("apply_audio_preferences")

func _cue(id: String) -> void:
	if soundscape!=null: soundscape.cue(id)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: back()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if home_art: home_art.cancel_press()
		if outcome: outcome.cancel()
		if passive_draft: passive_draft.cancel()
		clear_control_input()
		layout.cancel_drag()
		save_audio_drag()
		if model != null and model.state == "combat" and overlay == "": overlay = "pause"

func layout_window() -> void:
	var visible_rect:=get_viewport_rect()
	var safe_rect:=visible_rect
	if OS.has_feature("mobile"):
		var platform_safe:=DisplayServer.get_display_safe_area()
		if platform_safe.has_area():
			# Window stretch is already applied in Viewport coordinates; the OS
			# instead reports safe in physical screen pixels.
			var logical_safe: Rect2=get_viewport().get_screen_transform().affine_inverse()*Rect2(platform_safe)
			var overlap:=logical_safe.intersection(visible_rect)
			if overlap.has_area(): safe_rect=overlap
	layout_view(visible_rect,safe_rect)

func layout_view(view: Rect2, safe: Rect2) -> void:
	if not view.has_area(): return
	position=view.get_center()-BOARD*.5
	var local:=Rect2(view.position-position,view.size)
	var local_safe:=Rect2(safe.position-position,safe.size).intersection(local)
	home_art.set_view(local,local_safe if local_safe.has_area() else local)
	gutter.set_area(local)
	# A touch started before a resize must never become a different action.
	clear_control_input()
	outcome.cancel()
	passive_draft.cancel()
	layout.cancel_drag()
	if audio_drag_id!=-2: save_audio_drag()
	queue_redraw()

func local_pointer(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse()*p

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.canceled:
			if overlay=="hall":
				held.erase(event.index)
				return
			if overlay=="encounter": return
			cancel_pointer_dash_tap(event.index)
			if landing_tap_owner==event.index: landing_tap_until=-1.0
			if model.state=="combat" and overlay=="":
				cancel_human_attack(event.index)
				held.erase(event.index)
				return
			if passive_draft_active():
				if passive_draft.press_id==event.index: passive_draft.cancel()
				return
			if OutcomeInk.terminal(model.state):
				if outcome.press_id==event.index: outcome.cancel()
				return
			if in_illustrated_home():
				if home_art.press_id==event.index: home_art.cancel_press()
				return
		if event.pressed: pointer_down(event.index,local_pointer(event.position))
		else:
			# A completed tap survives release; Android may reuse its pointer ID.
			if landing_tap_owner==event.index: landing_tap_owner=-2
			pointer_up(event.index,local_pointer(event.position))
	elif event is InputEventScreenDrag:
		pointer_drag(event.index,local_pointer(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled and model.state=="combat" and overlay=="":
			cancel_pointer_dash_tap(-1)
			cancel_human_attack(-1)
			held.erase(-1)
			return
		if event.pressed: pointer_down(-1,local_pointer(event.position))
		else: pointer_up(-1,local_pointer(event.position))
	elif event is InputEventMouseMotion:
		pointer_drag(-1,local_pointer(event.position))
	elif event is InputEventKey and not event.pressed:
		if event.keycode==KEY_J: finish_human_attack(-2)
	elif event is InputEventKey and event.pressed and not event.echo:
		if overlay=="" and (model.boss_line>=0 or model.phases.cinematic or (model.swamp and model.swamp.locked())) and event.keycode!=KEY_ESCAPE:
			if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: next_dialogue_line()
			return
		if event.keycode == KEY_ESCAPE:
			back()
			return
		if OutcomeInk.terminal(model.state):
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER]: outcome_action(1)
			return
		if model.state == "preparing":
			if passive_draft_active(): passive_draft_key(event.keycode,event.shift_pressed)
			elif not shop_preview_id.is_empty() and event.keycode in [KEY_ENTER,KEY_KP_ENTER]: shop_preview_id=""
			elif event.keycode == KEY_ENTER and not shop_exit_confirm: start_prepared()
			return
		if overlay=="hall":
			if event.keycode in [KEY_SPACE,KEY_UP,KEY_W]: model.hall.jump()
			elif event.keycode==KEY_F: clear_overlay()
			return
		if overlay=="encounter":
			if event.keycode in [KEY_1,KEY_2,KEY_3]: choose_encounter(event.keycode-KEY_1)
			return
		if overlay == "resume":
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: resume_run()
			elif event.keycode == KEY_N: open_overlay("heroes")
			return
		if overlay == "heroes":
			if event.keycode in [KEY_LEFT,KEY_A]: hero_focus = posmod(hero_focus-1,HERO_PICK.size())
			elif event.keycode in [KEY_RIGHT,KEY_D]: hero_focus = posmod(hero_focus+1,HERO_PICK.size())
			elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]: hero_focus = (event.keycode-KEY_1+4)%5
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: begin(hero_focus)
			queue_redraw()
			return
		if overlay=="guide":
			if event.keycode in [KEY_LEFT,KEY_A]: guide_focus=posmod(guide_focus-1,GUIDE_HERO.size())
			elif event.keycode in [KEY_RIGHT,KEY_D]: guide_focus=posmod(guide_focus+1,GUIDE_HERO.size())
			elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]: guide_focus=event.keycode-KEY_1
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: back()
			queue_redraw()
			return
		if overlay != "":
			if event.keycode == KEY_ENTER: back()
			return
		if in_illustrated_home():
			match event.keycode:
				KEY_UP, KEY_W: home_art.move_focus(-1)
				KEY_DOWN, KEY_S: home_art.move_focus(1)
				KEY_TAB: home_art.move_focus(-1 if event.shift_pressed else 1)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: open_overlay(HomeArt.ROUTES[home_art.focal])
			queue_redraw()
			return
		if model.state != "combat": return
		match event.keycode:
			KEY_A, KEY_LEFT: press_direction(-1)
			KEY_D, KEY_RIGHT: press_direction(1)
			KEY_SPACE: press_jump(-2)
			KEY_UP, KEY_W:
				if model.near_gate() and not model.near_ladder(): try_gate()
				else: press_jump(-2)
			KEY_DOWN, KEY_S: model.press_down()
			KEY_F:
				if model.near_gate(): try_gate()
				else: use_world_action()
			KEY_Q, KEY_L: model.ability(0)
			KEY_E, KEY_K: model.ability(1)
			KEY_J:
				if model.hero==Run.STATS.HUMAN: begin_human_attack(-2)
				else: model.press_attack()
			KEY_R: use_tool()
			KEY_1, KEY_2: use_slot(event.keycode-KEY_1)

func press_direction(direction:int,owner:int=-2) -> void:
	dash_tap_owner=owner
	model.press_gear_dash(direction)

func cancel_pointer_dash_tap(id:int) -> void:
	if dash_tap_owner==id:
		model.clear_dash_taps()
		dash_tap_owner=-2

func begin_human_attack(owner:int) -> void:
	if model.hero!=Run.STATS.HUMAN or overlay!="" or model.state!="combat" or human_attack_owner!=-3: return
	human_attack_owner=owner
	model.press_attack()

func cancel_human_attack(owner:int) -> void:
	if human_attack_owner!=owner: return
	human_attack_owner=-3
	model.human.cancel_attack()

func finish_human_attack(owner:int) -> void:
	if human_attack_owner!=owner: return
	human_attack_owner=-3
	if overlay=="" and model.state=="combat": model.human.release(model)
	else: model.human.cancel_attack()

func clear_control_input() -> void:
	human_attack_owner=-3
	model.human.cancel_attack()
	model.clear_dash_taps()
	dash_tap_owner=-2
	held.clear()
	landing_tap_until=-1.0
	bank_jump_gap=null

func bank_jump_unblocked() -> bool:
	return model.state=="combat" and not model.night_controls_locked() and not model.gear_dash_active() and not model.diving and not model.dropping_through and not model.jumped and not model.climbing and not model.ascent_rail.has_area() and model.archer_plant<=0.0 and model.archer_release<=0.0 and model.gust_push==0.0 and model.elapsed>=model.next_jump

# Call before movement, while actual floor support still exists.
func walking_bank_lip(gap,axis:float) -> float:
	if not gap or gap.solid_deck() or gap.return_fx>0.0 or not model.grounded or axis==0.0 or gap.inside(model.p.x): return INF
	if not bank_jump_unblocked() or model.creep_ride.attached() or model._swing.riding or model._crumble.standing or model._mine_lift.occupied: return INF
	if absf(model.p.y-Run.FLOOR)>.08 or absf(model.p.y-model.floor_y_at(model.p.x))>.08: return INF
	var lip:float=gap.left-BANK_JUMP_EDGE_PAD if axis>0 else gap.left+gap.WIDTH+BANK_JUMP_EDGE_PAD
	if (lip-model.p.x)*axis < -BANK_JUMP_EDGE_PAD or absf(model.p.x-lip)>model.PLAYER_HALF: return INF
	return lip

func bank_jump_live() -> bool:
	if not bank_jump_gap or model.grounded or not bank_jump_unblocked() or model.v.y<0.0: return false
	if model.elapsed<bank_jump_since or model.elapsed-bank_jump_since>BANK_JUMP_WINDOW+.000001: return false
	var gap=model.world.short_gap(model.stage)
	if gap!=bank_jump_gap or gap.solid_deck() or gap.return_fx>0.0 or model.world.crossing(model.stage).return_fx>0.0 or not gap.inside(model.p.x): return false
	return absf(model.p.x-bank_jump_lip.x)<=model.PLAYER_HALF and model.p.y>=bank_jump_lip.y-.08 and model.p.y<=bank_jump_lip.y+BANK_JUMP_FALL_LIMIT

func update_bank_jump(gap,lip:float,old_elapsed:float) -> void:
	if lip!=INF and gap.inside(model.p.x) and not model.grounded:
		bank_jump_gap=gap
		bank_jump_since=old_elapsed
		bank_jump_lip=Vector2(lip,model.floor_y_at(lip))
	if not bank_jump_live(): bank_jump_gap=null

func press_jump(owner:int) -> void:
	landing_tap_until=-1.0
	if bank_jump_live():
		# Resolve the near-edge tap at the last valid rim, NOT out in the
		# void. The leap has exactly the original bank-to-bank reach.
		model.p=bank_jump_lip
		model.grounded=true
		bank_jump_gap=null
		model.jump()
		return
	bank_jump_gap=null
	if not model.grounded and not model.climbing and model.v.y>0.0:
		if model.state=="combat" and not model.night_controls_locked() and not model.diving and not model.dropping_through and model.elapsed>=model.next_jump:
			landing_tap_until=model.elapsed+LANDING_TAP_WINDOW
			landing_tap_owner=owner
		return
	model.jump_or_climb()

func consume_landing_tap() -> void:
	if landing_tap_until<0.0: return
	if model.elapsed>landing_tap_until+0.000001 or model.state!="combat" or model.night_controls_locked() or model.diving or model.dropping_through or model.climbing:
		landing_tap_until=-1.0
		return
	if not model.grounded: return
	landing_tap_until=-1.0
	# Falling into a pit returns the hero to a bank, not a jumpable landing.
	var gap=model.world.short_gap(model.stage)
	if model.world.crossing(model.stage).return_fx>0.0 or (gap and gap.return_fx>0.0): return
	# The airborne button showed a jump, not the contextual ladder action.
	model.jump()

func movement_axis(left: bool, right: bool) -> float:
	return float(int(right)-int(left))

func next_dialogue_line()->void:
	if model.boss_line>=0:
		model.boss_line+=1
		if model.boss_line>=MarshInk.INTROS[model.stage].size(): model.boss_line=-1
	elif model.swamp: model.swamp.advance_dialogue()
	else: model.phases.advance_dialogue()
	queue_redraw()

func _physics_process(dt: float) -> void:
	if overlay=="hall":
		var keys:=held.values()
		model.hall.step(model,dt,movement_axis(keys.has("left") or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A),keys.has("right") or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)))
		return
	if overlay != "" or model.state != "combat": return
	if model.boss_line>=0: return
	if model.start_boss_dialogue():
		clear_control_input()
		return
	if battle.hold(dt): return
	var actions := held.values()
	var axis := movement_axis(actions.has("left") or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A),actions.has("right") or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))
	var old_x: float = model.p.x
	var old_foot_y: float = model.p.y
	var on_rail: bool = model.climbing
	var falling: bool = not model.grounded and model.v.y>115.0 and not model.climbing
	var bank=model.world.short_gap(model.stage)
	var bank_lip:=walking_bank_lip(bank,axis)
	var before_elapsed:float=model.elapsed
	var arriving:=model.swamp==null
	var striking:=human_attack_owner!=-3 if model.hero==Run.STATS.HUMAN else (actions.has("attack") or Input.is_key_pressed(KEY_J))
	model.advance(dt,axis,striking)
	if arriving and model.swamp:
		cam=0
		clear_control_input()
		save_boundary()
	if model.phases.cinematic:
		clear_control_input()
		if model.stage==1: update_seeker_camera(dt)
		elif model.stage==2: update_archer_camera(dt)
		else: update_hunt_camera(dt)
		return
	update_bank_jump(bank,bank_lip,before_elapsed)
	consume_landing_tap()
	if model.state in ["lost","won"]:
		checkpoint.clear()
		challenge.record(model)
	if on_rail and model.climbing and floori(old_foot_y/38.0)!=floori(model.p.y/38.0): _cue("rung")
	if model.hero==1 and model.visual_attack_grounded and model.archer_plant<=0.0 and absf(model.v.x)>1.0:
		var age:float=model.elapsed-model.visual_attack_at
		if age>=0.0 and age<model.visual_attack_duration:
			if ink_moving_shot!=model.visual_attack_at:
				ink_moving_shot=model.visual_attack_at
				ink_move_age=age
			if model.face!=model.visual_attack_face: ink_turned_shot=model.visual_attack_at
	landing_compress = maxf(0.0,landing_compress-dt)
	for i in range(boot_dust.size()-1,-1,-1):
		boot_dust[i].life -= dt
		if boot_dust[i].life<=0.0: boot_dust.remove_at(i)
	if model.grounded and not model.climbing:
		var step_dist := absf(model.p.x-old_x)
		var old_step := floori(stride_turns*2.0)
		var cycle_distance:float = ButcherInk.stride_length(WorldInk.height(81)) if model.hero==2 else 87.0
		var stride := stride_turns+step_dist/cycle_distance
		if step_dist>dt*185.0 and floori(stride*2.0)!=old_step and boot_dust.size()<7:
			boot_dust.append({"pos":model.p-Vector2(model.face*11,0),"dir":model.face,"life":.19})
			_cue("step")
		stride_turns = fmod(stride,1.0)
		if falling: landing_compress = .155
	else: landing_compress = 0.0
	frost_trails = FX.trail_update(frost_trails,model.arrows,dt)
	if model.state != "combat":
		clear_control_input()
		outcome.track(model.state)
		if model.state=="won": _cue("victory")
		elif model.state=="lost": _cue("defeat")
	if model.stage==1 and model.mine_boss_defeated and not hero_unlocks.shieldbearer_unlocked:
		hero_unlocks.record_mine_victory(model)
		hero_unlocked_notice = true
		newest_unlock = Run.STATS.SHIELDBEARER
		use_note = "Открыты Охотник и Щитоносец!"
		use_note_time = 3.1
	if model.stage==2 and model.boss_defeated and not hero_unlocks.archer_unlocked:
		hero_unlocks.record_ice_victory(model)
		hero_unlocked_notice = true
		newest_unlock = 1
		use_note = "Ледяная лучница открыта!"
		use_note_time = 3.1
	if model.stage==3 and model.final_boss_defeated and not hero_unlocks.butcher_unlocked:
		hero_unlocks.record_night_victory(model)
		hero_unlocked_notice = true
		newest_unlock = 2
		use_note = "Мясник открыт!"
		use_note_time = 3.1
	if model.stage==1 and model.phases.seeker_active():
		update_seeker_camera(dt)
		return
	if model.stage==2 and model.phases.archer_active():
		update_archer_camera(dt)
		return
	if model.stage==3 and model.phases.hunt_near(model):
		update_hunt_camera(dt)
		return
	if model.swamp and cam>model.width()-960: cam=0
	var target_x:float=model.swamp.camera_target(model) if model.swamp else model.p.x-410.0
	cam = lerpf(cam,clampf(target_x,0.0,model.width()-960),1-exp(-8*dt))
	if model.swamp:
		camera_lift=0
		return
	var crossing=model.world.crossing(model.stage)
	var basin=model.world.short_gap(model.stage)
	if basin and basin.inside(model.p.x): crossing=basin
	# Look into a basin before landing. Never follow the player into a bottomless drop.
	var focus:float=model.p.y
	if (crossing.bridge() or crossing==basin) and crossing.inside(model.p.x): focus=minf(focus,Run.FLOOR)
	elif crossing.pit() and crossing.inside(model.p.x) and not model.grounded and model.v.y>0:
		focus=maxf(focus,minf(model.floor_y_at(model.p.x),focus+model.v.y*.14))
	update_camera_lift(focus,dt)

func update_seeker_camera(dt: float) -> void:
	var frame:Vector2=model.phases.seeker_frame(model)
	cam=lerpf(cam,frame.x,1.0-exp(-8.0*dt))
	camera_lift=lerpf(camera_lift,frame.y,1.0-exp(-12.0*dt))

func update_archer_camera(dt: float) -> void:
	var frame:Vector2=model.phases.archer_frame(model)
	cam=lerpf(cam,frame.x,1.0-exp(-8.0*dt))
	camera_lift=lerpf(camera_lift,frame.y,1.0-exp(-12.0*dt))

func update_hunt_camera(dt: float) -> void:
	var frame:Vector2=model.phases.hunt_frame(model)
	cam=lerpf(cam,frame.x,1.0-exp(-8.0*dt))
	camera_lift=lerpf(camera_lift,frame.y,1.0-exp(-12.0*dt))

func update_camera_lift(foot_y: float, dt: float) -> void:
	var target := clampf((LIFT_DEAD_Y-foot_y)*0.36,0.0,MAX_CAMERA_LIFT)
	if foot_y>Run.FLOOR: target=-maxf(0.0,foot_y-Run.FLOOR)*.92
	var speed := (7.5 if target<camera_lift else 5.5) if target<0 or camera_lift<0 else (4.5 if target>camera_lift else 3.2)
	camera_lift=lerpf(camera_lift,target,1.0-exp(-speed*dt))
	if absf(camera_lift-target)<0.035: camera_lift=target

func actor_transform(origin: Vector2, angle: float=0.0, scale_xy: Vector2=Vector2.ONE) -> void:
	# Character helpers are also called from the hero picker; its offset is always zero.
	draw_set_transform(origin+Vector2(0,_world_draw_y),angle,scale_xy)

func in_illustrated_home() -> bool:
	return model.state=="menu" and overlay==""

func update_home_visibility() -> void:
	var on:=in_illustrated_home()
	if is_instance_valid(home_art) and home_art.visible!=on: home_art.show_home(on)
	if is_instance_valid(gutter):
		gutter.visible=not on and model.state!="combat" and overlay!="layout"
		gutter.appearance(model.stage,model.state in ["combat","lost","won"])
		gutter.shade(outcome.shade_amount())

func _process(dt: float) -> void:
	passive_draft.advance(dt)
	purchase_age = minf(1.0,purchase_age+dt)
	outcome.track(model.state)
	outcome.advance(dt)
	update_home_visibility()
	if home_art.visible: home_art.advance(dt)
	if soundscape!=null: soundscape.mix_run(model,model.state=="combat" and overlay=="",dt)
	if overlay == "" and not OutcomeInk.terminal(model.state):
		if model.state=="combat":
			battle.tick(dt)
			var visible: Rect2 = gutter.area
			visible.position += Vector2(cam,-camera_lift)
			battle.track_boss(model,visible,dt)
		clock += dt
		use_note_time = maxf(0.0,use_note_time-dt)
	queue_redraw()

func save_boundary() -> void:
	checkpoint_ok = checkpoint.save(model)
	if not checkpoint_ok:
		use_note = "Не удалось сохранить забег"
		use_note_time = 4.0

func resume_run() -> void:
	var restored := checkpoint.restore(saved_run,appearance.ghost_enabled)
	if not restored:
		checkpoint_ok = false
		queue_redraw()
		return
	model = restored
	model.audio_cue.connect(_cue)
	model.impact_cue.connect(battle.strike)
	saved_run.clear()
	hero_unlocked_notice = false
	newest_unlock = -1
	shop_exit_confirm = false
	cam = 0.0
	use_note_time = 0.0
	reset_motion()
	passive_draft.enter()
	clear_overlay()
	if model.state=="preparing": open_shop()

func begin(which: int = 4, explicit_seed:int=-1) -> void:
	if not hero_unlocks.available(which):
		hero_focus = clampi(which,0,HERO_PICK.size()-1)
		open_overlay("heroes")
		return
	passive_draft.enter()
	clear_overlay()
	hero_unlocked_notice = false
	newest_unlock = -1
	cam = 0.0
	use_note_time = 0.0
	reset_motion()
	model.difficulty=challenge.selected
	model.ghost_enabled=appearance.ghost_enabled
	model.prepare_run(which,explicit_seed)
	if model.next_shop:
		model.begin_prepared_stage()
		update_home_visibility()
		if appearance.ghost_enabled and explicit_seed<0:
			# Core may reject a stale map signature and choose a random seed.
			# Report actual validated playback, not the preflight metadata.
			use_note="Призрак лучшего забега" if model.ghost_replay_active() else "Нет совместимой записи · случайная карта"
			use_note_time=2.8
		save_boundary()
	else: open_shop()

func replay() -> void:
	if model.state=="won" and hero_unlocked_notice:
		menu()
		hero_focus = maxi(0,newest_unlock)
		open_overlay("heroes")
	else: begin(model.hero)

func outcome_button_rect(action: int) -> Rect2:
	return outcome.button(hud_safe(),action)

func outcome_action(action: int) -> void:
	outcome.track(model.state)
	if not outcome.ready(): return
	if action==1: replay()
	elif action==2: menu()
	outcome.track(model.state)
	update_home_visibility()

func choose_encounter(index: int) -> void:
	if overlay!="encounter": return
	if model.encounter.choose(model,index): clear_overlay()

func use_world_action()->void:
	if model.world_action()=="hall":
		model.hall.start()
		open_overlay("hall")
		return
	if model.world_action()=="encounter":
		open_overlay("encounter")
		return
	var before: String = model.tools.held
	if not model.interact_world(): return
	clear_control_input()
	if before!=model.tools.held:
		var saved := checkpoint.remember_tool(model)
		use_note = Run.FieldTools.NAMES[model.tools.held] if saved else "Не удалось сохранить выбор"
		use_note_time = 2.0
	if model.merchant_shop and model.state=="preparing": open_shop()

func use_tool() -> void:
	var note: String = model.tools.use(model)
	if not note.is_empty():
		use_note = note
		use_note_time = 1.6

func return_to_counter()->void:
	model.close_merchant()
	shop_preview_id=""
	shop_exit_confirm=false
	clear_overlay()

func start_prepared() -> void:
	if model.merchant_shop:
		return_to_counter()
		return
	if not shop_preview_id.is_empty(): return
	if passive_draft_active() or passive_draft.shop_lock>0.0: return
	if not model.begin_prepared_stage(): return
	_cue("tap")
	clear_overlay()
	shop_exit_confirm = false
	cam = 0.0
	use_note_time = 0.0
	reset_motion()
	save_boundary()

func reset_motion() -> void:
	battle.enter()
	if soundscape: soundscape.score.reset()
	camera_lift=0.0
	ink_moving_shot=-1.0
	ink_move_age=-1.0
	ink_turned_shot=-1.0
	ambient_lighting.reset()
	stride_turns = 0.0
	landing_compress = 0.0
	frost_trails.clear()
	boot_dust.clear()

func menu() -> void:
	model._crumble.reset()
	model._swing.reset()
	model.creep_ride.reset()
	model.merchant_shop=false
	model.cancel_dash()
	passive_draft.enter()
	home_art.focal=0
	home_art.cancel_press()
	model.state = "menu"
	shop_exit_confirm = false
	clear_overlay()

func try_gate() -> void:
	if model.enter_gate():
		save_boundary()
		open_shop()

func passive_draft_active() -> bool:
	return model.state=="preparing" and overlay=="passive_draft"

func passive_draft_action(action: int) -> void:
	if not passive_draft_active(): return
	if action==DraftInk.PAUSE or (action==DraftInk.RESUME and shop_exit_confirm):
		passive_draft.cancel()
		shop_exit_confirm=action==DraftInk.PAUSE
		queue_redraw()
		return
	if action==DraftInk.EXIT and shop_exit_confirm:
		menu()
		return
	if shop_exit_confirm: return
	var options:Array[Dictionary]=model.passive_draft_options()
	if action<=0 or action>options.size(): return
	if model.choose_passive(str(options[action-1].id)):
		passive_draft.commit()
		open_shop()

func passive_draft_key(code: Key, shift: bool) -> void:
	if shop_exit_confirm:
		if code in [KEY_ENTER,KEY_KP_ENTER]: passive_draft_action(DraftInk.RESUME)
		return
	var count:int=model.passive_draft_options().size()
	if not count: return
	if code in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB] or code in [KEY_1,KEY_2,KEY_3]:
		passive_draft.cancel()
		var step:=-1 if code in [KEY_LEFT,KEY_A] or (code==KEY_TAB and shift) else 1
		passive_draft.focus=mini(count-1,code-KEY_1) if code in [KEY_1,KEY_2,KEY_3] else posmod(passive_draft.focus+step,count)
		queue_redraw()
	elif code in [KEY_ENTER,KEY_KP_ENTER]: passive_draft_action(passive_draft.focus+1)

func open_shop() -> void:
	if model.state != "preparing": return
	if model.has_passive_draft():
		if overlay!="passive_draft":
			shop_exit_confirm=false
			passive_draft.enter()
			open_overlay("passive_draft")
		return
	shop_exit_confirm = false
	shop_note = ""
	shop_tab = 0
	shop_page = 0
	shop_preview_id=""
	purchase_age=1.0
	open_overlay("shop")

func open_overlay(which: String) -> void:
	if which=="heroes" and in_illustrated_home():
		saved_run = checkpoint.read()
		if not saved_run.is_empty():
			checkpoint_ok = true
			which = "resume"
	clear_control_input()
	if overlay!=which: _cue("tap")
	overlay = which
	update_home_visibility()
	queue_redraw()

func clear_overlay() -> void:
	clear_control_input()
	overlay = ""
	update_home_visibility()
	queue_redraw()

func leave_preparation() -> void:
	if model.merchant_shop:
		return_to_counter()
		return
	if model.pending_stage==0:
		hero_focus = model.hero
		menu()
		open_overlay("heroes")
	else:
		shop_exit_confirm = not shop_exit_confirm

func back() -> void:
	if OutcomeInk.terminal(model.state):
		outcome_action(2)
	elif passive_draft_active():
		passive_draft_action(DraftInk.RESUME if shop_exit_confirm else DraftInk.PAUSE)
	elif model.state == "preparing":
		if not shop_preview_id.is_empty(): shop_preview_id=""
		elif passive_draft.shop_lock<=0.0: leave_preparation()
	elif overlay=="audio":
		save_audio_drag()
		open_overlay("settings")
	elif overlay == "layout":
		layout.cancel_drag()
		open_overlay("settings")
	elif overlay != "": clear_overlay()
	elif model.state == "combat": open_overlay("pause")
	elif model.state != "menu": menu()
	else: get_tree().quit()

func at(point: Vector2) -> String:
	if model.tools.held!="" and ToolInk.button(self).has_point(point): return "tool"
	for name in HUD_ACTIONS:
		if name == "gate" and not model.near_gate(): continue
		if name == "loot":
			var action:String=model.world_action()
			if model.near_gate() or action.is_empty(): continue
			if action=="blood_altar" and not BloodAltarInk.snapshot(model).get("can_use",false): continue
		if hud_action_rect(name).has_point(point): return name
	for i in range(Shop.CONSUMABLE_SLOTS):
		if slot_rect(i).has_point(point): return "slot_%d" % i
	var name := hud_control_at(point)
	if name=="drop" and not model.can_drop() and not model.can_prime_dive(): return ""
	return name

func pointer_drag(id: int, point: Vector2) -> void:
	if passive_draft_active():
		passive_draft.touch_move(id,hud_safe(),point,model.passive_draft_options().size(),shop_exit_confirm)
		return
	if OutcomeInk.terminal(model.state):
		outcome.move_touch(id,hud_safe(),point)
		return
	if in_illustrated_home():
		home_art.move_pointer(id,point)
		queue_redraw()
		return
	if overlay=="audio" and audio_drag_id==id:
		set_audio_volume(point.x)
		return
	if overlay == "layout":
		layout.drag_to(id,layout_drag_point(point))
		return
	if not held.has(id): return
	var old: String = held[id]
	var next := HallInk.control(self,point) if overlay=="hall" else at(point)
	if old in ["left","right","neutral"]:
		held[id] = next if next in ["left","right"] else "neutral"
	elif old == "attack" and next != "attack":
		cancel_human_attack(id)
		held.erase(id)

func pointer_up(id: int, point: Vector2) -> void:
	# A completed tap is valid even if the OS reuses its pointer ID.
	if dash_tap_owner==id: dash_tap_owner=-2
	if human_attack_owner==id:
		# Some platforms send only the final coordinate, without a drag.
		# Releasing outside the owning attack button is cancellation.
		if overlay=="" and model.state=="combat" and at(point)=="attack": finish_human_attack(id)
		else: cancel_human_attack(id)
	if passive_draft_active():
		var action:=passive_draft.touch_end(id,hud_safe(),point,model.passive_draft_options().size(),shop_exit_confirm)
		if action!=0: passive_draft_action(action)
		return
	if OutcomeInk.terminal(model.state):
		var action:=outcome.end_touch(id,hud_safe(),point)
		if action!=0: outcome_action(action)
		return
	if in_illustrated_home():
		var i: int=home_art.end_press(id,point)
		if i>=0: open_overlay(HomeArt.ROUTES[i])
		queue_redraw()
		return
	if overlay=="audio" and audio_drag_id==id: save_audio_drag()
	held.erase(id)
	if overlay != "layout" or layout.active_name == "": return
	if layout.end_drag(id,layout_drag_point(point)):
		layout_note = "Сохранено" if layout.save_layout() == OK else "Не удалось сохранить"
	elif layout.active_name == "":
		layout_note = "Кнопки не должны перекрываться"

## Only the explicit purchase button spends gold, not a tap on the illustration.
func item_rect(i: int) -> Rect2: return Rect2(104+210*i,356,118,46)
func hud_safe() -> Rect2:
	var bounded:Rect2=home_art.safe.intersection(Rect2(Vector2.ZERO,BOARD))
	return bounded if bounded.has_area() else Rect2(Vector2.ZERO,BOARD)

func control_area()->Rect2:
	var safe:Rect2=home_art.safe.intersection(gutter.area)
	return safe if safe.has_area() else Rect2(Vector2.ZERO,BOARD)

func hud_left_offset() -> Vector2: return control_area().position

func hud_right_offset() -> Vector2:
	var safe:=control_area()
	return Vector2(safe.end.x-BOARD.x,safe.position.y)

# Distribute extra width across the empty middle, keeping thumb clusters
# at their chosen sizes. Invert this mapping for touch and layout edits.
func control_x(x:float,width:float,inverse:bool)->float:
	if width<=BOARD.x: return x*(BOARD.x/width if inverse else width/BOARD.x)
	var extra:=width-BOARD.x
	var src:=195.0+(extra if inverse else 0.0)
	var dst:=195.0+(0.0 if inverse else extra)
	return x+(dst-src)*clampf((x-375.0)/src,0,1)

func hud_design_point(point:Vector2) -> Vector2:
	var safe:=control_area()
	var local:=point-safe.position
	return Vector2(control_x(local.x,safe.size.x,true),local.y*BOARD.y/safe.size.y)

func hud_control_rect(key:String) -> Rect2:
	var safe:=control_area()
	var r:=layout.rect_for(key)
	var center:=r.get_center()
	var screen_center:=safe.position+Vector2(control_x(center.x,safe.size.x,false),center.y*safe.size.y/BOARD.y)
	# Extra landscape width separates the controls; it never stretches a button.
	var button_size:=r.size*Vector2(minf(safe.size.x/BOARD.x,1.0),safe.size.y/BOARD.y)
	return Rect2(screen_center-button_size*.5,button_size)

func hud_control_at(point:Vector2)->String:
	for key:String in CONTROLS:
		if hud_control_rect(key).has_point(point): return key
	return ""

var layout_grab_fraction:=Vector2.ZERO

func begin_layout_drag(id:int,point:Vector2)->bool:
	if not layout.active_name.is_empty(): return false
	var key:=hud_control_at(point)
	if key.is_empty(): return false
	var drawn:=hud_control_rect(key)
	var logical:=layout.rect_for(key)
	layout_grab_fraction=(point-drawn.get_center())/drawn.size
	return layout.begin_drag(id,logical.get_center()+layout_grab_fraction*logical.size)

func layout_drag_point(point:Vector2)->Vector2:
	var key:String=layout.active_name
	if key.is_empty(): return hud_design_point(point)
	# Invert the projected centre, not the fingertip. A grab near a corner
	# keeps its original offset even across the expanded centre of the screen.
	var center:=point-layout_grab_fraction*hud_control_rect(key).size
	return hud_design_point(center)+layout_grab_fraction*layout.rect_for(key).size

func hud_action_rect(key:String) -> Rect2:
	var safe:=control_area()
	var r:Rect2=HUD_ACTIONS[key]
	r.position+=hud_right_offset()
	if key not in ["gate","loot"]: return r
	# Keep touch and draw on one rectangle. The editor reserves the first
	# 128 design pixels, so a legal custom layout always leaves a fallback.
	var scale_y:=minf(safe.size.y/BOARD.y,1.0)
	var scale_x:=minf(safe.size.x/BOARD.x,1.0)
	r.size*=Vector2(scale_x,scale_y)
	r.position.x=safe.end.x-18.0*scale_x-r.size.x
	var pause_rect:Rect2=HUD_ACTIONS["pause"]
	pause_rect.position+=hud_right_offset()
	for design_y in [156.0,72.0,216.0]:
		r.position.y=safe.position.y+design_y*scale_y
		var clear:=safe.encloses(r) and not r.intersects(pause_rect)
		for control in CONTROLS:
			if r.grow(2.0).intersects(hud_control_rect(control)): clear=false
		if clear: return r
	r.position.y=safe.position.y+72.0*scale_y
	r.position.x=minf(r.position.x,pause_rect.position.x-r.size.x-4.0)
	return r

func slot_rect(i: int) -> Rect2:
	var safe:=control_area()
	var scale_factor:=Vector2(minf(safe.size.x/BOARD.x,1.0),minf(safe.size.y/BOARD.y,1.0))
	return Rect2(safe.position+Vector2(18+62*i,71)*scale_factor,Vector2(57,56)*scale_factor)

func equipment_rect(i: int) -> Rect2: return Rect2(Vector2(176+33*i,91)+hud_left_offset(),Vector2(28,25))

func shop_slot_rect(i: int) -> Rect2: return Rect2(704+66*i,199,56,56)
func shop_equipment_rect(i: int) -> Rect2: return Rect2(704+66*i,307,56,56)

func late_preparation() -> bool:
	return model.state=="preparing" and model.pending_stage>=2

func page_items() -> Array[Dictionary]:
	if model.next_shop and shop_tab==2: return [ShopNext.dash_offer(model.hero)]
	if model.next_shop: return ShopNext.stock("passive" if shop_tab==0 else "consumable")
	var result: Array[Dictionary] = []
	if late_preparation() and shop_tab==0:
		for id in model.shop.equipment:
			for row in Shop.CATALOG:
				if row.id==id:
					result.append(row)
					break
		return result
	var kind := "passive" if shop_tab == 0 else "consumable"
	for row in Shop.CATALOG:
		if row.kind == kind: result.append(row)
	return result

func page_limit() -> int: return maxi(0,ceili(float(page_items().size())/3.0)-1)

func slot_name(id: String) -> String:
	match id:
		"health_potion": return "Леч."
		"mana_potion": return "Мана"
		"field_tonic": return "Тоник"
		"heart": return "HP"
		"well": return "Мана"
		"edge": return "Клык"
		"ward": return "Обер."
		"hunter_badge": return "Знак"
	return "Предм."

func use_slot(i: int) -> void:
	if model.state!="combat": return
	if i<0 or i>=model.shop.consumables.size(): return
	var gained: Vector2i = model.use_item(i)
	if model.last_supply_effect=="attack_speed": use_note = "Ярость · 10 с"
	elif model.last_supply_effect=="incoming_reduction": use_note = "Защита · 8 с"
	elif gained == Vector2i.ZERO: use_note = "Предмет сейчас не нужен"
	else:
		var parts := PackedStringArray()
		if gained.x > 0: parts.append("+%d HP" % gained.x)
		if gained.y > 0: parts.append("+%d маны" % gained.y)
		use_note = "  ·  ".join(parts)
	use_note_time = 1.75

func preparation_input(point: Vector2) -> void:
	if not shop_preview_id.is_empty():
		shop_tree_input(point)
		return
	if shop_exit_confirm:
		if SHOP_EXIT_STAY.has_point(point): shop_exit_confirm = false
		elif SHOP_EXIT_QUIT.has_point(point): menu()
		return
	if GUIDEBACK.has_point(point):
		start_prepared()
		return
	if SHOP_EXIT.has_point(point):
		leave_preparation()
		return
	for i in range(SHOP_TABS.size() if model.next_shop else 2):
		if SHOP_TABS[i].has_point(point):
			shop_tab = i
			shop_page = 0
			shop_note = ""
			return
	if PAGE_LEFT.has_point(point):
		shop_page = maxi(0,shop_page-1)
		return
	if PAGE_RIGHT.has_point(point):
		shop_page = mini(page_limit(),shop_page+1)
		return
	var items := page_items()
	for i in range(mini(3,items.size()-shop_page*3)):
		var item: Dictionary = items[shop_page*3+i]
		if model.next_shop and item.kind=="passive" and Rect2(34+210*i,147,200,265).has_point(point):
			if not item_rect(i).has_point(point) or model.shop.item_tier(item.id)>0:
				shop_preview_id=item.id
				return
		if item_rect(i).has_point(point):
			if not model.next_shop and late_preparation() and shop_tab==0:
				if model.shop.item_tier(item.id)>=model.equipment_tier_cap(): shop_note = "Уже улучшено: %s" % item.name
				elif model.upgrade_item(item.id):
					purchase_age=0.0
					purchase_at=item_rect(i).get_center()-Vector2(0,22)
					purchase_kind="upgrade"
					_cue("purchase")
					shop_note = "Улучшено: %s  %s" % [item.name,model.shop.tier_label(model.shop.item_tier(item.id))]
				else: shop_note = "Не хватает золота для улучшения"
			else:
				if model.buy(item.id):
					purchase_age=0.0
					purchase_at=item_rect(i).get_center()-Vector2(0,22)
					purchase_kind="purchase"
					_cue("purchase")
					shop_note = "Куплено: %s" % item.name
				elif item.id==ShopNext.DASH_SIGIL:
					shop_note = "Печать уже действует до конца забега" if model.has_dash_sigil() else "Не хватает золота для печати"
				else: shop_note = "Покупка недоступна: проверь золото и слоты"
			return

func shop_tree_input(point:Vector2) -> void:
	if ShopTree.CLOSE.has_point(point) or ShopTree.BACK.has_point(point):
		shop_preview_id=""
		return
	for i in range(4):
		if not ShopTree.action_rect(i).has_point(point): continue
		var branch:=ShopNext.ALTERNATE if i==3 else ShopNext.STANDARD
		var expected:=mini(2,i)
		var bought:bool = model.buy(shop_preview_id) if i==0 else model.upgrade_item(shop_preview_id,expected,branch)
		if bought:
			purchase_age=0.0
			purchase_at=ShopTree.action_rect(i).get_center()-Vector2(0,22)
			purchase_kind="branch" if branch==ShopNext.ALTERNATE else "upgrade"
			shop_note="Куплено: "+str(model.shop.item_name(shop_preview_id))
			_cue("purchase")
		return

func pointer_down(id: int, point: Vector2) -> void:
	if overlay=="" and (model.boss_line>=0 or model.phases.cinematic or (model.swamp and model.swamp.locked())):
		if MarshInk.NEXT_LINE.has_point(point): next_dialogue_line()
		return
	if overlay=="hall":
		if HallInk.EXIT.has_point(point):
			clear_overlay()
			return
		var key:=HallInk.control(self,point)
		if key in ["left","right","jump"]: held[id]=key
		if key=="jump": model.hall.jump()
		return
	if overlay=="encounter":
		if EncounterInk.LEAVE.has_point(point):
			clear_overlay()
			return
		var rows: Array=model.encounter.options(model)
		for index in rows.size():
			if EncounterInk.choice(index,rows.size(),model.encounter.kind==Run.Encounter.Kind.CHESTS).has_point(point):
				choose_encounter(index)
				return
		return
	if passive_draft_active():
		passive_draft.touch_start(id,hud_safe(),point,model.passive_draft_options().size(),shop_exit_confirm)
		return
	if OutcomeInk.terminal(model.state):
		outcome.track(model.state)
		outcome.start_touch(id,hud_safe(),point)
		return
	if not in_illustrated_home() and not gutter.area.has_point(point):
		return
	if model.state=="preparing":
		if passive_draft.shop_lock<=0.0: preparation_input(point)
		return
	match overlay:
		"resume":
			if RESUME_RUN.has_point(point): resume_run()
			elif NEW_RUN.has_point(point): open_overlay("heroes")
			elif CANCEL_RUN.has_point(point): clear_overlay()
			return
		"settings":
			for i in 3:
				if difficulty_rect(i).has_point(point):
					challenge.choose(i)
					queue_redraw()
					return
			if DEBUG_SETTING.has_point(point):
				appearance.debug_hitboxes=not appearance.debug_hitboxes
				appearance.save()
				queue_redraw()
			elif GHOST_SETTING.has_point(point):
				appearance.ghost_enabled=not appearance.ghost_enabled
				appearance.save()
				queue_redraw()
			elif LAYOUT_MENU.has_point(point):
				layout_note = ""
				open_overlay("layout")
			elif AUDIO_MENU.has_point(point): open_overlay("audio")
			elif GUIDEBACK.has_point(point): clear_overlay()
			return
		"audio":
			audio_pointer(id,point)
			return
		"layout":
			if LAYBACK.has_point(point): back()
			elif layout.active_name!="": return
			elif NORMAL_MODE.has_point(point) or CLASSIC_MODE.has_point(point):
				layout.switch_to(Layout.NORMAL if NORMAL_MODE.has_point(point) else Layout.CLASSIC)
				layout_note="" if layout.save_layout()==OK else "Не удалось сохранить"
			elif SMALLER.has_point(point) or BIGGER.has_point(point):
				var delta:=10 if BIGGER.has_point(point) else -10
				if layout.resize(delta):
					layout_note="Сохранено" if layout.save_layout()==OK else "Не удалось сохранить"
				else:
					layout_note="Предел размера" if layout.percent()+delta not in range(70,161) else "Мало места. Передвинь кнопку"
			elif LAYRESET.has_point(point):
				layout.reset_defaults()
				layout_note = "Сброшено" if layout.save_layout() == OK else "Не удалось сохранить"
			elif begin_layout_drag(id,point): layout_note=""
			queue_redraw()
			return
		"heroes":
			for i in range(HERO_PICK.size()):
				if HERO_PICK[i].has_point(point): begin(i); return
			if GUIDEBACK.has_point(point): clear_overlay()
			return
		"guide":
			for i in range(GUIDE_HERO.size()):
				if GUIDE_HERO[i].has_point(point):
					guide_focus=i
					queue_redraw()
					return
			if GUIDEBACK.has_point(point): clear_overlay()
			return
		"pause":
			if PLAY.has_point(point): clear_overlay()
			elif SETTINGS.has_point(point): menu()
			return
	if model.state == "menu":
		home_art.begin_press(id,point)
		queue_redraw()
		return
	if model.state != "combat": return
	var action := at(point)
	if action == "": return
	if action.begins_with("slot_"):
		use_slot(int(action.trim_prefix("slot_")))
		return
	var previous: String=held.get(id,"")
	held[id] = action
	if previous.is_empty():
		if action=="left": press_direction(-1,id)
		elif action=="right": press_direction(1,id)
	match action:
		"jump": press_jump(id)
		"drop": model.press_down()
		"attack":
			if model.hero==Run.STATS.HUMAN: begin_human_attack(id)
			else: model.press_attack()
		"fury": model.ability(0)
		"mark": model.ability(1)
		"pause": open_overlay("pause")
		"gate": try_gate()
		"loot": use_world_action()
		"tool": use_tool()

func txt(pos: Vector2,s: String,size: int,color: Color=LIGHT) -> void:
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func middle(rect: Rect2,s: String,size: int,color: Color=LIGHT) -> void:
	draw_string(font,Vector2(rect.position.x,rect.get_center().y+size*0.34),s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,color)

func panel(rect: Rect2,c: Color=DARK,edge: Color=Color("#647687")) -> void:
	draw_rect(rect,c)
	draw_rect(rect,edge,false,1.5)

func btn(r: Rect2,label: String,accent: Color=MUTED) -> void:
	ui_face(r,Color("#233448"),Color(accent,.64),13,1)
	ui_heading(r,label,22,LIGHT)

func ui_face(r: Rect2, fill: Color, edge: Color, radius: int=13, border: int=1) -> void:
	var key := "%s:%s:%d:%d" % [fill.to_html(),edge.to_html(),radius,border]
	var skin: StyleBoxFlat = ui_styles.get(key,null)
	if skin==null:
		skin = StyleBoxFlat.new()
		skin.bg_color = fill
		skin.border_color = edge
		skin.set_corner_radius_all(radius)
		skin.set_border_width_all(border)
		skin.corner_detail = 8
		skin.anti_aliasing = true
		ui_styles[key] = skin
	draw_style_box(skin,r)

func ui_heading(r: Rect2, text: String, size: int, color: Color=LIGHT) -> void:
	draw_string(title_font,Vector2(r.position.x,r.get_center().y+size*.33),text,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,size,color)

func ui_chip(r: Rect2, text: String, accent: Color=GOLD) -> void:
	ui_face(r,Color("#1a2939"),Color(accent,.48),roundi(r.size.y*.5))
	middle(r,text,13,accent)

func ui_primary(r: Rect2, label: String, accent: Color=GOLD, size: int=23) -> void:
	ui_face(Rect2(r.position+Vector2(0,4),r.size),Color("#080e17"),Color("#080e17"),15)
	ui_face(r,accent.lightened(.11),Color("#fff0cf"),15,1)
	ui_heading(r,label,size,Color("#182231"))

func ui_divider(y: float, half: float=424.0, c: Color=Color("#44516a")) -> void:
	draw_line(Vector2(480.0-half,y),Vector2(472,y),Color(c,.68),1.0,true)
	draw_line(Vector2(488,y),Vector2(480.0+half,y),Color(c,.68),1.0,true)
	draw_polyline(PackedVector2Array([Vector2(480,y-4),Vector2(484,y),Vector2(480,y+4),Vector2(476,y),Vector2(480,y-4)]),c,1.15,true)

func ui_backdrop(stage: int=0, home: bool=false) -> void:
	draw_rect(Rect2(0,0,960,540),Color("#0c1522"))
	var layer := ["plain","cave","ice_bg","night_plain"][clampi(stage,0,3)] as String
	if tex.has(layer):
		draw_texture_rect(tex[layer],Rect2(0,0,960,540),false,Color(1.0,1.0,1.0,.62 if home else .20))
	var fade_top := Color(.045,.072,.113,.72 if home else .83)
	var fade_bottom := Color(.042,.065,.10,.95)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(960,0),Vector2(960,540),Vector2(0,540)]),PackedColorArray([fade_top,fade_top,fade_bottom,fade_bottom]))
	if home:
		for i in range(26):
			var x := fposmod(67.0*i+3.0*clock,960.0)
			var y := 34.0+fposmod(87.0*i-clock*(3.0+i%3),443.0)
			var fade := .18+.24*sin(float(i)*2.1+clock*.61)*sin(float(i)*2.1+clock*.61)
			draw_circle(Vector2(x,y),1.0+float(i%3)*.52,Color(GOLD,fade),true,-1,true)

func ui_section(eyebrow: String, title: String, hint: String, accent: Color=GOLD) -> void:
	middle(Rect2(56,15,848,24),eyebrow,14,accent)
	ui_heading(Rect2(56,40,848,50),title,35)
	middle(Rect2(56,95,848,32),hint,17,MUTED)

func painted_player_pose() -> Vector2i:
	if model.hero in [4,Run.STATS.SHIELDBEARER]: return Vector2i.ZERO
	if model.hero==2: return ButcherInk.player_pose(model,stride_turns,landing_compress)
	return HeroInk.player_pose(model,stride_turns,
		ink_move_age if ink_moving_shot==model.visual_attack_at else -1.0, ink_turned_shot==model.visual_attack_at)

func draw_home() -> void:
	home_art.paint_foreground(self,font)

func difficulty_rect(i:int)->Rect2:
	return Rect2(157+i*218,249,210,44)

func draw_settings() -> void:
	ui_backdrop(0)
	ui_section("ПАРАМЕТРЫ","Настройки","Сложность применяется со следующего забега.")
	ui_divider(122)
	draw_settings_card(LAYOUT_MENU,MOVE_OPTION,"Управление","Раскладка и размер кнопок")
	var sound_note := "Звук выключен" if appearance.muted else "Громкость · %d%%" % roundi(appearance.volume*100.0)
	draw_settings_card(AUDIO_MENU,SOUND_OPTION,"Звук и камера",sound_note)
	var d:int=challenge.selected
	for i in 3:
		var r:=difficulty_rect(i)
		ui_face(r,Color("#efc77d") if d==i else Color("#1e2932"),GOLD if d==i else MUTED,10)
		ui_heading(r,Run.Challenge.NAMES[i],19,Color("#18212a") if d==i else LIGHT)
	middle(Rect2(10,298,940,24),Run.Challenge.NOTES[d],15,LIGHT)
	middle(Rect2(50,324,860,21),"РЕКОРДЫ (5 ГЛАВ)  ·  "+Run.Challenge.NAMES[d].to_upper() if challenge.saved else "Не удалось сохранить данные",15,GOLD)
	var best:float=challenge.get_stat("time",d)
	var low:float=challenge.get_stat("low",d)
	var values:=[OutcomeInk.timer(best) if best>0 else "—",str(int(challenge.get_stat("kills",d))),str(int(challenge.get_stat("worth",d))),str(ceili(low)) if low>0 else "—"]
	for i in 4:
		var x:=96+192*i
		middle(Rect2(x,345,192,20),["Лучшая победа","Убийства","Нетворс","Мин. HP"][i],15,MUTED)
		middle(Rect2(x,366,192,22),values[i],22,LIGHT)
	ui_face(DEBUG_SETTING,Color("#1e2932"),GOLD if appearance.debug_hitboxes else MUTED,8)
	middle(DEBUG_SETTING,"Обводка всех хитбоксов  ·  "+("Вкл." if appearance.debug_hitboxes else "Выкл."),16,LIGHT)
	ui_face(GHOST_SETTING,Color("#1e2932"),BLUE if appearance.ghost_enabled else MUTED,8)
	middle(GHOST_SETTING,"Призрак лучшего забега  ·  "+("Вкл." if appearance.ghost_enabled else "Выкл."),16,LIGHT)
	middle(Rect2(28,435,904,21),ghost_setting_note(),14,BLUE if appearance.ghost_enabled else MUTED)
	btn(GUIDEBACK,"Назад")

func ghost_setting_note()->String:
	if not appearance.ghost_enabled:
		return "Используется сид лучшего прохождения пяти глав тем же героем и сложностью."
	var available:=0
	for i in HERO_PICK.size():
		if not model.ghost_trace.best(i,challenge.selected).is_empty(): available+=1
	if available==0: return "Нет записей пяти глав. Следующий забег будет на случайной карте."
	return "Записей на этой сложности: %d из %d героев. Без записи карта случайная."%[available,HERO_PICK.size()]

func ghost_picker_note(which:int)->String:
	if not appearance.ghost_enabled: return "Выбрать  ›"
	var record:Dictionary=model.ghost_trace.best(which,challenge.selected)
	if record.is_empty(): return "Случайная карта  ›"
	return "Призрак · "+OutcomeInk.timer(float(record.time))+"  ›"

func draw_settings_card(r:Rect2, icon:Texture2D, title:String, detail:String) -> void:
	ui_face(Rect2(r.position+Vector2(0,4),r.size),Color("#101820"),Color("#101820"),14)
	ui_face(r,Color("#1e2932"),Color("#636059"),14)
	var origin := r.position
	var badge := Rect2(origin+Vector2(21,19),Vector2(43,43))
	ui_face(badge,Color("#2b3439"),Color("#665746"),10)
	HudInk.icon(self,icon,badge.get_center(),28)
	txt(origin+Vector2(21,78),title,21,LIGHT)
	txt(origin+Vector2(21,99),detail,15,MUTED)
	HudInk.icon(self,HudInk.GLYPHS.right,origin+Vector2(r.size.x-27,52),18)

func apply_audio_preferences() -> void:
	var sound = get("soundscape")
	if sound!=null:
		sound.score.music = appearance.music
		sound.set_volume(appearance.volume)
		sound.set_muted(appearance.muted)

func audio_pointer(id: int, point: Vector2) -> void:
	if GUIDEBACK.has_point(point):
		back()
		return
	for i in range(AUDIO_OPTIONS.size()):
		if not AUDIO_OPTIONS[i].has_point(point): continue
		appearance.muted = i==1
		apply_audio_preferences()
		appearance.save()
		var sound = get("soundscape")
		if sound!=null and not appearance.muted: sound.cue("tap")
		return
	for i in SHAKE_OPTIONS.size():
		if SHAKE_OPTIONS[i].has_point(point):
			appearance.shake = i
			appearance.save()
			return
	if MASTER_VOLUME.has_point(point) or MUSIC_VOLUME.has_point(point):
		music_drag = MUSIC_VOLUME.has_point(point)
		audio_drag_id = id
		set_audio_volume(point.x)

func set_audio_volume(pos_x: float) -> void:
	var box: Rect2 = MUSIC_VOLUME if music_drag else MASTER_VOLUME
	var value := snappedf(clampf((pos_x-box.position.x)/box.size.x,0.0,1.0),.01)
	if music_drag: appearance.music = value
	else: appearance.volume = value
	apply_audio_preferences()

func save_audio_drag() -> void:
	if audio_drag_id==-2: return
	audio_drag_id = -2
	appearance.save()

func draw_audio_settings() -> void:
	ui_backdrop(0)
	ui_section("ПАРАМЕТРЫ","Звук и камера","Громкость музыки зависит и от общей громкости.")
	ui_divider(130)
	var section := Rect2(182,136,596,308)
	ui_face(section,Color("#162639"),Color("#48617a"),18)
	for i in range(AUDIO_OPTIONS.size()):
		var selected: bool = appearance.muted==(i==1)
		var r: Rect2 = AUDIO_OPTIONS[i]
		ui_face(r,Color("#2a3d50") if selected else Color("#1c2e41"),GOLD if selected else Color("#48617a"),13,2 if selected else 1)
		var indicator := r.position+Vector2(25,r.size.y*.5)
		draw_arc(indicator,8.0,0.0,TAU,19,GOLD if selected else MUTED,1.6,true)
		if selected: draw_circle(indicator,4.0,GOLD,true,-1,true)
		txt(r.position+Vector2(48,35),"Звук включён" if i==0 else "Без звука",20,GOLD if selected else LIGHT)
	draw_gain(MASTER_VOLUME,"Общая",appearance.volume)
	draw_gain(MUSIC_VOLUME,"Музыка",appearance.music)
	middle(Rect2(206,330,548,38),"Тряска камеры при ударе",18,LIGHT)
	for i in SHAKE_OPTIONS.size():
		var active: bool = appearance.shake==i
		var box: Rect2 = SHAKE_OPTIONS[i]
		ui_face(box,Color("#2a3d50") if active else Color("#1c2e41"),GOLD if active else MUTED,10)
		middle(box,["Выкл.","Слабая","Сильная"][i],17,GOLD if active else LIGHT)
	btn(GUIDEBACK,"Назад")

func draw_gain(box: Rect2,caption: String,vol: float) -> void:
	txt(Vector2(223,box.position.y+32),"%s   %d%%" % [caption,roundi(vol*100)],18,MUTED if appearance.muted else LIGHT)
	var track := Rect2(box.position+Vector2(0,20),Vector2(box.size.x,9))
	ui_face(track,Color("#0d1a2b"),Color("#53697f"),5)
	if vol>.005: ui_face(Rect2(track.position,Vector2(track.size.x*vol,track.size.y)),Color("#cba269"),Color("#ecd5a7"),5)
	draw_circle(track.position+Vector2(track.size.x*vol,4.5),9.2,GOLD,true,-1,true)

func hero_accent(i:int)->Color:
	return [Color("#ffa28e"),FX.ICE_EDGE,BUTCHER_ACCENT,ShieldInk.ACCENT,HumanInk.ACCENT][i]

func draw_hero_picker() -> void:
	ui_backdrop(0)
	ui_section("ПОДГОТОВКА","Выбери героя","Эксперимент с порталом перенёс Человека в чужой мир. Теперь у него две формы.")
	for i in HERO_PICK.size():
		var box:Rect2=HERO_PICK[i]
		var at:=box.position
		var data:Dictionary=Run.STATS.HEROES[i]
		var accent:=hero_accent(i)
		var locked:=not hero_unlocks.available(i)
		ui_face(box,Color("#263449") if i==hero_focus else Color("#142232"),Color(accent,.95 if i==hero_focus else .4),14,2)
		var feet:=at+Vector2(88,121)
		var tint:=Color("#9aa4ac") if locked else Color.WHITE
		var region:int=[1,2,3,1,0][i]
		var landscape:Texture2D=tex[HallInk.BACKGROUNDS[region]]
		var scene_box:=Rect2(at+Vector2(7,8),Vector2(162,114))
		var crop:=Vector2(landscape.get_size())
		crop.x=minf(crop.x,crop.y*scene_box.size.aspect())
		var source:=Rect2((Vector2(landscape.get_size())-crop)*.5,crop)
		draw_texture_rect_region(landscape,scene_box,source,Color(tint,.54 if locked else .86))
		MarshInk.fade(self,scene_box,Color("#17233126"),Color("#111c2c88"))
		Venom.glow(self,feet-Vector2(0,45),138,124,accent,.22)
		draw_texture_rect(HallInk.DECKS[region],Rect2(feet-Vector2(77,1),Vector2(154,13)),false,tint)
		Venom.glow(self,feet,86,10,Color("#0c101b"),.85)
		if i==4:
			HumanInk.paint(self,feet,1,8 if sin(clock*1.6)<0 else 0,106)
		elif i==3: ShieldInk.paint(self,feet,98,1,tint,0,false,false,clock)
		elif i==2: ButcherInk.paint(self,feet,105,1,tint,ButcherInk.loop_pose(ButcherInk.IDLE,clock/1.76))
		else: hero_actor(data.sprite,feet,102,1,tint,Vector4i.ZERO,1,Vector2.ONE,HeroInk.loop_pose(data.sprite,HeroInk.IDLE,clock*.68))
		ui_heading(Rect2(at+Vector2(2,132),Vector2(172,30)),data.name,15 if i==1 else 18,LIGHT)
		for j in 2:
			var line:String=data.skills[j]
			if locked: line=["Победи босса",["в Шахте","в Ледяной пещере","на Ночной равнине","в Шахте"][i]][j]
			middle(Rect2(at+Vector2(2,162+24*j),Vector2(172,24)),line,15,MUTED)
		var button:=Rect2(at+Vector2(9,224),Vector2(158,43))
		if locked: middle(button,"Закрыто",16,MUTED)
		else: ui_primary(button,ghost_picker_note(i),accent,14)
	btn(GUIDEBACK,"Назад")

func draw_resume() -> void:
	var stage: int = saved_run.stage + int(saved_run.portal)
	ui_backdrop(stage,true)
	ui_face(Rect2(174,65,612,420),Color("#142235"),Color(GOLD,.74),22)
	ui_chip(Rect2(373,87,214,28),"СОХРАНЁННЫЙ ЗАБЕГ")
	ui_heading(Rect2(190,122,580,52),"Ядовитое болото" if saved_run.get("swamp",false) else ("Шахта" if stage==1 else Run.World.NAMES[stage]),32)
	var hero: String = Run.STATS.HEROES[saved_run.hero].name
	middle(Rect2(190,177,580,30),"%s  ·  Ур. %d  ·  %s" % [hero,saved_run.level,Run.Challenge.NAMES[saved_run.difficulty]],19)
	var hint := "Выбор пассивки перед локацией" if saved_run.portal else "С начала локации"
	middle(Rect2(190,208,580,30),hint if checkpoint_ok else "Не удалось восстановить забег",16,GOLD)
	ui_primary(RESUME_RUN,"Продолжить")
	btn(NEW_RUN,"Новый забег")
	middle(Rect2(185,385,590,26),"Выбор героя заменит сохранение.",15,MUTED)
	btn(CANCEL_RUN,"Назад")

func draw_pause() -> void:
	draw_rect(Rect2(0,0,960,540),Color(.032,.052,.086,.78))
	ui_face(Rect2(287,68,386,316),Color("#142235"),Color(GOLD,.74),22,1)
	ui_chip(Rect2(418,81,124,25),"ЗАБЕГ",GOLD)
	ui_heading(Rect2(304,108,352,48),"Пауза",32)
	middle(Rect2(311,151,338,25),("Ядовитое болото" if model.swamp else Run.World.NAMES[model.stage]),16,MUTED)
	ui_primary(PLAY,"Продолжить",GOLD)
	btn(SETTINGS,"В меню")
	middle(Rect2(288,350,384,26),"Продолжение с начала локации" if checkpoint_ok else "Не удалось сохранить забег",15,MUTED)

func strip(r: Rect2,n: float,total: float,c: Color) -> void:
	draw_rect(r,Color("#18212a"))
	draw_rect(Rect2(r.position,Vector2(r.size.x*clampf(n/maxf(total,0.01),0.0,1.0),r.size.y)),c)
	draw_rect(r,Color("#71808a"),false,1)

func actor(sprite: String, feet: Vector2, height: float, facing: int, tint: Color, pulse: float=0.0, running: bool=false) -> void:
	actor_transform(feet,0,Vector2(facing*(1+pulse),1-pulse))
	var dest := Rect2(-height*0.5,-height,height,height)
	if running and tex.has(sprite + "_run"):
		var frame := int(clock*9.0) % 4
		draw_texture_rect_region(tex[sprite + "_run"],dest,Rect2(frame*64,0,64,64),tint)
	elif tex.has(sprite): draw_texture_rect(tex[sprite],dest,false,tint)
	else:
		var col := RED if sprite == "hunter" else Color("#81b19b")
		draw_colored_polygon(PackedVector2Array([Vector2(-height*.36,-3),Vector2(-height*.23,-height*.65),Vector2(0,-height*.95),Vector2(height*.27,-height*.65),Vector2(height*.32,-3)]),col*tint)
	actor_transform(Vector2.ZERO)

func actor_shadow(point: Vector2, width: float, opacity: float) -> void:
	actor_transform(point,0,Vector2(1,.17))
	draw_circle(Vector2.ZERO,width,Color(.045,.054,.070,opacity),true,-1,true)
	actor_transform(Vector2.ZERO)

# Scale around the existing sole pivot, never the player or collision geometry.
const FURY_INK_SCALE := 0.92
const FURY_INK_TINT := Color(1.0, 0.66, 0.61, 1.0)

func player_ink_scale() -> float:
	return FURY_INK_SCALE if model.hero==0 and model.fury>0.0 else 1.0

func hero_actor(sprite: String, feet: Vector2, height: float, facing: int, tint: Color, poses: Vector4i, upper_face: int, deform: Vector2 = Vector2.ONE, ink_pose: Vector2i = Vector2i(0,0)) -> void:
	var ink_id := HeroInk.key(sprite,ink_pose.x)
	if ink_pose.x>HeroInk.ATTACK and not tex.has(ink_id):
		ink_pose=Vector2i(HeroInk.ATTACK,ink_pose.y) if sprite=="archer" or HeroInk.is_basic_clip(ink_pose.x) else Vector2i(HeroInk.IDLE,0)
		ink_id=HeroInk.key(sprite,ink_pose.x)
	if tex.has(ink_id):
		var face_dir := upper_face if ink_pose.x>=HeroInk.ATTACK else facing
		actor_transform(feet,0.0,Vector2(face_dir,1)*deform)
		draw_texture_rect_region(tex[ink_id],HeroInk.destination(sprite,height),HeroInk.source(sprite,ink_pose),tint,false,true)
		actor_transform(Vector2.ZERO)
		return
	var scale_px := height/74.0
	var dest := Rect2(-65*scale_px,-89*scale_px,144*scale_px,96*scale_px)
	var legs_id := sprite+"_legs"
	var body_id := sprite+"_body"
	if not tex.has(body_id) or not tex.has(legs_id):
		actor(sprite,feet,height,facing,tint)
		return
	actor_transform(feet,0.0,Vector2(facing,1)*deform)
	draw_texture_rect_region(tex[legs_id],dest,Motion.cell(Vector2i(poses.x,poses.y),Motion.HERO_CELL),tint)
	var upper_offset := Vector2.ZERO
	if poses.w==2 and poses.y==1:
		upper_offset.y = -2.7*absf(cos(poses.x*TAU/8.0))*scale_px
	actor_transform(feet+upper_offset,0.0,Vector2(upper_face,1)*deform)
	draw_texture_rect_region(tex[body_id],dest,Motion.cell(Vector2i(poses.z,poses.w),Motion.HERO_CELL),tint)
	actor_transform(Vector2.ZERO)

func boss_actor(e: Dictionary, feet: Vector2, tint: Color) -> void:
	var face_boss: int = e.facing
	var row := 0
	var frame := Motion.phase(model.elapsed*3.0)
	if float(e.get("rooted",0.0))>0.0 or float(e.get("stun",0.0))>0.0: frame = 0
	elif e.get("falling",false):
		row = 3
		frame = 2
	elif not is_nan(float(e.get("ladder_exit",NAN))):
		row = 3
		frame = 4+posmod(floori(feet.y/7.0),4)
	elif absf(float(e.get("motion_vx",0.0)))>1.0:
		row = 1
		frame = Motion.phase(feet.x*.13*face_boss)
	var upper_row := row
	var upper_frame := frame
	if e.wind>0.0:
		var draw := 1.0-FX.timer_part(e.wind,e.windup)
		upper_row = 2
		upper_frame = 5 if draw<.32 else (6 if draw<.66 else 0)
		face_boss = e.aim
	elif float(e.get("boss_cast_timer",0.0))>0.0:
		upper_row = 2
		upper_frame = clampi(1+floori((1.0-FX.timer_part(e.boss_cast_timer,.34))*7.0),1,7)
		face_boss = e.aim
	var palette := Color(.72,.86,1.26)*tint
	if Run.DrowBoss.hasted(model,e): palette=palette.lerp(Color("#b2f6ff"),.33+.13*sin(clock*15))
	hero_actor("archer",feet,WorldInk.height(e.h),face_boss,palette,Vector4i(frame,row,upper_frame,upper_row),face_boss,Vector2.ONE,HeroInk.boss_pose(e,model.elapsed))

func boss_telegraph(e: Dictionary) -> void:
	if e.boss_mode=="rain":
		Run.DrowBoss.warning(self,e)
		return
	if e.boss_mode=="gust":
		var start:=Vector2(e.x-cam,e.y-35)
		draw_line(start,start+Vector2(e.aim*372,0),Color(.45,.87,1,.19),62)

		return
	var world_origin: Vector2 = model.foe_center(e)
	var target: Vector2 = e.aim_point
	var delta := target-world_origin
	if delta.length_squared()<1e-4: return
	var volley: bool = e.get("boss_mode","aim")=="volley"
	var t := 1.0-FX.timer_part(e.wind,e.windup)
	var origin := world_origin-Vector2(cam,0)
	var beams := [-.20,0.,.20] if volley else [0.]
	for angle in beams:
		var end := world_origin+delta.rotated(angle)
		var clip: float = model.segment_limit(world_origin,end)
		var trace := delta.rotated(angle)*clip
		var distance := trace.length()
		if distance<1.0: continue
		var direction := trace/distance
		var color := FX.ICE_EDGE if volley else Color("#ffb27b")
		var opacity := .34+.59*t
		var count := clampi(ceili(distance/17.0),1,36)
		for j in range(count):
			var start := origin+trace*float(j)/count
			var stop := start+direction*minf(8.5,distance/count*.80)
			draw_line(start,stop,Color(color,opacity),lerpf(1.0,2.4,t),true)
		if clip>.99:
			draw_arc(origin+trace,6.0-t*2.0,0.0,TAU,12,Color(color,opacity*.8),1.6,true)
	var r := 4.0+6.0*t
	Venom.bloom(self,origin,r*1.8+5,Color(FX.ICE_EDGE,.25+.25*t))
	draw_circle(origin,r*.55,Color(FX.ICE_CORE,.59+.38*t),true,-1,true)

func foe_ink_feet(e:Dictionary)->Vector2:
	var frost:=FX.root_part(e,Run.FROST_ROOT)
	var bob:=(sin(clock*5+float(e.home)*.11)*2.6+sin(clock*2.7+float(e.home))*.9) if e.hover>0 and frost<=0.0 else 0.0
	if e.style=="bolt" and e.wind>0 and frost<=0.0: bob-=10.0*sin(PI*clampf(float(e.wind/e.windup),0.0,1.0))
	var recoil:=sin(clampf(float(e.flash)/.17,0,1)*PI)*(-2.2*float(e.facing))
	return Vector2(e.x+recoil,e.y-model.foe_hover(e)+bob)

func player_pose_deform()->Vector2:
	return Vector2.ONE if model.hero==2 else Motion.landing_scale(landing_compress)*player_ink_scale()

func creep_picture(feet:Vector2,facing:int,atlas:Texture2D,dest:Rect2,src:Rect2,tint:Color)->void:
	actor_transform(feet,0,Vector2(facing,1))
	if src.has_area(): draw_texture_rect_region(atlas,dest,src,tint,false,true)
	else: draw_texture_rect(atlas,dest,false,tint)
	actor_transform(Vector2.ZERO)

func seeker_actor(e: Dictionary, feet: Vector2, tint: Color) -> void:
	var direction: int = e.facing
	var pose:=HeroInk.loop_pose("hunter",HeroInk.IDLE,model.elapsed*.68)
	var fallback:=Vector4i(0,0,0,0)
	if absf(e.motion_vx)>1.0 or e.falling:
		pose=HeroInk.loop_pose("hunter",HeroInk.RUN,absf(e.x)*.012)
		fallback=Vector4i(Motion.phase(absf(e.x)*.12),1,0,1)
	var cast:Dictionary=e.get("mine_cast",{})
	if cast.get("moving",false):
		direction=e.aim
		pose=Vector2i(HeroInk.THRUST,HeroInk.HUNTER_CONTACT)
		for j in 3:
			var tip:=feet+Vector2(-direction*(7+j*3),-17-j*8)
			draw_line(tip-Vector2(direction*(27-j*4),-2),tip,Color(1.0,.22,.21,.65-j*.13),2.0,true)
	elif e.wind>0.0:
		direction=e.aim
		var progress:=1.0-clampf(float(e.wind/e.windup),0.0,1.0)
		var clip:=HeroInk.MARK if e.boss_mode=="rupture" else (HeroInk.THRUST if e.boss_mode=="blood_dash" else HeroInk.ATTACK)
		pose=HeroInk.preparation(HeroInk.HUNTER_CONTACT,progress,clip)
		fallback=Vector4i(0,0,clampi(floori(progress*4),0,3),2)
	elif e.boss_cast_timer>0.0:
		direction=e.aim
		var age:=Run.Mine.SWING_ART-float(e.boss_cast_timer)
		var clip:=HeroInk.MARK if e.boss_mode=="rupture" else (HeroInk.THRUST if e.boss_mode=="blood_dash" else HeroInk.ATTACK)
		pose=HeroInk.recovery("hunter",HeroInk.HUNTER_CONTACT,age/Run.Mine.SWING_ART,clip)
		fallback=Vector4i(0,0,clampi(3+floori(age/Run.Mine.SWING_ART*4),3,7),2)
		if clip!=HeroInk.MARK: hunter_trail(feet,direction,age+.024,clip)
	var style_tint:=Color(1.0,.62,.56) if Run.Mine.enraged(e) else Color(.91,.82,.84)
	hero_actor("hunter",feet,WorldInk.height(e.h),direction,style_tint*tint,fallback,direction,Vector2.ONE,pose)

func seeker_telegraph(e: Dictionary) -> void:
	var x: float = e.x-cam
	var begin: float = x-e.aim*18.0
	var end: float = x+e.aim*(float(e.range)+9.0)
	var p:=1.0-clampf(float(e.wind/e.windup),0.0,1.0)
	var color: Color = Run.Mine.ENRAGED if Run.Mine.enraged(e) else Run.Mine.TELL
	if e.boss_mode=="rupture":
		var site:=Vector2(e.aim_point)-Vector2(cam,3)
		var arc:=PackedVector2Array()
		for n in 33:
			var angle:=TAU*n/32.0
			arc.append(site+Vector2(cos(angle)*Run.Mine.RUNE_RADIUS,sin(angle)*8))
		draw_polyline(arc,Color("#ff6268",.62+.36*p),2.5,true)
		for side:int in [-1,1]:
			var edge:=site+Vector2(side*(Run.Mine.RUNE_RADIUS-16.0*p),0)
			draw_line(edge-Vector2(0,7),edge+Vector2(0,3),Color("#ffd6bf"),2.0,true)
		return
	if e.boss_mode=="blood_dash" and e.has("mine_cast"):
		end=float(e.mine_cast.end)-cam
		var last:=Vector2(x,e.y-5)
		for n in range(1,11):
			var wx:=lerpf(e.x,float(e.mine_cast.end),n/10.0)
			var floor_delta:float=model.floor_y_at(wx)-model.floor_y_at(e.x)
			var rise:=floor_delta if absf(e.y-model.floor_y_at(e.x))<.1 else 0.0
			var at:=Vector2(wx-cam,e.y+rise-5)
			draw_line(last,at,Color(color,.4+.5*p),3.0,true)
			if n%3==0:
				draw_line(at-Vector2(e.aim*7,6),at,Color("#ffdbb3"),2.0,true)
			last=at
		return
	draw_rect(Rect2(minf(begin,end),e.y-9,absf(end-begin),8),Color(color,.16+.24*p))
	draw_line(Vector2(begin,e.y-5),Vector2(end,e.y-5),Color(color,.50+.45*p),2.3,true)
	draw_line(Vector2(end,e.y-5),Vector2(end,e.y-13),Color(color,.59+.38*p),2.0,true)

func enemy_actor(e: Dictionary, feet: Vector2, tint: Color) -> void:
	if e.get("reflection",false):
		var pose := "attack" if e.wind>0 else ("run" if absf(e.motion_vx)>1 else "idle")
		GhostInk.paint(self,{"hero":model.hero,"sprite":e.sprite,"feet":feet,"face":e.facing,
			"pose":pose,"time":model.elapsed},Color(.83,.64,1.35,.93)*tint)
		return
	if e.style=="night_butcher":
		NightPainter.actor(self,e,feet,tint)
		return
	if e.style=="seeker_boss":
		seeker_actor(e,feet,tint)
		return
	if e.style=="archer_boss":
		boss_actor(e,feet,tint)
		return
	var atlas:Texture2D=tex.get(str(e.sprite)+"_motion")
	var h:=WorldInk.height(e.h)
	var facing:int=e.aim if e.wind>0 or e.charge_timer>0 else e.facing
	var ground_body:=CreepInk.ground(e)
	if atlas==null:
		var still:Texture2D=tex.get(e.sprite)
		if ground_body and still!=null:
			creep_picture(feet,facing,still,CreepInk.static_rect(e.sprite,h),Rect2(),tint)
		else:
			actor(e.sprite,feet,h,facing,tint)
		return
	var f:=Motion.foe_frames(e,model.elapsed)
	creep_picture(feet,facing,atlas,CreepInk.atlas_rect(e.sprite,h,f,atlas,ground_body),Motion.cell(f,Motion.FOE_CELL),tint)

func hunter_trail(pos: Vector2,dir: int,age: float,clip:int=HeroInk.ATTACK) -> void:
	if age<.016 or age>.13: return
	var t := clampf((age-.016)/.114,0.0,1.0)
	var alpha := sin(t*PI)*.83
	if clip==HeroInk.THRUST:
		var tip:=pos+Vector2(dir*lerpf(32.0,56.0,t),-40.0-2.0*t)
		draw_line(tip-Vector2(dir*19,0),tip,Color(1.0,.62,.40,alpha*.6),2.3,true)
		draw_line(tip-Vector2(dir*9,-1),tip,Color(1.0,.91,.72,alpha),1.2,true)
		return
	var ascending:=clip==HeroInk.UPPERCUT
	var leading := lerpf(.70,-1.15,t) if ascending else lerpf(-1.65,.91,t)
	var trail_dir:float=-1.0 if ascending else 1.0
	var origin := pos+Vector2(dir*1,-38)
	var ribbon := PackedVector2Array()
	for i in range(10):
		var q := float(i)/9
		var ang := leading-trail_dir*lerpf(1.02,0.0,q)
		var rr := lerpf(36,51,q) if ascending else lerpf(47,64,q)
		ribbon.append(origin+Vector2(cos(ang)*dir*rr,sin(ang)*rr))
	for i in range(9,-1,-1):
		var q := float(i)/9
		var ang := leading-trail_dir*lerpf(1.02,0.0,q)
		var rr := (lerpf(36,51,q) if ascending else lerpf(47,64,q))-sin(q*PI)*6.5-.15
		ribbon.append(origin+Vector2(cos(ang)*dir*rr,sin(ang)*rr))
	draw_colored_polygon(ribbon,Color(1.0,.62,.40,alpha))
	for i in range(5,9):
		draw_line(ribbon[i],ribbon[i+1],Color(1.0,.91,.72,alpha),1.6,true)

func impact_sparks(position: Vector2,life: float,color: Color) -> void:
	var age := .46-life
	if age<0.0 or age>.11: return
	var t := age/.11
	var n := 5
	for i in range(n):
		var a := i*TAU/n+float(posmod(roundi(position.y),9))*.1
		var normal := Vector2(cos(a),sin(a))
		draw_line(position+normal*(3+t*12),position+normal*(8+t*15),Color(color,1.0-t),1.8,true)

func _draw() -> void:
	if overlay=="hall":
		HallInk.draw(self)
		return
	if model.state=="preparing":
		if passive_draft_active(): passive_draft.draw(self)
		else: draw_shop()
		return
	if model.state=="menu":
		match overlay:
			"resume": draw_resume()
			"settings": draw_settings()
			"audio": draw_audio_settings()
			"layout":
				draw_rect(gutter.area,Color("#0c1522"))
				ui_backdrop(0,true)
				ui_face(Rect2(12,6,936,120),Color("#152438"),Color("#607e98"),17)
				for mode in [Layout.NORMAL,Layout.CLASSIC]:
					var box:=NORMAL_MODE if mode==Layout.NORMAL else CLASSIC_MODE
					var chosen:bool=layout.profile==mode
					ui_face(box,GOLD if chosen else Color("#233448"),GOLD if chosen else MUTED,12)
					ui_heading(box,"Обычный" if mode==Layout.NORMAL else "Классический",19,Color("#172135") if chosen else LIGHT)
				btn(LAYRESET,"Сбросить")
				ui_primary(LAYBACK,"Готово",GOLD,20)
				ui_heading(Rect2(26,70,190,48),BUTTON_NAMES[layout.selected],20,LIGHT)
				btn(SMALLER,"−")
				btn(BIGGER,"+")
				middle(Rect2(287,70,86,48),"%d%%"%layout.percent(),19,GOLD)
				middle(Rect2(445,70,490,48),layout_note if layout_note!="" else "Выбери кнопку или перетащи её",16,GOLD if layout_note!="" else MUTED)
				draw_controls(true)
				ui_face(hud_control_rect(layout.selected),Color("#f8c46b16"),GOLD,13,3)
			"guide": draw_guide()
			"heroes": draw_hero_picker()
			_: draw_home()
		return
	var saved_cam := cam
	var saved_lift := camera_lift
	if overlay=="" and model.state=="combat":
		var offset := battle.offset(appearance.shake)
		cam += offset.x
		camera_lift += offset.y
	draw_world()
	_world_draw_y=0.0
	draw_set_transform(Vector2.ZERO)
	if model.state=="combat" and overlay=="" and model.encounter.wave==0 and model.elapsed>=model.encounter.message_until:
		battle.arrival(self)
	if model.state=="combat": draw_low_health()
	# Final world pass: nothing in the scene can obscure collision ink; HUD stays on top.
	if appearance.debug_hitboxes: DebugHitboxInk.draw(self)
	cam = saved_cam
	camera_lift = saved_lift
	if model.state!="combat":
		outcome.draw(self)
		return
	if model.boss_line>=0 or model.phases.dialogue_ready():
		MarshInk.dialogue(self)
		if overlay=="pause": draw_pause()
		return
	if model.swamp and model.swamp.locked():
		MarshInk.overlay(self)
		if overlay=="pause": draw_pause()
		return
	if model.phases.cinematic:
		draw_seeker_transition()
		if overlay=="pause": draw_pause()
		return
	draw_hud()
	if overlay=="encounter":
		EncounterInk.modal(self)
		return
	EncounterInk.banner(self)
	if model.dive_ready>model.elapsed:
		var lock:=Rect2(Vector2(257,80)+hud_left_offset(),Vector2(144,31))
		ui_face(lock,Color("#101b29dd"),MUTED,7)
		middle(lock,"Падение  %.1f с"%(model.dive_ready-model.elapsed),15,LIGHT)
	if model.hero==4 and model.human.note_left>0: middle(Rect2(110,125,740,35),model.human.notice,17,GOLD)
	if not model.phases.cinematic and not (model.swamp and model.swamp.locked()): draw_controls()
	if model.swamp: MarshInk.overlay(self)
	if overlay=="pause": draw_pause()

func draw_seeker_transition() -> void:
	var region:Rect2=gutter.area
	draw_rect(Rect2(region.position,Vector2(region.size.x,57)),Color("#0c121c"))
	draw_rect(Rect2(region.position.x,region.end.y-62,region.size.x,62),Color("#0c121c"))
	var phase=model.phases
	var title:String=phase.interlude_title()
	ui_heading(Rect2(210,10,540,36),"Сикер · Вторая фаза" if title.is_empty() else title,24,LIGHT)
	if title.is_empty() and phase.age>=phase.DROP_START:
		middle(Rect2(170,region.end.y-52,620,42),"Пол шахты обрушивается",19,GOLD)

func stat_seconds(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".",",")+" с"

func guide_descriptions(i:int) -> Array:
	if i==4: return [["Пинок оглушает и открывает спину.","Вторая форма призывает убитого врага.","Цена призыва — 35 HP и 65 маны."],["Меняет форму. КД в обе стороны — 20 с.","Удерживай атаку для заряда до ×4.","Вторая форма стреляет энергией."]]
	match i:
		0:
			return [
				["Ускоряет бег и атаки, даёт +%d%% к урону" % roundi((Run.FURY_DAMAGE-1.0)*100),"обычного удара.","Убийство восстанавливает 8% макс. HP."],
				["Через %s наносит %d урона по зоне." % [stat_seconds(Run.MARK_DELAY),Run.MARK_DAMAGE],"Ещё %d с помеченные враги получают" % int(Run.MARK_DURATION),"на %d%% больше урона от твоих атак." % roundi(Run.MARK_BONUS*100)]]
		1:
			return [
				["Наводится на видимого врага. Урон: %d." % Run.FROST_DAMAGE,"Сковывает на %s, но враг всё ещё" % stat_seconds(Run.FROST_ROOT),"может атаковать."],
				["Урон 250, +70 за ранг.","За дальность до +35% урона.","20% шанс удвоить урон."]]
		2:
			return [
				["Отправляет крюк вперёд и подтягивает","первого задетого врага к Мяснику.","Преграда остановит цепь."],
				["Широкий взмах тесаком поражает","врагов перед Мясником. Подтяни врага","хуком и ударь вблизи."]]
		_:
			return [
				["Бьёт по врагам впереди и оглушает обычных",
				"противников на 0,55 с. Боссы и мини-боссы",
				"получают урон, но продолжают атаку."],
				["На 1,8 с снижает урон от врагов на 40%.",
				"С рангом растёт защита. Во время стойки",
				"можно двигаться и атаковать."]]

func draw_guide() -> void:
	ui_backdrop(1)
	ui_section("ПОЛЕВОЙ СПРАВОЧНИК","Гайд","С каждым уровнем оба умения растут до VI ранга. Точки под кнопкой показывают ранг.")
	ui_divider(126)
	for i in range(GUIDE_HERO.size()):
		var tab:Rect2=GUIDE_HERO[i]
		var active:=guide_focus==i
		var col:=hero_accent(i)
		ui_face(tab,Color("#28394a") if active else Color("#172536"),Color(col,.9 if active else .39),13,2 if active else 1)
		middle(tab,Run.STATS.HEROES[i].name,18,col if active else MUTED)
	var data:Dictionary=Run.STATS.HEROES[guide_focus]
	var descriptions:=guide_descriptions(guide_focus)
	var hue:=hero_accent(guide_focus)
	for j in range(2):
		var r:=Rect2(56+438*j,198,410,178)
		ui_face(r,Color("#203043"),Color(hue,.55),15)
		txt(r.position+Vector2(18,34),data.skills[j],22,LIGHT)
		txt(r.position+Vector2(18,60),"%d маны  ·  Ранг I" % int(data.cost[j]),16,hue)
		draw_line(r.position+Vector2(18,74),r.position+Vector2(392,74),Color(hue,.32),1,true)
		for k in range(descriptions[j].size()):
			txt(r.position+Vector2(18,101+k*24),descriptions[j][k],16,MUTED)
	middle(Rect2(56,396,848,24),"У лестницы нажми «Подъём». На настиле или лестнице ↓ сбрасывает на ярус ниже.",16,LIGHT)
	middle(Rect2(56,423,848,23),"Отойди подальше от вражеской стоянки, чтобы прервать погоню.",15,MUTED)
	btn(GUIDEBACK,"Назад")

func draw_shop_asset(path: String,p:Vector2,width: float) -> bool:
	if path.is_empty(): return false
	if not shop_art_cache.has(path):
		shop_art_cache[path]=load(path) as Texture2D if ResourceLoader.exists(path) else null
	var art:=shop_art_cache[path]
	if art==null: return false
	var size:=art.get_size()*width/maxf(art.get_width(),art.get_height())
	draw_texture_rect(art,Rect2(p-size*.5,size),false)
	return true

func ui_item_icon(id: String, p: Vector2, width: float=26.0) -> void:
	if model.next_shop:
		var tier: int=maxi(1,model.shop.item_tier(id))
		var branch: String=model.shop.item_branch(id)
		if draw_shop_asset(ShopNext.icon_path(id,tier,ShopNext.STANDARD if branch.is_empty() else branch),p,width): return
	var icon_id := "item_"+id
	if tex.has(icon_id):
		draw_texture_rect(tex[icon_id],Rect2(p-Vector2.ONE*width*.5,Vector2.ONE*width),false)
		return
	var c := GOLD
	draw_set_transform(p,0.0,Vector2.ONE*(width/24.0))
	match id:
		ShopNext.DASH_SIGIL:
			var tone:Color=[Color("#f38572"),Color("#98daf7"),Color("#b8d687"),ShieldInk.ACCENT,HumanInk.ACCENT][model.hero]
			var rune:=PackedVector2Array([Vector2(-10,0),Vector2(-3,-8),Vector2(5,-9),Vector2(10,-1),Vector2(3,8),Vector2(-5,9)])
			draw_colored_polygon(rune,tone.darkened(.63))
			draw_polyline(rune+PackedVector2Array([rune[0]]),tone,1.3,true)
			for x in [-4,1]:
				draw_polyline(PackedVector2Array([Vector2(x-1,-3),Vector2(x+2,0),Vector2(x-1,4)]),tone.lightened(.14),1.6,true)
		"edge":
			draw_colored_polygon(PackedVector2Array([Vector2(-6,5),Vector2(-4,-2),Vector2(9,-10),Vector2(8,-4),Vector2(-1,5)]),Color("#e9d1a0"))
			draw_line(Vector2(-4,3),Vector2(6,-6),Color("#f9eabe"),1.5,true)
			draw_line(Vector2(-8,0),Vector2(-1,7),c,2.4,true)
			draw_line(Vector2(-5,5),Vector2(-9,9),Color("#c79565"),3,true)
		"heart":
			draw_circle(Vector2(-4,-3),5.0,Color("#ed8e7c"),true,-1,true)
			draw_circle(Vector2(4,-3),5.0,Color("#ed8e7c"),true,-1,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-9,-2),Vector2(9,-2),Vector2(0,9)]),Color("#ed8e7c"))
			draw_line(Vector2(-6,-5),Vector2(-3,-6),Color("#ffd098"),1.6,true)
		"well":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-11),Vector2(7,-3),Vector2(5,7),Vector2(0,10),Vector2(-6,6),Vector2(-8,-3)]),Color("#83b7e5"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-11),Vector2(2,-2),Vector2(0,10),Vector2(-5,2)]),Color("#c7e4f6"))
		"ward":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(9,-7),Vector2(8,3),Vector2(0,10),Vector2(-8,3),Vector2(-9,-7)]),Color("#b28a68"))
			draw_line(Vector2(0,-7),Vector2(0,6),Color("#fae2ad"),2.0,true)
			draw_line(Vector2(-4,-2),Vector2(4,-2),Color("#fae2ad"),2.0,true)
		"hunter_badge":
			draw_circle(Vector2.ZERO,9,Color("#d8ad77"),true,-1,true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-7),Vector2(4,0),Vector2(0,7),Vector2(-4,0)]),Color("#754e4c"))
		_:
			draw_line(Vector2(-5,0),Vector2(5,0),MUTED,1.8,true)
	draw_set_transform(Vector2.ZERO)

func draw_shop() -> void:
	MenuInk.shop(self)
	if not shop_preview_id.is_empty(): ShopTree.paint(self,shop_preview_id)
	if purchase_age<.85: expansion_motion.play(self,purchase_kind,purchase_at,purchase_age)
	if shop_exit_confirm:
		draw_rect(Rect2(0,0,960,540),Color(.04,.06,.085,.88))
		ui_face(Rect2(215,151,530,248),Color("#1c2a39"),GOLD,20)
		ui_heading(Rect2(235,174,490,49),"Выйти из забега?",29)
		middle(Rect2(235,226,490,44),"Продолжение с выбора пассивки, до покупок." if checkpoint_ok else "Не удалось сохранить забег",17,MUTED)
		ui_primary(SHOP_EXIT_STAY,"Остаться",GOLD,20)
		btn(SHOP_EXIT_QUIT,"В меню")

func draw_props(lift:Dictionary={}) -> void:
	var wood := WoodInk.for_stage(model.stage)
	var decks: Array = model.scaffolds()
	var rocks: Array = model.rocks()
	for prop in model.props():
		var x: float = prop.x-cam
		var h: float = prop.h
		var w: float = prop.w
		var id: String = prop.sprite
		if MineLiftInk.replacement(id,lift): continue
		if id == "prop_timber_support" and wood.has(id): w *= WoodInk.POST_WIDTH_SCALE
		if x+w*0.5 < gutter.area.position.x-4 or x-w*0.5 > gutter.area.end.x+4: continue
		var r := Rect2(x-w/2.0,prop.y-h,w,h)
		if OptionalRoutesInk.draw(self,id,r): continue
		var art := wood.get(WoodInk.prop_key(model.stage,id),tex.get(id)) as Texture2D
		if not art: continue
		if id in PropContact.DRESSING:
			r = prop_contact.seat(r,id,Vector2(prop.x,prop.y),model.stage,Run.FLOOR,decks,rocks)
		if model.stage==1 and prop.x>=model.world.crossing(1).left+model.world.crossing(1).span():
			r.position.y+=model.world.crossing(1).descent
		if id == "prop_lantern":
			var pulse := .08+.026*sin(clock*2.7+float(prop.x)*.017)
			Venom.glow(self,r.get_center(),h*3.6,h*3.25,Color(1.0,.65,.34),pulse*2.35)
		draw_texture_rect(art,r,false)

func paint_terrain(scroll:float)->void:
	var stop:float=model.world.rolling(model.stage).sections[0].start
	if scroll>=stop: return
	if model.stage==0:
		ForestInk.terrain(self,scroll,stop,tex.get("grass"),tex.get("underlay_plain"))
	elif model.stage==1:
		CaveInk.terrain(self,scroll,stop,tex.get("cave_tile"),tex.get("underlay_cave"))
	elif model.stage==2:
		IceInk.terrain(self,scroll,stop,tex.get("ice_floor"))
	elif model.stage==3:
		NightInk.terrain(self,scroll,tex["night_grass"],tex["underlay_night"],stop)

func draw_world() -> void:
	if model.swamp:
		_world_draw_y=-62.0+sin(model.elapsed*95)*model.swamp.shake*22*appearance.shake
		actor_transform(Vector2.ZERO)
		MarshInk.paint(self)
		if not model.swamp.dialogue_ready():
			ToolInk.world(self,gutter.area)
			draw_projectiles_and_hero()
		MarshInk.surface(self)
		_world_draw_y=0
		actor_transform(Vector2.ZERO)
		return
	var wood := WoodInk.for_stage(model.stage)
	var ice: bool = model.stage==2
	var icicle:Dictionary=model.optional_ice_icicle() if ice and model.has_method("optional_ice_icicle") else {}
	var timed:Dictionary=model.optional_timed_room()
	var timed_panels:Array=model.timed_room_panels()
	var fork:Dictionary=model.world.fork_layout(model.stage)
	var fork_ice:Array=model.fork_ice_states()
	var bridge:Dictionary=model.optional_ice_bridge() if ice and model.has_method("optional_ice_bridge") else {}
	var lift:Dictionary=model.optional_mine_lift() if model.stage==1 and model.has_method("optional_mine_lift") else {}
	var night:bool=model.stage==3
	var altar:Dictionary=BloodAltarInk.snapshot(model)
	var bg := "night_plain" if night else ("ice_bg" if ice else ("plain" if model.stage==0 else "cave"))
	var bounds:Rect2=gutter.area
	var challenge:=ArenaChallengeInk.frame(ArenaChallengeInk.snapshot(model),cam,bounds,camera_lift)
	var margin:=maxf(0,-bounds.position.x)
	if night and not model.world.entry_variant(model.stage):
		draw_set_transform(bounds.position,0,bounds.size/BOARD)
		NightInk.background(self,cam,model.width())
		draw_set_transform(Vector2.ZERO)
	elif tex.has(bg):
		# The far background traverses only a fraction of camera travel.
		var drift := (cam/maxf(1.,model.width()-960))*112.0
		draw_texture_rect(tex[bg],Rect2(bounds.position-Vector2(drift,0),bounds.size+Vector2(112,0)),false)
	else:
		draw_rect(Rect2(0,0,960,540),Color("#384f5c"))
		draw_rect(Rect2(0,311,960,100),Color("#586551"))
		draw_rect(Rect2(0,374,960,55),Color("#54624b"))
	var variant:int=model.world.entry_variant(model.stage)
	var pilot = REGION_INK[model.stage] if not variant and model.stage<REGION_INK.size() else null
	var layout_region := Run.World.region_layout(model.stage) if not variant else null
	if pilot: pilot.distant(self,cam)
	Weather.sky(self,bounds)
	battle.air(self,bounds)
	expansion_motion.weather(self,model.stage,cam,model.elapsed)
	_world_draw_y=camera_lift
	draw_set_transform(Vector2(0,_world_draw_y))
	TerrainInk.paint_rear(self,bounds)
	HallInk.scenery(self)
	TimedIceRoomInk.rear(self,timed,cam,bounds)
	Run.World.Waysides.draw(self,model.stage,model.world.waysides(model.stage),cam,bounds)
	PathForkInk.backdrop(self,fork,ice,cam,bounds)
	MineSecretRoomInk.draw(self,model.world.secret_room_layout(model.stage),cam,bounds)
	if night and not variant: NightInk.structures(self,cam)
	if pilot: pilot.structures(self,cam)
	draw_props(lift)
	var hut_x:float=model.world.cabin(model.stage)-cam
	if hut_x>bounds.position.x-320 and hut_x<bounds.end.x+320: CabinInk.paint(self,model,cam,clock,hut_x)
	expansion_motion.scenery(self,model.stage,cam,model.elapsed,model.width(),model.floor_y_at)
	var floor_y: float = Run.FLOOR
	var path=model.world.crossing(model.stage)
	TerrainInk.paint(self,bounds)
	path.paint(self,cam,expansion_motion)
	var basin=model.world.short_gap(model.stage)
	if basin: basin.paint(self,cam,expansion_motion)
	for r in model.rocks():
		var rr: Rect2 = r
		rr.position.x -= cam
		if ice: draw_texture_rect(TerrainInk.ICE_ROCK,rr,false)
		else: draw_texture_rect(TerrainInk.ROCK,PropContact.rock_rect(rr,false),false)
	for r in model.ladders():
		# Authored ladders already draw behind the ground, which seats their feet.
		if layout_region and layout_region.is_ladder(r): continue
		var rr: Rect2 = r
		rr.position.x -= cam
		if rr.end.x < -margin or rr.position.x > 960+margin: continue
		if not wood.is_empty():
			var n := maxi(1,roundi(rr.size.y/46.0))
			for i in range(n):
				draw_texture_rect(wood[WoodInk.ladder_piece(i,n)],WoodInk.ladder_rect(rr,i,n),false)
		elif tex.has("ladder"):
			var segments := maxi(1,roundi(rr.size.y/46.0))
			var section := rr.size.y/segments
			for i in range(segments):
				var piece := "ladder_single" if segments==1 else ("ladder_top" if i==0 else ("ladder_bottom" if i==segments-1 else "ladder_middle"))
				draw_texture_rect(tex.get(piece,tex["ladder"]),Rect2(rr.position+Vector2(2,section*i),Vector2(rr.size.x-4,section+.25)),false)
		else:
			draw_line(rr.position+Vector2(6,0),rr.position+Vector2(6,rr.size.y),Color("#ac8857"),4)
			draw_line(rr.position+Vector2(rr.size.x-6,0),rr.end-Vector2(6,0),Color("#ac8857"),4)
			for i in range(ceili(rr.size.y/15.0)): draw_line(rr.position+Vector2(6,i*15),rr.position+Vector2(rr.size.x-6,i*15),Color("#b89262"),3)
	if pilot: pilot.decks(self,cam)
	for r in model.scaffolds():
		if model.timed_room.contains_deck(r): continue
		if not fork.is_empty() and r in fork.decks: continue
		if basin and r==basin.deck(): continue
		if not bridge.is_empty() and r==bridge.rect: continue
		if not lift.is_empty() and r==lift.deck: continue
		if model.stage==0 and not variant and r==Run.World.Forest.DECK: continue
		if model.stage in [1,2,3] and layout_region and layout_region.is_deck(r): continue
		var rr: Rect2 = r
		rr.position.x -= cam
		if rr.end.x < -margin or rr.position.x > 960+margin: continue
		if rr.size.x>=92 and posmod(hash([model.world.run_seed,r.position,"deck-art"]),3)!=0:
			HallInk.deck(self,rr)
			continue
		var deck := "ice_scaffold" if ice and tex.has("ice_scaffold") else ("scaffold_deck" if tex.has("scaffold_deck") else "scaffold")
		var sections := WoodInk.deck_sections(model.stage,rr.size.x) if not wood.is_empty() else maxi(1,roundi(rr.size.x/(140.0 if deck=="ice_scaffold" else 120.0)))
		var stepx := rr.size.x/sections
		if not wood.is_empty():
			for i in range(sections):
				draw_texture_rect(wood.scaffold_deck,Rect2(rr.position+Vector2(stepx*i,0),Vector2(stepx,WoodInk.deck_height(model.stage))),false)
		elif tex.has(deck):
			for i in range(sections): draw_texture_rect(tex[deck],Rect2(rr.position+Vector2(stepx*i,0),Vector2(stepx,24.0 if deck=="ice_scaffold" else (16.0 if deck=="scaffold_deck" else 62.0))),false)
		else: panel(rr,Color("#805c3d"),Color("#cba776"))
	IceSlideInk.draw(self,model.world.ice_slide_layout(model.stage),cam,bounds)
	mine_lift_ink.surface(self,lift,cam,BOARD.x)
	if model.stage==1: PathForkInk.mine(self,fork,cam,bounds,swing_ink)
	for tile:Dictionary in fork_ice: ice_bridge_ink.surface(self,tile,cam,bounds)
	swing_ink.surface(self,model.optional_swing(),cam,bounds)
	CrumbleSlopeInk.surface(self,model.optional_crumble(),cam,bounds)
	ice_bridge_ink.surface(self,bridge,cam,bounds)
	TimedIceRoomInk.surfaces(self,timed,timed_panels,cam,bounds,ice_bridge_ink)
	arena_challenge_ink.surface(self,challenge)
	LootInk.objects(self,bounds)
	blood_altar_ink.surface(self,altar,cam,BOARD.x)
	if model.mana_well.present:
		var well:Vector2=model.mana_well.foot-Vector2(cam,0)
		if well.x>=-65 and well.x<=1025:
			var used:float=model.mana_well.used_at
			expansion_motion.well(self,well,model.elapsed-used if used>=0 else -1.0,model.elapsed)
	if model.stage<Run.World.NAMES.size()-1 and (model.stage!=2 or path.pit()): draw_gate(model.floor_y_at(model.gate_x()))
	var world_lights: Array = model.world.lights(model.stage) if model.world.has_method("lights") else []
	if model.stage==1 and path.descent>0:
		world_lights=world_lights.duplicate(true)
		for light in world_lights:
			if light.x>=path.left+path.span(): light.y+=path.descent
	draw_set_transform(Vector2.ZERO)
	if margin>0:
		var dim:=Color(Color("#0d1424"),AmbientLighting.darkness(model.stage))
		draw_rect(Rect2(-margin,0,margin,540),dim)
		draw_rect(Rect2(960,0,margin,540),dim)
	ambient_lighting.paint(self,world_lights,model.stage,cam,model.p,clock,_world_draw_y)
	draw_set_transform(Vector2(0,_world_draw_y))
	if (model.stage==1 and model.world.crossing(1).descent>0) or (model.stage==3 and model.phases.hunt_near(model)):
		model.phases.draw_chamber_wall(self,bounds)
	Weather.near(self,bounds)
	ice_bridge_ink.warning(self,bridge,cam,bounds)
	TimedIceRoomInk.warnings(self,timed_panels,cam,bounds,ice_bridge_ink)
	for tile:Dictionary in fork_ice: ice_bridge_ink.warning(self,tile,cam,bounds)
	ice_icicle_ink.draw(self,icicle,cam,BOARD.x)
	blood_altar_ink.spark(self,altar,cam,BOARD.x)
	arena_challenge_ink.signals(self,challenge)
	LootInk.warnings(self,bounds)
	HallInk.entrance(self)
	EncounterInk.world(self)
	ToolInk.world(self,bounds)
	for m in model.marks:
		var center := Vector2(m.x-cam,m.y-6)
		var progress := 1.0-FX.timer_part(float(m.timer),.28 if m.hit else Run.MARK_DELAY)
		FX.ground_mark(self,center,m.radius,progress,m.hit)
	CreepCombatInk.pools(self)
	EliteInk.field(self,model.elites,model.elapsed,cam)
	model.phases.draw(self)
	if model.boss_line>=0 or model.phases.dialogue_ready(): return
	for e in model.foes:
		var x: float = e.x-cam
		if x < -110-margin or x > 1070+margin: continue
		var visibility:float=model.phases.appearance_alpha(e)
		if visibility<=.01: continue
		var frost := FX.root_part(e,Run.FROST_ROOT)
		var mark := FX.timer_part(float(e.get("marked",0.0)),float(e.get("mark_total",Run.MARK_DURATION)))
		var toe := foe_ink_feet(e)-Vector2(cam,0)
		var ink_h:=WorldInk.height(e.h)
		var tint := Color("#adf0ff") if frost>0.0 else (Color("#b6edff") if e.chill>0 else Color.WHITE)
		if e.flash>0.0: tint = tint.lerp(Color(1.55,1.30,1.36),clampf(float(e.flash)/.17,0.0,1.0))
		var boss: bool = e.get("is_boss",false)
		var miniature: bool = e.get("mini_boss",false)
		if miniature and frost<=0.0:
			tint=tint*Color("#ffe0bd" if e.style=="charge" else "#e2d9bf")
		if model.hide_guide(e): pass
		elif e.style=="night_butcher": NightPainter.area(self,e)
		elif e.wind>0 and e.style=="seeker_boss": seeker_telegraph(e)
		elif e.wind>0 and e.style=="archer_boss": boss_telegraph(e)
		elif CreepCombatInk.before_actor(self,e,toe): pass
		elif e.wind>0:
			var reach: float = float(e.range)
			if miniature: reach=(172.0 if model.stage==0 else 185.0) if e.style=="charge" else reach+9.0
			var start := x-12 if e.aim > 0 else x-reach
			draw_rect(Rect2(start,e.y-5,reach+12,4),Color("#f5a85a"))
			if e.style == "charge":
				for i in range(4):
					var dust := Vector2(x-e.aim*(19+i*7),e.y-3-i*2-sin(clock*32+i)*3.0)
					draw_circle(dust,2+i*.55,Color(.94,.76,.53,.6))
			elif e.style == "bolt":
				Venom.bloom(self,toe-Vector2(0,ink_h*.46),16+6*sin(clock*19),Color(.95,.83,.50,.76))
			if not miniature: txt(toe-Vector2(4,ink_h+40),"!",22,GOLD)
		var ground_body:=CreepInk.ground(e)
		var climbing:=not is_nan(float(e.get("ladder_exit",NAN)))
		if e.has("leap_origin"):
			var leap_floor_y:float=model.floor_y_at(e.x)
			var leap_lift:=clampf((leap_floor_y-float(e.y))/Run.Night.Leap.HEIGHT,0.,1.)
			actor_shadow(Vector2(x,leap_floor_y-1),ink_h*lerpf(.31,.22,leap_lift),lerpf(.22,.10,leap_lift))
		elif not e.get("falling",false) and not (ground_body and climbing):
			actor_shadow(Vector2(x,e.y-1),ink_h*.31,.22)
			if ground_body: actor_shadow(Vector2(x,e.y+.45),ink_h*.23,.32)
		tint.a*=visibility
		enemy_actor(e,toe,CreepCombatInk.actor_tint(e,tint))
		if model.phases.cinematic: continue
		EliteInk.body(self,e,toe,ink_h,model.elapsed,_world_draw_y)
		if frost>0.0: FX.root_feet(self,toe-Vector2(0,1),maxf(19.0,ink_h*.31),frost)
		var bar_w := 105.0 if boss else 74.0
		var bar_clearance:=CreepInk.bar_offset(e.sprite,ink_h,tex.get(str(e.sprite)+"_motion")) if ground_body else ink_h+9.0
		var bar := Rect2(x-bar_w*.5,toe.y-bar_clearance,bar_w,8 if boss else 7)
		if e.get("peaceful",false):
			var mark_at:=bar.get_center()
			draw_circle(mark_at,7,Color("#142d2b"))
			draw_arc(mark_at,4,0,TAU,16,Color("#8cebb5"),2,true)
		else: strip(bar,e.hp,e.max_hp,GOLD if miniature else (FX.ICE_EDGE if boss else RED))
		if float(e.get("stun",0.0))>0:
			StunInk.paint(self,bar.get_center()+Vector2(0,-14+_world_draw_y),model.elapsed,e.stun)
			draw_set_transform(Vector2(0,_world_draw_y))
		FX.status_badge(self,bar.position+Vector2(-11,3.5),mark,false)
		FX.status_badge(self,bar.position+Vector2(bar_w+11,3.5),frost,true)
		EliteInk.badge(self,e,bar.position+Vector2(bar_w+29,3.5))
		if boss:
			var danger := ""
			if model.hide_guide(e): pass
			elif e.wind>0 and e.boss_mode=="rupture": danger="Разрыв"
			elif e.wind>0 and e.boss_mode=="blood_dash": danger="Кровавый рывок"
			elif e.wind>0 and e.boss_mode=="rain": danger="Град стрел"
			elif e.wind>0 and e.boss_mode=="gust": danger="Порыв"
			elif e.wind>0.0 and e.style=="night_butcher": danger=Run.Night.LABEL.get(e.boss_mode,"")
			elif e.wind>0.0 and e.style=="seeker_boss": danger = "Яростный удар" if Run.Mine.enraged(e) else "Замах"
			elif e.wind>0.0 and miniature: danger = "Рывок" if e.style=="charge" else "Удар когтями"
			elif e.wind>0.0: danger = "Шквал" if e.boss_mode=="volley" else "Прицел"
			if not danger.is_empty():
				var warning_color:Color=GOLD if miniature else (Run.Mine.TELL if e.style=="seeker_boss" else FX.ICE_CORE)
				middle(Rect2(x-85,bar.position.y-25,170,23),danger,16,warning_color)
	draw_projectiles_and_hero()

func draw_projectiles_and_hero() -> void:
	var path=model.world.crossing(model.stage)
	var basin=null if model.swamp else model.world.short_gap(model.stage)
	for bolt in model.bolts:
		var b: Vector2 = bolt.pos-Vector2(cam,0)
		var vel: Vector2 = bolt.vel.normalized()
		if bolt.get("kind","")=="toxic":
			var hook:bool=bolt.source.style=="butcher"
			var src:=Rect2(630,945,304,302) if hook else Rect2(945,1040,301,110)
			actor_transform(b,vel.angle()+PI)
			draw_texture_rect_region(MarshInk.ART,Rect2(-21,-20,42,42) if hook else Rect2(-27,-9,54,18),src)
			actor_transform(Vector2.ZERO)
			continue
		if bolt.get("kind","")=="night_chain": continue # Draw over the hero so the catch is visible.
		elif bolt.get("kind","")=="drow_rain": Run.DrowBoss.arrow(self,bolt)
		elif bolt.get("kind","")=="creep_spit": CreepCombatInk.spit(self,bolt)
		elif bolt.get("kind","")=="creep_feather": CreepCombatInk.feather(self,bolt)
		elif bolt.get("kind","")=="gust":
			Venom.glow(self,b,96,98,FX.ICE_EDGE,.24)
			for j in 3:
				var at:=b-vel*(35+j*13)
				draw_arc(at,40,vel.angle()-1.24,vel.angle()+1.24,18,Color(.62,.95,1,1-j*.26),5-j,true)
		elif bolt.get("kind","")=="ice_boss":
			var c := FX.ICE_EDGE if bolt.get("volley",false) else Color("#d4e4ff")
			Venom.glow(self,b,40,40,c,.43)
			var length := 33.0 if bolt.get("volley",false) else 42.0
			draw_line(b,b-vel*length,Color(c,.54),3.7,true)
			var side := Vector2(-vel.y,vel.x)*4.0
			draw_colored_polygon(PackedVector2Array([b+vel*9.0,b+side,b-vel*6.0,b-side]),FX.ICE_CORE)
		else:
			draw_circle(b,7,Color("#92e09a"))
			draw_line(b,b-vel*19.0,Color("#9fe4a9"),3,true)
	for a in model.arrows:
		if a.get("shot_kind","")=="snap":
			var orb:Vector2=a.pos-Vector2(cam,0)
			HumanInk.shot(self,orb,a.vel,model.elapsed)
			continue
		if a.get("shot_kind","")=="volley":
			FX.volley_arrow(self,Vector2(a.pos)-Vector2(cam,0),a.vel)
			continue
		if float(a.get("root_seconds",0.0))>0.0:
			FX.frost_arrow(self,a,frost_trails,cam)
			continue
		var b: Vector2 = a.pos-Vector2(cam,0)
		var dir_arrow: Vector2 = a.vel.normalized()
		draw_line(b,b-dir_arrow*25.0,Color("#f0e2b3"),2.6,true)
		draw_line(b,b+dir_arrow*4.0,Color("#faffff"),3.2,true)
	for puff in boot_dust:
		var t := 1.0-FX.timer_part(puff.life,.19)
		var c := dust_tone(.39*(1.0-t))
		for i in range(3):
			var q: Vector2 = puff.pos-Vector2(cam+puff.dir*t*(7.0+5.0*i),2.8+t*4.0+i)
			draw_circle(q,1.25+i*.42+t*.48,c,true,-1,true)
	GhostInk.draw(self)
	var pos: Vector2 = model.p-Vector2(cam,0)
	ActionInk.motion(self,pos,hero_accent(model.hero))
	var dir: int = model.face
	if model.fury>0.0:
		actor_transform(pos,0.0,Vector2.ONE*WorldInk.SCALE*player_ink_scale())
		FX.fury_aura(self,Vector2.ZERO,dir,model.elapsed,model.fury,model.fury_duration(model.skill_ranks[0]))
		actor_transform(Vector2.ZERO)
	if model.hero==1 and model.archer_release>0.0 and model.visual_attack_kind in ["frost","volley"]:
		actor_transform(pos,0.0,Vector2.ONE*WorldInk.SCALE)
		FX.bow_glint(self,Vector2.ZERO,model.visual_attack_face,model.visual_attack_kind=="frost",1.-FX.timer_part(model.archer_release,Run.ARCHER_DRAW))
		actor_transform(Vector2.ZERO)
	var tint := Color(1,1,1,.6) if model.immunity>0 and sin(clock*38)>0 and not (model.swamp and model.swamp.locked()) else Color.WHITE
	if model.chill_left>0: tint*=Color.WHITE.lerp(Color(.46,.79,1.0),minf(1,model.chill_left*3))
	if basin and (basin.inside(model.p.x) or basin.return_fx>0): path=basin
	if not model.swamp and (((path.bridge() and not path.ready_to_walk()) or path==basin) and path.inside(model.p.x)):
		var drop:=smoothstep(4,90,model.p.y-Run.FLOOR)
		tint.a=1.0-drop
		for i in 5:
			var streak:=pos+Vector2((i-2)*9,-55-9*sin(i))
			draw_line(streak,streak-Vector2(0,drop*63),Color(.76,.83,1,.4*drop),2)
	elif path.return_fx>0:
		var age:float=1-path.return_fx/.42
		tint=Color(1.0,.48+age*.52,.48+age*.52,smoothstep(0,.55,age))
		pos.y-=22*pow(1-age,2)
		draw_arc(pos,12+age*38,PI,TAU,24,Color(1,.55,.37,1-age),3,true)
	var frames := Motion.hero_frames(model,stride_turns)
	if model.grounded: actor_shadow(pos-Vector2(0,1),WorldInk.height(20),.27)
	var ink_pose:=painted_player_pose()
	var ink_dir:=ButcherInk.facing_for(model,ink_pose) if model.hero==2 else HeroInk.facing_for(model,ink_pose)
	if model.hero==4: HumanInk.live(self,pos,tint)
	elif model.hero==Run.STATS.SHIELDBEARER:
		var age: float = model.elapsed-model.visual_attack_at
		var duration: float = model.visual_attack_duration
		var striking := duration>0.0 and age>=0.0 and age<duration
		var swing := sin(PI*clampf(age/maxf(.001,duration),0,1)) if striking else 0.0
		ShieldInk.paint(self,pos,WorldInk.height(81),model.visual_attack_face if striking else dir,
			tint,stride_turns,absf(model.v.x)>10.0,not model.grounded,model.elapsed,swing,
			striking and model.visual_attack_kind=="shield_bash",model.shield_guarding())
	elif model.hero==2:
		ButcherInk.paint(self,pos,WorldInk.height(81),ink_dir,tint,ink_pose,ActionInk.stance(model))
		ButcherInk.chain(self)
	else:
		var ink_scale := player_ink_scale()
		if ink_scale != 1.0:
			tint *= FURY_INK_TINT # Retain the hit-flash alpha and the painted shading.
		hero_actor(model.hero_data().sprite,pos,WorldInk.height(81)*ink_scale,dir,tint,frames,ink_dir,Motion.landing_scale(landing_compress)*ActionInk.stance(model),ink_pose)
	for enemy in model.foes:
		if enemy.get("mist_life",0.0)>0: Venom.fog(self,enemy,true)
	for bolt in model.bolts:
		if bolt.get("kind","")=="night_chain": NightPainter.chain(self,bolt)
	if model.hero==0 and HeroInk.is_basic_clip(ink_pose.x):
		var age: float = model.elapsed-model.visual_attack_at
		actor_transform(pos,0.0,Vector2.ONE*WorldInk.SCALE*player_ink_scale())
		hunter_trail(Vector2.ZERO,ink_dir,age-HeroInk.hunter_windup(model.visual_attack_duration)*.58,ink_pose.x)
		actor_transform(Vector2.ZERO)
	for fx in model.effects:
		var origin: Vector2 = fx.pos-Vector2(cam,0)
		if fx.kind=="dissolve":
			if not model.swamp: battle.dissolve(self,fx,origin)
			continue
		if fx.kind=="xp": expansion_motion.reward(self,origin+Vector2(0,34),.76-float(fx.life))
		if fx.kind=="hurt": expansion_motion.play(self,"hit",origin+Vector2(0,58),.46-float(fx.life))
		if fx.kind=="loot_gold": expansion_motion.reward(self,origin+Vector2(0,12),.76-float(fx.life))
		if CreepCombatInk.effect(self,fx,origin): continue
		if fx.kind=="dive_wave":
			ActionInk.wave(self,origin,fx.life,hero_accent(model.hero))
			var wave_age:=1.0-float(fx.life)/.32
			for i in 12:
				var shard:=Vector2((i-5.5)*18*wave_age,-sin(PI*wave_age)*(14+7*(i%4)))
				draw_line(origin+shard,origin+shard*.85,Color(GOLD,1-wave_age),3,true)
			continue
		if fx.kind=="gear_dash":
			var to: Vector2=fx.to-Vector2(cam,0)
			var strength:=clampf(float(fx.life)/.19,0.0,1.0)
			var color:=Color(hero_accent(model.hero),strength*.36)
			draw_line(origin,to,color,5.0,true)
			draw_line(origin-Vector2(0,6),to-Vector2(0,6),Color(color,strength*.19),2.0,true)
			draw_line(origin+Vector2(0,8),to+Vector2(0,8),Color(1.0,.90,.63,strength*.26),2.0,true)
			continue
		if fx.kind=="mark_burst":
			# Thin, brief ring distinguishes the passive from a second manual Mark.
			var progress := 1.0-clampf(float(fx.life)/.38,0.,1.)
			var radius := Run.Passives.BURST_RADIUS*sqrt(progress+.0001)
			draw_arc(origin,radius,0.,TAU,32,Color(1.,.26,.31,(1.-progress)*.8),2.3,true)
			continue
		if fx.kind in ["blood_apply","frost_hit"]:
			FX.skill_impact(self,origin,fx.life,float(fx.get("duration",.42 if fx.kind=="frost_hit" else .40)),fx.kind=="frost_hit")
			continue
		if fx.kind == "dust":
			var elapsed := 1.0-clampf(float(fx.life)/.32,0.0,1.0)
			for i in range(5):
				var dust := origin+Vector2((i-2)*12*elapsed,-4.0-i*elapsed*3)
				var tint_dust := dust_tone(.55*(1.0-elapsed))
				draw_circle(dust,lerpf(2.,6.,elapsed),tint_dust)
			continue
		var boosted: bool = fx.kind=="damage" and fx.get("boosted",false)
		if fx.kind=="damage":
			if fx.get("shot_kind","")=="volley":
				FX.volley_hit(self,origin,fx.get("shot_dir",Vector2.RIGHT),1.-FX.timer_part(fx.life,.46))
			else:
				impact_sparks(origin,fx.life,FX.MARK_CORE if boosted else Color("#ffe6b2"))
		var positive: bool = fx.kind in ["xp","heal","mana","mana_well","loot_gold","loot_potion"]
		var c := FX.MARK_CORE if boosted else LIGHT
		var label := "%d · в спину"%fx.amount if fx.get("backstab",false) else str(fx.amount)
		if fx.get("backstab",false): c=GOLD
		match fx.kind:
			"loot_gold": c = GOLD; label = "+%d" % fx.amount
			"loot_potion": c = Color("#98d6ef"); label = "+ Зелье"
			"xp": c = GOLD; label = "+%d XP" % fx.amount
			"heal": c = Color("#98e59c"); label = "+%d HP" % fx.amount
			"mana": c = BLUE; label = "+%d MP" % fx.amount
			"mana_well": c = BLUE; label = "Мана восстановлена"
			"hurt": c = RED
		battle.number(self,fx,origin,label,c,positive)
	ToolInk.reticle(self)
	if model.rupture_left>0:
		var blood_pos:Vector2=model.p-Vector2(cam,0)
		draw_arc(blood_pos-Vector2(0,5),23,-PI/2,-PI/2+TAU*model.rupture_left/4.0,36,Color("#ff4859"),3,true)
		txt(blood_pos-Vector2(62,107),"Разрыв %.1f • стой" % model.rupture_left,15,Color("#ff8484"))
	if StunInk.visible(maxf(model.night_stun_left,model.dive_stun)):
		var body_scale:=player_pose_deform()*WorldInk.SCALE
		var cue:=StunInk.anchor(model.p,cam,_world_draw_y,model.hero,ink_dir,body_scale)
		# Above terrain, lighting, actors and damage text, but below normal HUD panels.
		StunInk.paint(self,cue,model.elapsed,maxf(model.night_stun_left,model.dive_stun))
		actor_transform(Vector2.ZERO)

func dust_tone(alpha: float) -> Color:
	if model.stage==2: return Color(.68,.87,.96,alpha)
	if model.stage==1: return Color(.63,.67,.67,alpha)
	return Color(.89,.80,.62,alpha)

func draw_gate(floor_y: float) -> void:
	var x: float = model.gate_x()-cam
	if x < gutter.area.position.x-100 or x > gutter.area.end.x+100: return
	var edge := GOLD if model.gate_open() else Color("#8293a0")
	var r := Rect2(x-78,floor_y-169,156,169)
	if tex.has("gate"): draw_texture_rect(tex["gate"],r.grow_individual(10,6,10,0),false)
	else: draw_colored_polygon(PackedVector2Array([r.position+Vector2(0,35),r.position+Vector2(35,0),r.position+Vector2(121,0),r.position+Vector2(156,35),r.end,Vector2(r.position.x,r.end.y)]),Color("#524943"))
	draw_arc(Vector2(x,floor_y-86),58.5,PI,TAU,28,edge,5,true)
	var mouth:=PackedVector2Array([Vector2(x-56,floor_y),Vector2(x-56,floor_y-86)])
	for k in range(1,25):
		var angle:=PI+PI*k/24
		mouth.append(Vector2(x,floor_y-86)+Vector2(cos(angle)*56,sin(angle)*54))
	mouth.append(Vector2(x+56,floor_y))
	draw_colored_polygon(mouth,Color("#142228") if model.gate_open() else Color("#2c333b"))
	if model.gate_open():
		Venom.glow(self,Vector2(x,floor_y-72),100,138,GOLD,.42)
	for dx in [-44,-22,0,22,44]:
		if not model.gate_open(): draw_line(Vector2(x+dx,floor_y-84),Vector2(x+dx,floor_y),edge,3)

var blood_edges: ImageTexture

static func blood_strength(hp:float, maximum:float, clock:float)->float:
	if maximum<=0.0 or hp<=0.0: return 0.0
	var ratio:=hp/maximum
	var intensity:=smoothstep(0.0,.30,.30-ratio)
	var pulse:=smoothstep(0.0,.15,.15-ratio)*sin(clock*TAU*1.12)
	return intensity*(.60+.08*pulse)

static func blood_mask()->Image:
	# Two soft lobes, strongest at the corners. The middle stays transparent.
	var mask:=Image.create(256,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		var corner:=pow(absf(y/95.0*2.0-1.0),2.0)
		for x in 64:
			var depth:=x/(255.0*(.155+.075*corner))
			var alpha:=pow(maxf(0.0,1.0-depth),2.3)*(.83+.17*corner)
			var color:=Color(.76,.015,.065,alpha)
			mask.set_pixel(x,y,color)
			mask.set_pixel(255-x,y,color)
	return mask

func draw_low_health() -> void:
	var strength:=blood_strength(model.hp,model.max_hp,model.elapsed)
	if strength<=0.0: return
	if blood_edges==null: blood_edges=ImageTexture.create_from_image(blood_mask())
	draw_texture_rect(blood_edges,gutter.area,false,Color(1,1,1,strength))

func draw_hud() -> void:
	HudInk.vitals(self)
	ToolInk.hud(self)

func draw_controls(edit: bool=false) -> void:
	HudInk.battle_controls(self,edit)
