extends RefCounted
## Portal reward sheet. Choice commitment lives in Run, not the renderer.
const Type = preload("res://game/menu_ink.gd")
const Hud = preload("res://game/hud_ink.gd")
const BOARD := Vector2(960,540)
const GOLD := Color("#f1c784")
const LIGHT := Color("#f9f0e2")
const MUTED := Color("#b0bec1")
const LINE := Color("#536469")
const LOW := Color("#18252c")
const SURFACE := Color("#243239")
const CARDS := [Rect2(34,136,288,290),Rect2(336,136,288,290),Rect2(638,136,288,290)]
const BACK := Rect2(34,470,140,48)
const STAY := Rect2(235,302,234,50)
const QUIT := Rect2(491,302,234,50)
const PAUSE := 4
const RESUME := 5
const EXIT := 6
const NO_PRESS := -2
const SHOP_LOCK_SECONDS := .15
const MAX_CARD_LINES := 5

var focus := 0
var press_id := NO_PRESS
var press_action := 0
var shop_lock := 0.0

func enter() -> void:
	focus=0
	shop_lock=0.0
	cancel()

func cancel() -> void:
	press_id=NO_PRESS
	press_action=0

func commit() -> void:
	cancel()
	shop_lock=SHOP_LOCK_SECONDS

func advance(dt: float) -> void:
	shop_lock=maxf(0.0,shop_lock-dt)

static func bounds(safe: Rect2) -> Rect2:
	var scale:=minf(1.0,minf(safe.size.x/BOARD.x,safe.size.y/BOARD.y))
	var size:=BOARD*scale
	return Rect2(safe.get_center()-size*.5,size)

static func place(safe:Rect2,r:Rect2) -> Rect2:
	var b:=bounds(safe)
	var scale:=b.size.x/BOARD.x
	return Rect2(b.position+r.position*scale,r.size*scale)

static func control(action: int) -> Rect2:
	match action:
		PAUSE: return BACK
		RESUME: return STAY
		EXIT: return QUIT
		_:
			if action<1 or action>CARDS.size(): return Rect2()
			var c:Rect2=CARDS[action-1]
			return Rect2(c.position+Vector2(16,234),Vector2(c.size.x-32,44))

func hit(safe:Rect2,p:Vector2,count:int,confirm:bool) -> int:
	if not safe.has_point(p): return 0
	if confirm:
		if place(safe,STAY).has_point(p): return RESUME
		if place(safe,QUIT).has_point(p): return EXIT
		return 0
	if place(safe,BACK).has_point(p): return PAUSE
	for i in range(mini(count,CARDS.size())):
		if place(safe,control(i+1)).has_point(p): return i+1
	return 0

func touch_start(id:int,safe:Rect2,p:Vector2,count:int,confirm:bool) -> void:
	if press_id!=NO_PRESS: return
	var choice:=hit(safe,p,count,confirm)
	if choice==0: return
	press_id=id
	press_action=choice
	if choice>=1 and choice<=CARDS.size(): focus=choice-1

func touch_move(id:int,safe:Rect2,p:Vector2,count:int,confirm:bool) -> void:
	if id==press_id and hit(safe,p,count,confirm)!=press_action: cancel()

func touch_end(id:int,safe:Rect2,p:Vector2,count:int,confirm:bool) -> int:
	if id!=press_id: return 0
	var choice:=press_action if hit(safe,p,count,confirm)==press_action else 0
	cancel()
	return choice

