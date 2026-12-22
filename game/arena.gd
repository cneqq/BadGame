extends Node2D

const Run = preload("res://game/run_model.gd")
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
	"jump":Rect2(583,450,81,69),"fury":Rect2(673,450,78,69),
	"mark":Rect2(760,450,78,69),"attack":Rect2(847,440,92,81),
	"pause":Rect2(904,15,39,39),"upgrade":Rect2(704,15,184,40),
}
var model = Run.new()
var tex: Dictionary = {}
var font := ThemeDB.fallback_font
var clock := 0.0
var cam := 0.0
var held: Dictionary = {}
var overlay := ""
var opaque_controls := false

func _ready() -> void:
	get_tree().quit_on_go_back = false
	for filename in ["hunter","hunter_run","plain","grass","rock","creature_moth","creature_ram","creature_mole","creature_bird","creature_toad"]:
		var path := "res://assets/%s.svg" % filename
		if ResourceLoader.exists(path): tex[filename] = load(path)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: back()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		held.clear()
		if model != null and model.state == "combat" and overlay == "": overlay = "pause"

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed: pointer_down(event.index,event.position)
		else: held.erase(event.index)
	elif event is InputEventScreenDrag:
		pointer_drag(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: pointer_down(-1,event.position)
		else: held.erase(-1)
	elif event is InputEventMouseMotion and held.has(-1):
		pointer_drag(-1,event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			back()
			return
		if overlay == "upgrade":
			if event.keycode in [KEY_1,KEY_2]:
				model.upgrade(event.keycode-KEY_1)
				if model.points == 0: clear_overlay()
			return
		if overlay != "":
			if event.keycode == KEY_ENTER: clear_overlay()
			return
		if model.state != "combat":
			if event.keycode == KEY_ENTER: begin()
			return
		match event.keycode:
			KEY_SPACE, KEY_UP, KEY_W: model.jump()
			KEY_Q, KEY_L: model.ability(0)
			KEY_E, KEY_K: model.ability(1)
			KEY_J: model.attack()
			KEY_U:
				if model.points > 0: open_overlay("upgrade")

func _physics_process(dt: float) -> void:
	if overlay != "" or model.state != "combat": return
	var axis := 0.0
	if held.values().has("left") or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): axis -= 1
	if held.values().has("right") or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): axis += 1
	model.advance(dt,axis,held.values().has("attack") or Input.is_key_pressed(KEY_J))
	if model.state != "combat": held.clear()
	cam = lerpf(cam,clampf(model.p.x-410.0,0.0,Run.WIDTH-960),1-exp(-8*dt))

func _process(dt: float) -> void:
	if overlay == "": clock += dt
	queue_redraw()

func begin() -> void:
	clear_overlay()
	cam = 0.0
	model.start()

func menu() -> void:
	model.state = "menu"
	clear_overlay()

func open_overlay(which: String) -> void:
	held.clear()
	overlay = which

func clear_overlay() -> void:
	held.clear()
	overlay = ""

func back() -> void:
	if overlay != "": clear_overlay()
	elif model.state == "combat": open_overlay("pause")
	elif model.state != "menu": menu()
	else: get_tree().quit()

func at(point: Vector2) -> String:
	for name in CONTROLS:
		if CONTROLS[name].has_point(point): return name
	return ""

func pointer_drag(id: int, point: Vector2) -> void:
	if not held.has(id): return
	var old: String = held[id]
	var next := at(point)
	if old in ["left","right","neutral"]:
		held[id] = next if next in ["left","right"] else "neutral"
	elif old == "attack" and next != "attack": held.erase(id)

func pointer_down(id: int, point: Vector2) -> void:
	match overlay:
		"settings":
			if PLAY.has_point(point): opaque_controls = not opaque_controls
			elif SETTINGS.has_point(point): clear_overlay()
			return
		"pause":
			if PLAY.has_point(point): clear_overlay()
			elif SETTINGS.has_point(point): menu()
			return
		"upgrade":
			for i in range(2):
				if Rect2(222,160+91*i,516,76).has_point(point):
					model.upgrade(i)
					if model.points == 0: clear_overlay()
					return
			if Rect2(337,367,286,63).has_point(point): clear_overlay()
			return
	if model.state == "menu":
		if PLAY.has_point(point): begin()
		elif SETTINGS.has_point(point): open_overlay("settings")
		return
	if model.state != "combat":
		if PLAY.has_point(point): begin()
		elif SETTINGS.has_point(point): menu()
		return
	var action := at(point)
	if action == "": return
	held[id] = action
	match action:
		"jump": model.jump()
		"attack": model.attack()
		"fury": model.ability(0)
		"mark": model.ability(1)
		"pause": open_overlay("pause")
		"upgrade":
			if model.points > 0: open_overlay("upgrade")

func txt(pos: Vector2,s: String,size: int,color: Color=LIGHT) -> void:
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func middle(rect: Rect2,s: String,size: int,color: Color=LIGHT) -> void:
	draw_string(font,Vector2(rect.position.x,rect.get_center().y+size*0.34),s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,color)

