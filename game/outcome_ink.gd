extends RefCounted
## The result uses one responsive coordinate space for ink and hit testing.
## It ticks independently of the already stopped combat simulation.
const Type = preload("res://game/menu_ink.gd")
const Hud = preload("res://game/hud_ink.gd")
const SIZE := Vector2(694,444)
const ENTER_TIME := .32
const RISE := 20.0
const PRIMARY := Rect2(356,368,310,52)
const SECONDARY := Rect2(28,368,310,52)
const LIGHT := Color("#f9f0e2")
const MUTED := Color("#aebbbd")
const LOW := Color("#18252c")
const SURFACE := Color("#26343a")
const PALE_GOLD := Color("#f1c784")
const SALMON := Color("#e6a18e")
const SHADE := Color("#0c141b")
const NO_PRESS := -2

var state := ""
var age := 0.0
var press_id := NO_PRESS
var press_action := 0

static func terminal(phase: String) -> bool:
	return phase=="won" or phase=="lost"

func track(phase: String) -> void:
	var next := phase if terminal(phase) else ""
	if next==state: return
	state=next
	age=0.0
	cancel()

func advance(delta: float) -> void:
	if state!="": age=minf(ENTER_TIME,age+maxf(0.0,delta))

func ready() -> bool:
	return state!="" and age>=ENTER_TIME

func fade() -> float:
	var t:=clampf(age/ENTER_TIME,0.0,1.0)
	return t*t*(3.0-2.0*t)

func drop() -> float:
	return RISE*pow(1.0-clampf(age/ENTER_TIME,0.0,1.0),3.0)

func shade() -> Color:
	return Color(SHADE,.78*fade())

func shade_amount() -> float:
	return shade().a

func panel(safe: Rect2) -> Rect2:
	var scale:=minf(1.0,minf(maxf(1.0,safe.size.x-24.0)/SIZE.x,maxf(1.0,safe.size.y-24.0)/(SIZE.y+2.0*RISE)))
	return Rect2(safe.get_center()-SIZE*.5*scale+Vector2(0,drop()*scale),SIZE*scale)

func button(safe: Rect2, action: int) -> Rect2:
	var r:=panel(safe)
	var local:=PRIMARY if action==1 else SECONDARY
	var scale:=r.size.x/SIZE.x
	return Rect2(r.position+local.position*scale,local.size*scale)

func hit(safe: Rect2, point: Vector2) -> int:
	if not ready() or not safe.has_point(point): return 0
	if button(safe,1).has_point(point): return 1
	if button(safe,2).has_point(point): return 2
	return 0

func cancel() -> void:
	press_id=NO_PRESS
	press_action=0

func start_touch(id: int, safe: Rect2, point: Vector2) -> void:
	if press_id!=NO_PRESS: return
	var choice:=hit(safe,point)
	if choice==0: return
	press_id=id
	press_action=choice

func move_touch(id: int, safe: Rect2, point: Vector2) -> void:
	if press_id==id and hit(safe,point)!=press_action: cancel()

func end_touch(id: int, safe: Rect2, point: Vector2) -> int:
	if press_id!=id: return 0
	var choice:=press_action if press_action==hit(safe,point) else 0
	cancel()
	return choice

static func timer(seconds: float) -> String:
	var total:=maxi(0,floori(seconds))
	return "%02d:%02d" % [floori(float(total)/60.0),total%60]

static func label(v, at: Vector2, text: String, size: int, c: Color, width: float, bold:=false) -> void:
	Type.label(v,at,text,size,c,width,bold)

