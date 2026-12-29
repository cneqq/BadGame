extends RefCounted

const Art = preload("res://assets/hud/encounters.png")
const Event = preload("res://game/encounter.gd")
const COLORS := [Color("#ff9480"),Color("#ffc586"),Color("#ffd09e"),Color("#d2b0ff"),
	Color("#ffcf72"),Color("#98e2ff"),Color("#a1ebac")]
const LEAVE := Rect2(371,407,218,49)

static func art(v,index: int,box: Rect2) -> void:
	var column := index%3
	var row := floori(index/3.0)
	var shape:PackedVector2Array=v.HudInk.corners(box)
	var uv:=PackedVector2Array()
	for point in shape.slice(0,8):
		var local:Vector2=(point-box.position)/box.size
		uv.append((Vector2(column*420+3,row*415+3)+local*Vector2(414,409))/Vector2(Art.get_size()))
	v.draw_polygon(shape.slice(0,8),PackedColorArray([Color("#e9dfcd")]),uv,Art)
	v.draw_polyline(shape,Color("#ad9471"),2,true)

static func world(v) -> void:
	var event=v.model.encounter
	if event.complete or not event.foot.is_finite() or event.wave>0: return
	var at: Vector2=event.foot-Vector2(v.cam,0)
	if at.x<v.gutter.area.position.x-70 or at.x>v.gutter.area.end.x+70: return
	var tint: Color=COLORS[event.kind]
	var post:=at-Vector2(0,49)
	v.draw_line(at,post,Color("#30252a"),6,true)
	v.draw_line(at-Vector2(1,0),post-Vector2(1,0),Color("#ad8b59"),2,true)
	v.draw_colored_polygon(PackedVector2Array([post,post+Vector2(29,5),post+Vector2(20,14),post+Vector2(26,22),post+Vector2(0,17)]),tint.darkened(.42))
	if event.foot.distance_to(v.model.p)<76:
		var tip:=post-Vector2(0,12+2*sin(v.clock*3))
		v.draw_polyline(PackedVector2Array([tip+Vector2(-6,-5),tip,tip+Vector2(6,-5)]),tint,2,true)

static func banner(v) -> void:
	var ev=v.model.encounter
	var label: String=ev.message if v.model.elapsed<ev.message_until else ""
	if ev.wave>0 and not ev.complete:
		label="Волна %d из 3"%ev.wave if ev.kind==Event.Kind.WAVES else "Зеркальная арена"
		if ev.return_by>=0:
			label="Вернись к месту боя  ·  %.1f с"%maxf(0,ev.return_by-v.model.elapsed)
		elif v.model.p.distance_to(ev.foot)>Event.RADIUS-90:
			label+="  ·  Рядом граница арены"
	if label.is_empty(): return
	var box := Rect2(205,136,550,34)
	v.ui_face(box,Color("#101823ef"),Color("#59616b"),9)
	v.middle(box,label,16,v.GOLD)

static func choice(index: int, count: int, chests: bool) -> Rect2:
	if chests: return Rect2(170+index*211,186,198,195)
	return Rect2(412,252-(count-1)*35+index*70,395,61)

static func modal(v) -> void:
	var r=v.model
	var ev=r.encounter
	var rows: Array=ev.options(r)
	var chests: bool=ev.kind==Event.Kind.CHESTS
	var hue: Color=COLORS[ev.kind]
	v.draw_rect(v.gutter.area,Color("#050914bb"))
	v.ui_face(Rect2(119,65,722,412),Color("#13202e"),hue.darkened(.32),20,2)
	v.ui_heading(Rect2(142,83,676,42),ev.title(),29,v.LIGHT)
	v.middle(Rect2(138,130,684,33),ev.description(r),17,v.MUTED)
	if not chests:
		var picture := Rect2(176,178,205,205)
		v.Venom.glow(v,picture.get_center(),280,275,hue,.21)
		art(v,ev.kind,picture)
		if rows.is_empty():
			v.middle(Rect2(407,248,389,62),"Нет доступных действий",19,v.MUTED)
	for i in rows.size():
		var box := choice(i,rows.size(),chests)
		var reason: String=ev.unavailable(r,i)
		var color: Color=hue if reason.is_empty() else v.MUTED
		v.ui_face(box,Color("#223344"),color.darkened(.32),10)
		if chests:
			var foot:=Vector2(box.get_center().x,290)
			var hue_chest:Color=[Color("#efb358"),Color("#78cff5"),Color("#f67a77")][i]
			v.Venom.glow(v,foot-Vector2(0,27),155,114,hue_chest,.38)
			v.draw_texture_rect(v.HallInk.DECKS[1],Rect2(foot-Vector2(66,2),Vector2(132,15)),false)
			var finish:Color=[Color("#ffdd8e"),Color.WHITE,Color("#ff7272")][i]
			v.expansion_motion.sprite(v,"loot",[0,2,8][i],foot,82,1,1,finish)
		var y := box.end.y-60
		v.ui_heading(Rect2(box.position.x,y,box.size.x,32),rows[i][0],18,color)
		v.middle(Rect2(box.position.x,y+28,box.size.x,25),rows[i][1] if reason.is_empty() else reason,14,v.LIGHT)
	v.btn(LEAVE,"Уйти")