static func wrapped(s:String,cap:float,font_size:int) -> PackedStringArray:
	var result:=PackedStringArray()
	var current:=""
	for part in s.replace("\n"," ").split(" ",false):
		var more:=part if current=="" else current+" "+part
		if current!="" and Type.REG.get_string_size(more,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>cap:
			result.append(current)
			current=part
		else: current=more
	if current!="": result.append(current)
	return result

static func type_button(v,r:Rect2,text:String,kind:int,pressed:bool,tone:Color=GOLD) -> void:
	var fill:=Color("#343f3d") if kind==1 else LOW
	if pressed: fill=fill.lightened(.11)
	var edge:=tone if kind==1 else LINE
	v.ui_face(r,fill,edge,9)
	Type.ink(v,r,text,16,LIGHT if kind!=0 else MUTED)

static func preview_icon(v,row:Dictionary,c:Vector2,hero:int,tint:Color) -> void:
	var key:=str(row.get("icon_id",row.get("icon","")))
	match key:
		"skill_0","first","fury","frost","hook": Hud.icon(v,Hud.skill_icon(hero,0),c,57)
		"skill_1","second","mark","bleed","volley","cleave": Hud.icon(v,Hud.skill_icon(hero,1),c,57)
		"health","heart","heal","vampirism": Hud.icon(v,Hud.GLYPHS.heart,c,52,tint)
		"mana","drop": Hud.icon(v,Hud.GLYPHS.drop,c,52,tint)
		"defense","guard":
			var shape:=PackedVector2Array([c+Vector2(-16,-13),c+Vector2(0,-18),c+Vector2(16,-13),c+Vector2(13,9),c+Vector2(0,19),c+Vector2(-13,9),c+Vector2(-16,-13)])
			v.draw_colored_polygon(shape,Color(tint,.15))
			v.draw_polyline(shape,tint,2.4,true)
			v.draw_line(c-Vector2(0,10),c+Vector2(0,10),tint,2.1,true)
			v.draw_line(c-Vector2(7,3),c+Vector2(7,-3),tint,1.8,true)
		"attack","blade","damage": Hud.icon(v,Hud.GLYPHS.bow if hero==1 else Hud.GLYPHS.blade,c,54,tint)
		"mobility","move","speed","jump": Hud.icon(v,Hud.GLYPHS.jump,c,47,tint)
		_: Hud.icon(v,Hud.GLYPHS.skilltree,c,50,tint)

func draw(v) -> void:
	var options:Array=v.model.passive_draft_options()
	var b:=bounds(v.hud_safe())
	var tint:=Hud.accent(v.model.hero)
	v.draw_rect(Rect2(Vector2.ZERO,BOARD),Color("#14212a"))
	var env:String=["plain","cave","ice_bg","night_plain"][clampi(v.model.pending_stage,0,3)]
	if v.tex.has(env): v.draw_texture_rect(v.tex[env],Rect2(Vector2.ZERO,BOARD),false,Color(1.0,1.0,1.0,.37))
	v.draw_rect(Rect2(Vector2.ZERO,BOARD),Color("#0c141b8c"))
	v.draw_set_transform(b.position,0.0,Vector2.ONE*(b.size.x/BOARD.x))
	v.ui_face(Rect2(34,24,46,46),LOW,LINE,11)
	Type.motif(v,Vector2(44,34),"spark",1.01,tint)
	Type.label(v,Vector2(94,57),"Пассивное умение",32,LIGHT,556,true)
	Type.label(v,Vector2(35,108),"Выбери одно усиление. Оно останется до конца забега.",19,MUTED,890)
	var target:String=v.Run.World.NAMES[clampi(v.model.pending_stage,0,v.Run.World.NAMES.size()-1)]
	v.ui_face(Rect2(694,28,232,40),Color("#1c292f"),LINE,9)
	Type.motif(v,Vector2(705,37),"arrow",.78,tint)
	Type.label(v,Vector2(737,54),target,16,LIGHT,171,true)
	Type.line(v,Vector2(34,79),Vector2(926,79),LINE)
	for i in range(mini(options.size(),CARDS.size())):
		var r:Rect2=CARDS[i]
		var at:=r.position
		var row:Dictionary=options[i]
		var focused:bool=i==focus and not v.shop_exit_confirm
		v.ui_face(Rect2(at+Vector2(0,4),r.size),Color("#111b22"),Color("#111b22"),12)
		v.ui_face(r,SURFACE,Color(tint,.75) if focused else LINE,12)
		v.ui_face(Rect2(at+Vector2(16,17),Vector2(75,75)),LOW,Color(tint,.55),10)
		preview_icon(v,row,at+Vector2(53.5,54.5),v.model.hero,tint)
		v.ui_face(Rect2(at+Vector2(246,18),Vector2(25,25)),LOW,LINE,5)
		Type.ink(v,Rect2(at+Vector2(246,18),Vector2(25,25)),str(i+1),14,MUTED)
		Type.label(v,at+Vector2(16,125),str(row.get("name","")),21,LIGHT,255,true)
		var desc:=str(row.get("description",""))
		var fs:=16
		var lines:=wrapped(desc,253,fs)
		while lines.size()>MAX_CARD_LINES and fs>12:
			fs-=1
			lines=wrapped(desc,253,fs)
		for j in range(mini(MAX_CARD_LINES,lines.size())):
			Type.label(v,at+Vector2(16,148+j*17),lines[j],fs,MUTED,253)
		type_button(v,control(i+1),"Выбрать",1 if focused else 2,press_action==i+1,tint)
	Type.line(v,Vector2(34,450),Vector2(926,450),LINE)
	type_button(v,BACK,"Пауза",0,press_action==PAUSE)
	Type.motif(v,Vector2(200,484),"bag",.71,MUTED)
	Type.label(v,Vector2(227,501),"После выбора откроется магазин.",16,MUTED,304)
	var owned:=PackedStringArray()
	for row:Dictionary in v.model.active_passive_info():
		owned.append(str(row.get("name","")))
	if not owned.is_empty():
		Type.label(v,Vector2(544,488),"УЖЕ ДЕЙСТВУЮТ",11,tint,370,true)
		Type.label(v,Vector2(544,507),"  ·  ".join(owned),15,MUTED,371,true)
	if v.shop_exit_confirm:
		v.draw_rect(Rect2(Vector2.ZERO,BOARD),Color("#0b141bd9"))
		v.ui_face(Rect2(210,160,540,225),LOW,tint,15)
		Type.ink(v,Rect2(229,183,502,51),"Забег на паузе",28)
		Type.ink(v,Rect2(229,241,502,35),"Продолжение с выбора пассивки." if v.checkpoint_ok else "Не удалось сохранить забег",16,MUTED)
		type_button(v,STAY,"Продолжить выбор",1,press_action==RESUME,tint)
		type_button(v,QUIT,"В главное меню",0,press_action==EXIT)
	v.draw_set_transform(Vector2.ZERO)
