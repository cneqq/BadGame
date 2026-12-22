extends RefCounted
## The result uses one responsive coordinate space for ink and hit testing.
## It ticks independently of the already stopped combat simulation.
const Type = preload("res://game/menu_ink.gd")
const Hud = preload("res://game/hud_ink.gd")
const SIZE := Vector2(492,354)
const ENTER_TIME := .32
const RISE := 20.0
const PRIMARY := Rect2(255,280,213,50)
const SECONDARY := Rect2(24,280,215,50)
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

static func sigil(v, p: Vector2, won: bool, tint: Color, opacity: float) -> void:
	v.ui_face(Rect2(p-Vector2(29,29),Vector2(58,58)),Color("#283439",opacity),Color(tint,.60*opacity),13)
	v.draw_circle(p,18,Color(tint,.10*opacity),true,-1,true)
	var pts:PackedVector2Array
	if won:
		pts=PackedVector2Array([p+Vector2(-13,-3),p+Vector2(-4,7),p+Vector2(14,-10)])
		v.draw_polyline(pts,Color(tint,opacity),2.7,true)
		for sgn in [-1.0,1.0]:
			var q:Vector2=p+Vector2(21,0)*sgn
			v.draw_line(q-Vector2(0,4),q+Vector2(0,4),Color(tint,.48*opacity),1.25,true)
	else:
		pts=PackedVector2Array([p+Vector2(0,-14),p+Vector2(13,0),p+Vector2(0,14),p+Vector2(-13,0),p+Vector2(0,-14)])
		v.draw_polyline(pts,Color(tint,opacity),2.0,true)
		v.draw_polyline(PackedVector2Array([p+Vector2(1,-8),p+Vector2(-3,0),p+Vector2(4,2),p+Vector2(-.5,9)]),Color(tint,opacity),1.75,true)

func draw(v) -> void:
	var opacity:=fade()
	if opacity<=0.0: return
	var won:bool=v.model.state=="won"
	var tint:=PALE_GOLD if won else SALMON
	var unlocked:bool=won and v.hero_unlocked_notice
	var r:=panel(v.hud_safe())
	v.draw_rect(Rect2(Vector2.ZERO,v.BOARD),shade())
	v.draw_set_transform(r.position,0.0,Vector2.ONE*(r.size.x/SIZE.x))
	v.ui_face(Rect2(1,6,SIZE.x-2,SIZE.y),Color("#101619",.70*opacity),Color("#101619",.38*opacity),17)
	v.ui_face(Rect2(Vector2.ZERO,SIZE),Color("#1a282f",opacity),Color(tint,.52*opacity),16)
	v.draw_line(Vector2(20,1),Vector2(SIZE.x-20,1),Color(tint,.37*opacity),1.6,true)
	sigil(v,Vector2(54,58),won,tint,opacity)
	label(v,Vector2(97,46),"ЗАБЕГ ЗАВЕРШЁН",13,Color(tint,.95*opacity),364,true)
	label(v,Vector2(96,82),"Победа" if won else "Поражение",35,Color(LIGHT,opacity),366,true)
	var sub: String="Все локации пройдены" if won else v.Run.World.NAMES[v.model.stage]
	label(v,Vector2(97,111),sub,16,Color(MUTED,opacity),365)
	v.draw_line(Vector2(24,131),Vector2(468,131),Color("#526369",.80*opacity),1.0,true)
	var values:=PackedStringArray([timer(v.model.elapsed),str(v.model.level),str(v.model.shop.gold)])
	var names:=PackedStringArray(["Время","Уровень","Золото"])
	for i in range(3):
		var x:=24.0+i*151.0
		v.ui_face(Rect2(x,147,142,65),Color(LOW,opacity),Color("#495953",.80*opacity),8)
		label(v,Vector2(x+11,168),names[i],13,Color(MUTED,opacity),119)
		label(v,Vector2(x+11,195),values[i],20,Color(LIGHT,opacity),119,true)
	if unlocked:
		v.ui_face(Rect2(24,224,444,42),Color("#313b38",opacity),Color(tint,.35*opacity),8)
		Type.motif(v,Vector2(35,236),"spark",.63,Color(tint,opacity))
		var character: String="Мясник открыт" if v.newest_unlock==2 else "Ледяная лучница открыта"
		label(v,Vector2(60,251),character,15,Color(tint,opacity),392,true)
	else:
		var avatar:=Rect2(24,227,36,36)
		v.ui_face(avatar,Color("#28353a",opacity),Color("#4e5e62",opacity),7)
		Hud.icon(v,Hud.FACES[clampi(v.model.hero,0,2)],avatar.get_center(),30.0,Color(1.0,1.0,1.0,opacity))
		label(v,Vector2(70,251),v.model.hero_name(),15,Color(MUTED,opacity),398,true)
	var primary_label:="Выбрать героя" if unlocked else "Играть снова"
	var flat := tint.darkened(.17) if press_action==1 else tint
	var secondary_fill := SURFACE.lightened(.09) if press_action==2 else SURFACE
	v.ui_face(SECONDARY,Color(secondary_fill,opacity),Color("#748079",.78*opacity),9)
	v.ui_face(PRIMARY,Color(flat,opacity),Color(LIGHT,.65*opacity),9)
	label(v,SECONDARY.position+Vector2(17,32),"Главное меню",17,Color(LIGHT,opacity),SECONDARY.size.x-25,true)
	label(v,PRIMARY.position+Vector2(16,32),primary_label,17,Color("#262b28",opacity),PRIMARY.size.x-54,true)
	Type.motif(v,PRIMARY.end-Vector2(37,34),"arrow",.74,Color("#262b28",opacity))
	v.draw_set_transform(Vector2.ZERO)