func draw(v) -> void:
	var opacity := fade()
	if opacity<=0: return
	var m = v.model
	var won: bool = m.state=="won"
	var tint := PALE_GOLD if won else SALMON
	var unlocked: bool = won and v.hero_unlocked_notice
	var r := panel(v.hud_safe())
	var ink := Color(LIGHT,opacity)
	var dim := Color(MUTED,opacity)
	var gold := Color(tint,opacity)
	v.draw_rect(Rect2(Vector2.ZERO,v.BOARD),shade())
	v.draw_set_transform(r.position,0.0,Vector2.ONE*(r.size.x/SIZE.x))
	v.ui_face(Rect2(1,6,SIZE.x-2,SIZE.y),Color("#101619",.70*opacity),Color("#101619",.38*opacity),17)
	v.ui_face(Rect2(Vector2.ZERO,SIZE),Color("#14212b",opacity),Color(tint,.54*opacity),16)
	var bg: String = ["plain","cave","ice_bg","night_plain"][m.stage]
	if v.tex.has(bg):
		v.draw_texture_rect(v.tex[bg],Rect2(8,8,678,106),false,Color(1,1,1,.28*opacity))
	v.ui_face(Rect2(28,25,70,70),Color(LOW,opacity),gold,12)
	if m.hero==4: v.HumanInk.icon(v,Rect2(32,28,62,62),0,m.human.altered)
	elif m.hero==m.STATS.SHIELDBEARER:
		Hud.ShieldInk.helmet(v,Vector2(63,59),Color(1,1,1,opacity))
	else:
		Hud.icon(v,Hud.FACES[m.hero],Vector2(63,59),62,Color(1,1,1,opacity))
	label(v,Vector2(115,49),m.hero_name()+"   ·   Ур. "+str(m.level),16,ink,307,true)
	label(v,Vector2(114,87),"Победа" if won else "Поражение",34,gold,300,true)
	var sub: String = "Продолжение следует" if won else ("Ядовитое болото" if m.swamp else v.battle.REGIONS[m.stage])
	if unlocked: sub = ["","Открыта Ледяная лучница","Открыт Мясник","Открыт Щитоносец"][v.newest_unlock]
	Type.label(v,Vector2(388,52),sub,18,ink,273,true,HORIZONTAL_ALIGNMENT_RIGHT)
	Type.label(v,Vector2(388,81),v.Run.Challenge.NAMES[m.difficulty]+"   ·   "+timer(m.elapsed),16,ink,273,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var stats := [str(m.run_kills),str(m.shop.gold),str(m.shop.net_worth())]
	for i in 3:
		var x := 28+i*216
		label(v,Vector2(x,144),["Побеждено врагов","Золото","Нетворс"][i],14,dim,198)
		label(v,Vector2(x,173),stats[i],23,ink,196,true)
		if i>0: v.draw_line(Vector2(x-22,134),Vector2(x-22,176),Color(dim,.22*opacity))
	v.draw_line(Vector2(28,191),Vector2(666,191),Color(dim,.25*opacity))
	label(v,Vector2(28,218),"СНАРЯЖЕНИЕ",13,gold,274,true)
	label(v,Vector2(356,218),"ПАССИВКИ",13,gold,274,true)
	var gear: Array = m.shop.equipment
	var cards: Array = m.active_passive_info()
	if gear.is_empty(): label(v,Vector2(28,249),"Без экипировки",16,dim,290)
	if cards.is_empty(): label(v,Vector2(356,249),"Нет пассивок",16,dim,290)
	for i in gear.size():
		var id: String = gear[i]
		var y := 243+i*32
		if opacity>.55: v.ui_item_icon(id,Vector2(42,y),29)
		label(v,Vector2(65,y+6),m.shop.item_name(id)+"  "+m.shop.tier_label(m.shop.item_tier(id)),16,ink,260,true)
	for i in cards.size():
		var y := 243+i*32
		v.draw_circle(Vector2(363,y),4,gold)
		label(v,Vector2(379,y+6),cards[i].name,16,ink,282,true)
	var tool: String = m.tools.held
	if tool!="":
		if opacity>.55: v.ToolInk.icon(v,tool,Vector2(42,340))
		label(v,Vector2(65,346),m.tools.NAMES[tool],15,dim,240)
	if m.has_dash_sigil(): label(v,Vector2(356,346),"Печать рывка",15,gold,185,true)
	if opacity>.55:
		for i in m.shop.consumables.size():
			var x: int = 576+54*i
			v.ui_item_icon(m.shop.consumables[i],Vector2(x,340),26)
			label(v,Vector2(x+14,346),"×"+str(m.shop.stack_count(i)),14,ink,33)
	var primary_label := "Выбрать героя" if unlocked else "Играть снова"
	v.ui_face(SECONDARY,Color(SURFACE.lightened(.09) if press_action==2 else SURFACE,opacity),Color("#748079",opacity),9)
	v.ui_face(PRIMARY,Color(tint.darkened(.17) if press_action==1 else tint,opacity),ink,9)
	Type.ink(v,SECONDARY,"Главное меню",18,ink)
	Type.ink(v,PRIMARY,primary_label,18,Color("#262b28",opacity))
	v.draw_set_transform(Vector2.ZERO)
