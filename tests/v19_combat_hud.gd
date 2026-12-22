extends SceneTree
# A full Arena draw and touch sequence (not a fake model) on standard and notched landscape.
const INK=preload("res://game/hud_ink.gd")
var checks:=0
var errors:=PackedStringArray()
var draws:=0

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		errors.append(what)
		push_error(what)

func finger(a,rc:Rect2,down:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=5
	e.position=a.get_global_transform_with_canvas()*rc.get_center()
	e.pressed=down
	a._input(e)

func tap(a,rc:Rect2) -> void:
	finger(a,rc,true)
	finger(a,rc,false)

func key(a,k:Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	a._input(e)

func frame(a) -> void:
	a.queue_redraw()
	await process_frame
	await process_frame

func exercise() -> void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func(): draws+=1)
	ck(INK.pool_string(400.91)=="400" and INK.pool_string(17.2)=="17","Pool render strings contain the current amount only")
	var paths:Dictionary={}
	for h in 3:
		for i in 2:
			var tex:Texture2D=INK.skill_icon(h,i)
			paths[tex.resource_path]=true
			ck(tex.get_size()==Vector2(128,128),"Imported skill art is native sized")
	ck(paths.size()==6,"Six independently painted abilities across all three characters")
	var cnt:=0
	for window in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=window
		await process_frame
		await process_frame
		var view:=root.get_visible_rect()
		# Deliberately both vertical and left notches on the simulated 20:9 device.
		var safe:Rect2=view if cnt==0 else view.grow_individual(-145,-15,-13,-9)
		a.layout_view(view,safe)
		for h in 3:
			var m=a.model
			m.start(h,113)
			a.clear_overlay()
			m.points=3
			m.shop.add_gold(9999)
			m.shop.buy("health_potion")
			m.shop.buy("health_potion")
			m.shop.buy("mana_potion")
			m.shop.buy("edge")
			m.shop.buy("ward")
			m.hp=m.max_hp-160
			m.mana=m.max_mana-140
			ck(a.hud_safe().encloses(a.hud_action_rect("pause")) and a.hud_safe().encloses(a.hud_action_rect("upgrade")),"Notch-safe top right controls")
			for n in ["left","right","jump","fury","mark","attack"]:
				var rect:Rect2=a.hud_control_rect(n)
				ck(a.hud_safe().encloses(rect) and a.at(rect.get_center())==n,"Touch/display agree in configured safe viewport: "+n)
			for i in 2:
				ck(a.at(a.equipment_rect(i).get_center())=="" and a.at(a.slot_rect(i).get_center())=="slot_%d"%i,"Passive and usable inventory target separation")
			await frame(a)
			var before:float=m.hp
			tap(a,a.slot_rect(0))
			ck(m.hp>before and m.shop.stack_count(0)==1,"Visible stack taps heal once")
			var u:Rect2=a.hud_action_rect("upgrade")
			tap(a,u)
			ck(a.overlay=="upgrade","Glyph with points opens actual upgrade menu")
			a.clear_overlay()
			m.points=0
			ck(a.at(u.get_center())=="","Upgrade glyph has no invisible hit target when no free point")
			var pause:Rect2=a.hud_action_rect("pause")
			tap(a,pause)
			ck(a.overlay=="pause","Pause plate remains usable")
			a.clear_overlay()
			var move:Rect2=a.hud_control_rect("right")
			finger(a,move,true)
			ck(a.held.get(5)=="right","Movement glyph holds actual input")
			finger(a,move,false)
			m.mana=m.max_mana
			key(a,KEY_Q)
			ck(m.cooldowns[0]>0,"Keyboard still casts the shown skill")
			await frame(a)
			m.mana=0
			m.cooldowns[0]=0
			m.night_stun_left=.6
			await frame(a)
			tap(a,a.hud_control_rect("attack"))
			ck(m.hit_cd==0,"Stunned hero's visible attack control cannot deal damage")
		cnt+=1
	ck(draws>=18,"Actual Arena drew all three HUDs and control states")
	print("v19 combat HUD: %d checks, %d failures."%[checks,errors.size()])
	a.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
