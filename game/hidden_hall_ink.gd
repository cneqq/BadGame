extends RefCounted

const HALLS=preload("res://assets/hidden_halls.png")
const ART=preload("res://assets/hidden_structures.png")
const EXIT:=Rect2(805,15,134,48)
const HUES:=[Color("#ffcf66"),Color("#ff9845"),Color("#73eaff"),Color("#e4a0ff")]
const TILE:=[Rect2(942,122,310,172),Rect2(942,448,310,164),Rect2(942,750,310,170),Rect2(942,1076,310,161)]
const ROWS:=[0,318,624,936]
const BOTTOM:=[306,611,923,1243]

static func structure(v,at:Vector2,column:int,size:float,tint:=Color.WHITE) -> void:
	var s:int=v.model.stage
	var src:=Rect2(column*314+2,ROWS[s],308,BOTTOM[s]-ROWS[s])
	v.draw_texture_rect_region(ART,Rect2(at-Vector2(size*.5,size),Vector2.ONE*size),src,tint)

static func spark(v,at:Vector2,hue:Color,time:float) -> void:
	var d:=8+sin(time*4)
	for i in range(4,0,-1): v.draw_circle(at,d*i*.87,Color(hue,.085))
	v.draw_colored_polygon(PackedVector2Array([at-Vector2(0,d),at+Vector2(d*.65,0),at+Vector2(0,d),at-Vector2(d*.65,0)]),hue)
	v.draw_circle(at,3,Color.WHITE)

static func deck(v,rect:Rect2) -> void:
	var s:int=v.model.stage
	var n:=maxi(1,roundi(rect.size.x/126.0))
	var width:=rect.size.x/n
	for i in n:
		var box:=Rect2(rect.position+Vector2(i*width,-3),Vector2(width,34))
		v.draw_texture_rect_region(ART,box,TILE[s])

static func scenery(v) -> void:
	var room=v.model.hall
	for i in room.ruins.size():
		var at:Vector2=room.ruins[i]-Vector2(v.cam,0)
		if at.x<v.gutter.area.position.x-160 or at.x>v.gutter.area.end.x+160: continue
		var column:int=1+(room.layout+i)%2
		structure(v,at+Vector2(0,5),column,130+((i+room.layout)*43)%92,Color(.65,.7,.76,.76))

static func entrance(v) -> void:
	var r=v.model
	var room=r.hall
	if not room.door.is_finite(): return
	var at:Vector2=room.door-Vector2(v.cam,0)
	if at.x<v.gutter.area.position.x-70 or at.x>v.gutter.area.end.x+70: return
	var lamp:bool=r.tools.held=="lamp"
	var reveal:=1.0-smoothstep(64,345 if lamp else 164,room.door.distance_to(r.p))
	if room.complete: reveal=1.0
	if reveal<1.0: structure(v,at,1,118,Color(.71,.74,.8,.86*(1.0-reveal)))
	if reveal>0: structure(v,at,0,111,Color(1,1,1,reveal))
	if not room.complete and (reveal>0 or lamp):
		spark(v,at-Vector2(0,67),HUES[r.stage],v.clock)

static func button(v,key:String) -> Rect2:
	var safe:Rect2=v.control_area()
	var x:float=safe.end.x-138 if key=="jump" else safe.position.x+(139 if key=="right" else 22)
	return Rect2(x,434,108,88)

static func control(v,point:Vector2) -> String:
	for key in ["left","right","jump"]:
		if button(v,key).has_point(point): return key
	return ""

static func draw(v) -> void:
	var r=v.model
	var h=r.hall
	var s:int=r.stage
	var hue:Color=HUES[s]
	var bg:=Rect2((s%2)*768+3,(s>>1)*512+4,762,503)
	v.draw_rect(v.gutter.area,Color("#090d14"))
	v.draw_texture_rect_region(HALLS,Rect2(0,0,960,540),bg,Color(.76,.78,.85))
	for i in 32:
		var dust:=Vector2(fposmod(i*173+sin(h.age+i)*8,960),fposmod(431*i-h.age*(8+i%6),415))
		v.draw_circle(dust,1+i%2,Color(hue,.42))
	for i in 8:
		v.draw_texture_rect_region(ART,Rect2(i*120,414,121,81),TILE[s])
	v.draw_rect(Rect2(0,449,960,91),Color("#080e1ad5"))
	for p:Vector2 in h.platforms:
		v.draw_texture_rect_region(ART,Rect2(p.x-h.WIDTH*.5,p.y-5,h.WIDTH,59),TILE[s])
		v.draw_line(p-Vector2(61,0),p+Vector2(61,0),Color(hue,.64),2,true)
	for i in 3:
		if (h.collected & (1<<i))==0:
			spark(v,h.platforms[h.marks[i]]-Vector2(0,30+4*sin(h.age*3+i)),hue,h.age)
	var chest:Vector2=h.platforms.back()
	v.expansion_motion.play(v,"rare",chest,h.age-h.opened if h.complete else -1.0)
	if h.collected==7 and not h.complete: spark(v,chest-Vector2(0,59),v.GOLD,h.age)
	v.GhostInk.paint(v,{"hero":r.hero,"sprite":r.hero_data().sprite,"feet":h.feet,"face":h.face,
		"time":h.age,"pose":"air" if not h.standing else ("run" if h.walking else "idle")},Color.WHITE)
	v.ui_face(Rect2(19,15,326,48),Color("#0c111dea"),hue.darkened(.4),10)
	v.ui_heading(Rect2(19,15,326,48),h.NAMES[s],22,v.LIGHT)
	for i in 3:
		var at:=Vector2(389+i*34,39)
		v.draw_circle(at,13,Color("#0c111d"))
		v.draw_arc(at,13,0,TAU,24,hue,1.4,true)
		if h.collected & (1<<i): spark(v,at,hue,h.age)
	v.btn(EXIT,"Выйти")
	var tip:="Собери три огонька"
	if h.collected==7: tip="Подойди к сундуку"
	if h.complete: tip="Сундук открыт  ·  +%d золота"%h.gold
	v.middle(Rect2(266,460,428,42),tip,17,v.GOLD)
	for key in ["left","right","jump"]:
		var box:=button(v,key)
		var down:bool=v.held.values().has(key)
		v.HudInk.plate(v,box,v.ControlSkins.kind_for(key),r.hero,v.ControlSkins.state_for(down,0))
		v.HudInk.icon(v,v.HudInk.action_glyph(key,r.hero),box.get_center(),box.size.y*.51,Color.WHITE)
