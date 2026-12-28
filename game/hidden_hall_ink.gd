extends RefCounted

const Ground=preload("res://game/terrain_ink.gd")
const BACKGROUNDS=["plain","cave","ice_bg","night_plain"]
const ARCHES=["prop_ruin","prop_cave_arch","prop_ice_arch","prop_night_ruin"]
const DECKS=[
	preload("res://assets/wood/forest/scaffold_deck.png"),
	preload("res://assets/wood/cave/scaffold_deck.png"),
	preload("res://assets/wood/ice/scaffold_deck.png"),
	preload("res://assets/wood/forest/scaffold_deck.png"),
]
const BEAM=preload("res://assets/wood/forest/scaffold_deck.png")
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
		var box:=Rect2(rect.position+Vector2(i*width,0),Vector2(width,rect.size.y))
		v.draw_texture_rect(DECKS[s],box,false)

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

static func backdrop(v,stage:int,time:float) -> void:
	var bounds:Rect2=v.gutter.area
	var floor_y:float=v.model.hall.FLOOR
	v.draw_texture_rect(v.tex[BACKGROUNDS[stage]],bounds,false)
	v.draw_rect(bounds,Color("#15223140"))
	var tone:=Color("#6f7a7f")
	for x in [-42,115,472,810,1010]:
		var height:=168.0+38.0*sin(x)
		v.draw_texture_rect(v.tex[ARCHES[stage]],Rect2(x-105,floor_y-height,210,height),false,tone)
	if stage==0:
		var hub:=Vector2(184,282)
		v.Venom.glow(v,hub,305,295,Color("#fac47f"),.28)
		v.draw_circle(hub,111,Color("#3a3530"),false,17,true)
		v.draw_circle(hub,108,Color("#9a7954"),false,4,true)
		for i in 8:
			v.draw_set_transform(hub,i*TAU/8+time*.14)
			v.draw_texture_rect(BEAM,Rect2(0,-6,111,12),false,Color("#a88e6b"))
		v.draw_set_transform(Vector2.ZERO)
		v.draw_circle(hub,18,Color("#4f4339"))
		v.draw_circle(hub,9,Color("#a48a6f"))
	for i in range(floori(bounds.position.x/384.0),ceili(bounds.end.x/384.0)):
		v.draw_texture_rect(Ground.MATERIALS[stage],Rect2(i*384,floor_y,384,272),false)
	v.draw_rect(Rect2(bounds.position.x,floor_y+33,bounds.size.x,90),Color("#1017257a"))

static func draw(v) -> void:
	var r=v.model
	var h=r.hall
	var s:int=r.stage
	var hue:Color=HUES[s]
	backdrop(v,s,h.age)
	for p:Vector2 in h.platforms:
		var box:=Rect2(p-Vector2(h.WIDTH*.5,0),Vector2(h.WIDTH,20))
		v.draw_texture_rect(DECKS[s],box,false,Color.WHITE if s!=3 else Color("#9a939b"))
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
