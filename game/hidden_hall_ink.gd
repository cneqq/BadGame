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
	if r.swamp:
		if reveal>0: structure(v,at,0,96,Color(.76,.94,.81,reveal))
		v.MarshInk.tile(v,3,Rect2(at-Vector2(76,118),Vector2(152,121)))
		if not room.complete and (reveal>0 or lamp):
			spark(v,at-Vector2(0,59),v.MarshInk.GREEN,v.clock)
		return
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

static func beam(v,a:Vector2,b:Vector2,width:float,tone:Color) -> void:
	var direction:=b-a
	v.draw_set_transform(a,direction.angle())
	v.draw_texture_rect(BEAM,Rect2(0,-width*.5,direction.length(),width),false,tone)
	v.draw_set_transform(Vector2.ZERO)

static func brickwork(v,area:Rect2,stone:Color) -> void:
	v.draw_rect(area,stone.darkened(.25))
	for row in ceili(area.size.y/25):
		for column in range(-1,ceili(area.size.x/54)):
			var block:=Rect2(area.position+Vector2(column*54+27*(row%2),row*25),Vector2(52,23)).intersection(area)
			if not block.has_area(): continue
			var shade:=.13*sin(row*19+column*31)
			v.draw_rect(block,stone.lightened(shade))
			var vein:=Rect2(posmod(column*63+row*17,300),48+posmod(row*21,100),block.size.x,block.size.y)
			v.draw_texture_rect_region(Ground.MATERIALS[v.model.stage],block,vein,Color(1,.97,.9,.42))
			v.draw_line(Vector2(block.position.x,block.end.y-1),block.end-Vector2(0,1),stone.darkened(.37),2)
			v.draw_line(block.position,Vector2(block.end.x,block.position.y),stone.lightened(.13),1)

static func building(v,stage:int,floor_y:float) -> void:
	var colors:=[Color("#57534a"),Color("#514846"),Color("#4f6576"),Color("#484359")]
	var stone:Color=colors[stage]
	match stage:
		0:
			brickwork(v,Rect2(71,198,350,floor_y-198),stone)
			var roof:=PackedVector2Array([Vector2(48,210),Vector2(221,99),Vector2(452,190),Vector2(435,209)])
			v.draw_colored_polygon(roof,Color("#3a3532"))
			beam(v,Vector2(48,210),Vector2(221,99),11,Color("#685340"))
			beam(v,Vector2(221,99),Vector2(452,190),11,Color("#685340"))
			for x in [80,416]: beam(v,Vector2(x,198),Vector2(x,floor_y),15,Color("#77614a"))
			v.draw_rect(Rect2(318,299,55,floor_y-299),Color("#252523"))
			v.draw_arc(Vector2(345.5,300),27.5,PI,TAU,24,stone.lightened(.23),8,true)
			v.draw_rect(Rect2(325,231,42,37),Color("#332a25"))
			v.Venom.glow(v,Vector2(345,250),93,89,Color("#edb261"),.45)
			v.draw_rect(Rect2(330,236,32,27),Color("#aa8152"))
			beam(v,Vector2(346,235),Vector2(346,264),4,Color("#5e4936"))
		1:
			brickwork(v,Rect2(134,177,260,floor_y-177),stone)
			brickwork(v,Rect2(300,85,58,102),stone.darkened(.10))
			brickwork(v,Rect2(554,144,74,floor_y-144),stone)
			beam(v,Vector2(352,182),Vector2(600,152),19,Color("#b58662"))
			v.draw_rect(Rect2(195,330,126,floor_y-330),Color("#241b1e"))
			v.Venom.glow(v,Vector2(257,395),197,102,Color("#e27942"),.51)
		2:
			for x in [126,356,586,816]:
				brickwork(v,Rect2(x,136,35,floor_y-136),stone)
				v.draw_rect(Rect2(x-8,400,51,19),stone.lightened(.15))
			for x in [258,488,718]:
				v.draw_arc(Vector2(x,230),115,PI,TAU,42,stone,18,true)
				v.draw_arc(Vector2(x,230),107,PI,TAU,42,stone.lightened(.17),3,true)
				for k in range(1,12):
					var ray:=Vector2.from_angle(PI+k*PI/12)
					v.draw_line(Vector2(x,230)+ray*109,Vector2(x,230)+ray*124,stone.darkened(.32),2,true)
				v.draw_texture_rect(v.tex.prop_ice_crystal,Rect2(x-21,85,42,38),false,Color("#a3bdcd"))
		3:
			brickwork(v,Rect2(342,184,275,floor_y-184),stone)
			var dome:=PackedVector2Array()
			for i in 41:
				dome.append(Vector2(479,185)+Vector2.from_angle(PI+i*PI/40)*138)
			v.draw_colored_polygon(dome,stone.darkened(.18))
			for rib in [0.35,0.68]:
				var curve:=PackedVector2Array()
				for i in 25:
					var angle:=PI+i*PI/24
					curve.append(Vector2(479+cos(angle)*138*rib,185+sin(angle)*138))
				v.draw_polyline(curve,stone.lightened(.10),2,true)
			v.draw_colored_polygon(PackedVector2Array([Vector2(485,53),Vector2(504,56),Vector2(529,184),Vector2(501,184)]),Color("#262437"))
			v.draw_arc(Vector2(479,185),138,PI,TAU,54,stone.lightened(.14),5,true)
			for x in [388,556]: v.draw_rect(Rect2(x,240,26,69),Color("#252237"))
			v.draw_rect(Rect2(338,181,283,11),stone.lightened(.12))