func panel(rect: Rect2,c: Color=DARK,edge: Color=Color("#647687")) -> void:
	draw_rect(rect,c)
	draw_rect(rect,edge,false,1.5)

func btn(r: Rect2,label: String,accent: Color=MUTED) -> void:
	panel(r,Color("#263440"),accent)
	middle(r,label,24,LIGHT)

func strip(r: Rect2,n: float,total: float,c: Color) -> void:
	draw_rect(r,Color("#18212a"))
	draw_rect(Rect2(r.position,Vector2(r.size.x*clampf(n/maxf(total,0.01),0.0,1.0),r.size.y)),c)
	draw_rect(r,Color("#71808a"),false,1)

func actor(sprite: String, feet: Vector2, height: float, facing: int, tint: Color, pulse: float=0.0, running: bool=false) -> void:
	draw_set_transform(feet,0,Vector2(facing*(1+pulse),1-pulse))
	var dest := Rect2(-height*0.5,-height,height,height)
	if running and tex.has(sprite + "_run"):
		var frame := int(clock*9.0) % 4
		draw_texture_rect_region(tex[sprite + "_run"],dest,Rect2(frame*64,0,64,64),tint)
	elif tex.has(sprite): draw_texture_rect(tex[sprite],dest,false,tint)
	else:
		var col := RED if sprite == "hunter" else Color("#81b19b")
		draw_colored_polygon(PackedVector2Array([Vector2(-height*.36,-3),Vector2(-height*.23,-height*.65),Vector2(0,-height*.95),Vector2(height*.27,-height*.65),Vector2(height*.32,-3)]),col*tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if model.state == "menu":
		draw_rect(Rect2(0,0,960,540),Color("#101820"))
		if overlay == "settings":
			middle(Rect2(0,80,960,64),"Настройки",34)
			btn(PLAY,"Кнопки: плотные" if opaque_controls else "Кнопки: обычные")
			btn(SETTINGS,"Назад")
		else:
			btn(PLAY,"Играть",LIGHT)
			btn(SETTINGS,"Настройки")
		return
	draw_world()
	draw_hud()
	if model.state != "combat":
		draw_rect(Rect2(0,0,960,540),Color(.035,.056,.073,.92))
		middle(Rect2(0,77,960,66),"Нейтралы побеждены" if model.state == "won" else "Охотник повержен",37)
		btn(PLAY,"Играть снова",LIGHT)
		btn(SETTINGS,"В меню")
		return
	draw_controls()
	match overlay:
		"pause":
			draw_rect(Rect2(0,0,960,540),Color(.035,.056,.073,.9))
			middle(Rect2(0,76,960,65),"Пауза",36)
			btn(PLAY,"Продолжить",LIGHT)
			btn(SETTINGS,"В меню")
		"upgrade":
			draw_rect(Rect2(0,0,960,540),Color(.035,.056,.073,.93))
			middle(Rect2(0,71,960,53),"Очки умений: %d" % model.points,32,GOLD)
			for i in range(2):
				var r := Rect2(222,160+91*i,516,76)
				panel(r,Color("#263440"),GOLD)
				txt(r.position+Vector2(20,29),"%s   ·   Ранг %d" % [Run.SKILLS[i],model.skill_ranks[i]],23)
				txt(r.position+Vector2(20,57),"Следующий ранг: +0,7 с ускорения." if i == 0 else "Следующий ранг: +25 урона метки.",16,MUTED)
			btn(Rect2(337,367,286,63),"Продолжить")

func draw_world() -> void:
	if tex.has("plain"):
		draw_texture_rect(tex["plain"],Rect2(0,0,960,540),false)
	else:
		draw_rect(Rect2(0,0,960,540),Color("#384f5c"))
		draw_rect(Rect2(0,311,960,100),Color("#586551"))
		draw_rect(Rect2(0,374,960,55),Color("#54624b"))
	var floor_y: float = Run.FLOOR
	draw_rect(Rect2(0,floor_y,960,540-floor_y),Color("#2b332d"))
	for i in range(37):
		var x := i*64.0-cam
		if x < -64 or x > 960: continue
		if tex.has("grass"): draw_texture_rect(tex["grass"],Rect2(x,floor_y,64,32),false)
		else: draw_line(Vector2(x,floor_y),Vector2(x+64,floor_y),Color("#a1a970"),4)
	for r in Run.ROCKS:
		var rr: Rect2 = r
		rr.position.x -= cam
		if tex.has("rock"): draw_texture_rect(tex["rock"],Rect2(rr.position-Vector2(0,rr.size.y/32.0),rr.size+Vector2(0,rr.size.y/32.0)),false)
		else: panel(rr,Color("#5d6467"),Color("#c1c4b8"))
	for m in model.marks:
		var accent := Color(.96,.24,.25,.58 if not m.hit else .92)
		var center := Vector2(m.x-cam,floor_y-5)
		draw_rect(Rect2(center.x-m.radius,floor_y-8,m.radius*2.0,8),accent)
		draw_arc(center,m.radius,PI,TAU,32,Color(accent,.70 if m.hit else .38),2,true)
	for e in model.foes:
		var x: float = e.x-cam
		if x < -110 or x > 1070: continue
		var bob := sin(clock*6+x)*3.0 if e.hover > 0 else 0.0
		var toe := Vector2(x,floor_y-e.hover+bob)
		var tint := Color(1.7,1.4,1.45) if e.flash > 0 else Color.WHITE
		if e.wind > 0:
			var start := x-12 if e.aim > 0 else x-float(e.range)
			draw_rect(Rect2(start,floor_y-5,e.range+12,4),Color("#f5a85a"))
			txt(toe-Vector2(4,e.h+40),"!",22,GOLD)
		actor(e.sprite,toe,e.h,e.facing,tint,.06 if e.charge_timer > 0 else 0.0)
		var bar := Rect2(x-37,toe.y-e.h-9,74,7)
		strip(bar,e.hp,e.max_hp,RED)
		if e.max_mana > 0: strip(Rect2(bar.position+Vector2(0,8),Vector2(bar.size.x,3)),e.mana,e.max_mana,BLUE)
		if absf(e.x-model.p.x) <= 235:
			middle(Rect2(x-85,bar.position.y-24,170,21),"%s  %d" % [e.name,ceili(e.hp)],12)
	for bolt in model.bolts:
		var b: Vector2 = bolt.pos-Vector2(cam,0)
		draw_circle(b,7,Color("#92e09a"))
		draw_line(b,b-bolt.vel.normalized()*19.0,Color("#9fe4a9"),3,true)
	var pos: Vector2 = model.p-Vector2(cam,0)
	var dir: int = model.face
	if model.fury > 0: draw_arc(pos-Vector2(0,35),41,0,TAU,32,Color("#c94655"),4,true)
	var tint := Color(1,1,1,.6) if model.immunity > 0 and sin(clock*38)>0 else Color.WHITE
	actor("hunter",pos,85,dir,tint,.08 if model.attack_anim > 0 else 0.0,absf(model.v.x) > 5.0 and model.grounded)
	if model.attack_anim > 0:
		var ang := 0.0 if dir == 1 else PI
		draw_arc(pos-Vector2(0,35),72,ang-1.0,ang+.66,20,Color("#ffb390"),5,true)
	for fx in model.effects:
		var is_xp: bool = fx.kind == "xp"
		var fade := clampf(float(fx.life)*3,0.0,1.0)
		var c := GOLD if is_xp else (RED if fx.kind == "hurt" else LIGHT)
		var rise: float = 31.0*(1.0-fx.life/(.76 if is_xp else .46))
		txt(fx.pos-Vector2(cam+14,rise),"+%d XP" % fx.amount if is_xp else str(fx.amount),16,Color(c,fade))

func draw_hud() -> void:
	panel(Rect2(18,15,280,110),Color(.05,.08,.105,.95))
	txt(Vector2(32,39),"Охотник  ·  Ур. %d" % model.level,18)
	strip(Rect2(32,48,251,14),model.hp,model.max_hp,RED)
	middle(Rect2(32,47,251,15),"%d / %d HP" % [ceili(model.hp),ceili(model.max_hp)],11)
	strip(Rect2(32,69,251,14),model.mana,model.max_mana,BLUE)
	middle(Rect2(32,68,251,15),"%d / %d маны" % [ceili(model.mana),ceili(model.max_mana)],11)
	var goal: int = model.xp_target()
	txt(Vector2(32,102),"Опыт %d / %d" % [model.xp,goal] if goal > 0 else "Макс. уровень",14,GOLD)
	strip(Rect2(32,109,251,5),model.xp if goal > 0 else 1,goal if goal > 0 else 1,GOLD)
	middle(Rect2(341,20,277,39),"Нейтралы: %d / 5" % model.kills,21)
	if model.mana_flash > 0: middle(Rect2(330,76,300,31),"Не хватает маны",19,BLUE)

func draw_controls() -> void:
	var labels := {"left":"‹","right":"›","jump":"Прыжок","fury":"Азарт","mark":"Метка","attack":"Удар","pause":"Ⅱ","upgrade":"Умения ↑ %d" % model.points}
	for name in CONTROLS:
		if name == "upgrade" and model.points == 0: continue
		var r: Rect2 = CONTROLS[name]
		var accent := RED if name == "attack" else (GOLD if name == "upgrade" else MUTED)
		var fill := Color("#53606c") if held.values().has(name) else Color(.07,.10,.135,1.0 if opaque_controls else .83)
		panel(r,fill,accent)
		var s: String = labels[name]
		var index := 0 if name == "fury" else (1 if name == "mark" else -1)
		var c := LIGHT
		if index >= 0:
			if model.cooldowns[index] > 0.0:
				s = "%.1f" % model.cooldowns[index]
				c = MUTED
			elif model.mana < Run.MANA_COST[index]: c = BLUE
			middle(Rect2(r.position.x,r.position.y+46,r.size.x,17),"%d" % Run.MANA_COST[index],12,BLUE)
			r.size.y -= 14
		var size := 38 if name in ["left","right"] else (22 if name == "attack" else 17)
		middle(r,s,size,c)