static func platform_support(v,p:Vector2,floor_y:float,stage:int) -> void:
	var stone:=[Color("#6e6151"),Color("#6c5550"),Color("#57788d"),Color("#625773")]
	for side in [-1,1]:
		var x:float=p.x+side*54
		if stage==2 or stage==3:
			brickwork(v,Rect2(x-9,p.y+16,18,floor_y-p.y-16),stone[stage])
		else:
			var tone:Color=stone[stage]
			var post:Texture2D=v.WoodInk.for_stage(stage).prop_timber_support
			v.draw_texture_rect(post,Rect2(x-12,p.y+10,24,floor_y-p.y-10),false,Color("#c1b399"))
			beam(v,Vector2(x,p.y+55),Vector2(x-side*32,p.y+15),9,tone)
		v.draw_rect(Rect2(x-11,floor_y-9,22,9),Color(stone[stage]).darkened(.14))

static func backdrop(v,stage:int,time:float) -> void:
	var bounds:Rect2=v.gutter.area
	var floor_y:float=v.model.hall.FLOOR
	v.draw_texture_rect(v.tex[BACKGROUNDS[stage]],bounds,false)
	v.draw_rect(bounds,Color("#15223140"))
	var tone:=Color("#6f7a7f")
	for x in [-20,735,1030]:
		var height:=168.0+38.0*sin(x)
		v.draw_texture_rect(v.tex[ARCHES[stage]],Rect2(x-105,floor_y-height,210,height),false,tone)
	building(v,stage,floor_y)
	for x in [57,670,895]:
		var prop:String=["prop_crates","prop_crystal","prop_ice_crystal","prop_night_ruin"][stage]
		var size:=62.0+18*sin(x)
		v.draw_texture_rect(v.tex[prop],Rect2(x-size*.5,floor_y-size,size,size),false,Color("#9fa2a8"))
	v.MarshInk.fade(v,Rect2(bounds.position.x,140,bounds.size.x,floor_y-140),Color("#19213100"),Color("#18263870"))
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

static func chapel(v,floor_y:float,time:float) -> void:
	var area:Rect2=v.gutter.area
	var size:=Vector2(maxf(area.size.x,area.size.y*3),area.size.y)
	v.draw_texture_rect(v.MarshInk.SKY,Rect2(area.get_center()-size*.5,size),false,Color("#819fa1"))
	v.MarshInk.fade(v,area,Color("#56667c36"),Color("#8fae9e9c"))
	v.MarshInk.tile(v,3,Rect2(282,floor_y-298,360,306),Color("#516663"))
	v.MarshInk.tile(v,1,Rect2(-112,floor_y-158,341,175),Color("#627f77"))
	v.MarshInk.tile(v,4,Rect2(186,floor_y-72,96,76),Color("#97ad87"))
	v.MarshInk.tile(v,4,Rect2(802,floor_y-112,156,118),Color("#729381"))
	for i in 28:
		var mote:=Vector2(area.position.x+fposmod(i*173+time*8,area.size.x),floor_y-65-(i*79)%285+sin(time+i)*13)
		v.draw_circle(mote,1.4,Color(v.MarshInk.GREEN,.45+.25*sin(time*2+i)))
	for i in range(floori(area.position.x/384),ceili(area.end.x/384)):
		v.draw_texture_rect(Ground.MATERIALS[0],Rect2(i*384,floor_y,384,272),false,Color("#829e87"))

static func draw(v) -> void:
	var r=v.model
	var h=r.hall
	var s:int=r.stage
	var hue:Color=v.MarshInk.GREEN if r.swamp else HUES[s]
	if r.swamp: chapel(v,h.FLOOR,h.age)
	else: backdrop(v,s,h.age)
	for p:Vector2 in h.platforms:
		platform_support(v,p,h.FLOOR,0 if r.swamp else s)
	for i in [0,3]:
		var lamp:Vector2=h.platforms[i]+Vector2(-39,19)
		v.Venom.glow(v,lamp+Vector2(0,16),112,112,Color("#ffc075"),.36+.035*sin(h.age*3+i))
		v.draw_texture_rect(v.tex.prop_lantern,Rect2(lamp-Vector2(10,0),Vector2(20,32)),false)
	for p:Vector2 in h.platforms:
		var box:=Rect2(p-Vector2(h.WIDTH*.5,0),Vector2(h.WIDTH,20))
		v.draw_texture_rect(DECKS[s],box,false,Color.WHITE if s!=3 else Color("#9a939b"))
	for i in 3:
		if (h.collected & (1<<i))==0:
			spark(v,h.platforms[h.marks[i]]-Vector2(0,30+4*sin(h.age*3+i)),hue,h.age)
	var chest:Vector2=h.platforms.back()+Vector2(0,4)
	v.draw_rect(Rect2(chest-Vector2(26,3),Vector2(52,4)),Color("#342923"))
	v.expansion_motion.play(v,"rare",chest,h.age-h.opened if h.complete else -1.0)
	if h.collected==7 and not h.complete: spark(v,chest-Vector2(0,59),v.GOLD,h.age)
	v.GhostInk.paint(v,{"hero":r.hero,"sprite":r.hero_data().sprite,"feet":h.feet,"face":h.face,
		"time":h.age,"pose":"air" if not h.standing else ("run" if h.walking else "idle")},Color.WHITE)
	v.ui_face(Rect2(19,15,326,48),Color("#0c111dea"),hue.darkened(.4),10)
	v.ui_heading(Rect2(19,15,326,48),"Затопленная часовня" if r.swamp else h.NAMES[s],22,v.LIGHT)
	for i in 3:
		var at:=Vector2(389+i*34,39)
		v.draw_circle(at,13,Color("#0c111d"))
		v.draw_arc(at,13,0,TAU,24,hue,1.4,true)
		if h.collected & (1<<i): spark(v,at,hue,h.age)
	v.btn(EXIT,"Выйти")
	var tip:="Собери три огонька"
	if h.collected==7: tip="Подойди к сундуку"
	if h.complete: tip="Сундук открыт  ·  +%d золота"%h.gold
	if h.complete and r.swamp: tip+="  ·  лечение 15%"
	v.middle(Rect2(266,460,428,42),tip,17,v.GOLD)
	for key in ["left","right","jump"]:
		var box:=button(v,key)
		var down:bool=v.held.values().has(key)
		v.HudInk.plate(v,box,v.ControlSkins.kind_for(key),r.hero,v.ControlSkins.state_for(down,0))
		v.HudInk.icon(v,v.HudInk.action_glyph(key,r.hero),box.get_center(),box.size.y*.51,Color.WHITE)
