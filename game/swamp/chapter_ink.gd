extends RefCounted
const Filter=preload("res://game/sprite_filter.gd")
const Ground=preload("res://game/terrain_ink.gd")
const BEAM=preload("res://assets/wood/forest/scaffold_deck.png")
static var SKY:=Filter.smooth(preload("res://assets/swamp_view.png"))
static var ART:=Filter.sprite(preload("res://assets/swamp_sprites.png"))
const GREEN=Color("#b8f453")
const NEXT_LINE:=Rect2(699,460,201,47)
const PORTRAIT_INDEX={"hero":0,"seeker":1,"butcher":2,"drow":3}
const SPEAKER_NAMES={"seeker":"Мутант-Сикер","butcher":"Мутант-Мясник","drow":"Мутант-Дровка"}
static var ALTERED:=Filter.smooth(preload("res://assets/human_altered_dialogue.png"))
static var PORTRAITS:=Filter.smooth(preload("res://assets/swamp_dialogue.png"))
const FRAMES={"seeker":8,"butcher":10,"drow":12,"marsh_fish":5,"marsh_boar":7}
const SOURCE=[Rect2(8,67,296,219),Rect2(317,46,306,235),Rect2(631,60,309,207),Rect2(951,26,297,246),
	Rect2(11,319,293,293),Rect2(325,340,296,260),Rect2(641,323,280,290),Rect2(945,328,306,270)]
static func tile(v,index:int,box:Rect2,tint:=Color.WHITE)->void:
	v.draw_texture_rect_region(ART,box,SOURCE[index],tint)

static func fade(v,box:Rect2,top:Color,bottom:Color)->void:
	v.draw_polygon(PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]),PackedColorArray([top,top,bottom,bottom]))

static func soil(v,left:float,right:float,y:float,depth:float,tone:Color,source_y:=0.0)->void:
	var art:Texture2D=Ground.MATERIALS[0]
	var width:=float(art.get_width())
	for i in range(floori(left/width),ceili(right/width)):
		var a:=maxf(left,i*width)
		var b:=minf(right,(i+1)*width)
		Ground.quad(v,art,Vector2(a-v.cam,y),Vector2(b-v.cam,y),depth,a/width-i,b/width-i,source_y,minf(depth,art.get_height()-source_y),tone)

static func reeds(v,foot:Vector2,seed_index:int,scale:float)->void:
	for j in 7:
		var root:=foot+Vector2(j*3-9,1)*scale
		var tip:=root+Vector2((j-3)*4,-11-14*absf(sin(seed_index*5+j*7.4)))*scale
		v.draw_colored_polygon(PackedVector2Array([root-Vector2(2,0),tip,root+Vector2(2,0)]),Color("#617952") if j%2 else Color("#385744"))

static func bridge(v,deck:Rect2)->void:
	var a:=deck.position-Vector2(v.cam,0)
	var b:=a+Vector2(deck.size.x,0)
	for x in [a.x+12,b.x-12]:
		var direction:=1 if x<a.x+50 else -1
		v.actor_transform(Vector2(x,a.y+49),-.71 if direction==1 else PI+.71)
		v.draw_texture_rect(BEAM,Rect2(0,-5,60,10),false,Color("#8c846e"))
		v.actor_transform(Vector2.ZERO)
		var post:Texture2D=v.WoodInk.for_stage(0).prop_timber_support
		v.draw_texture_rect(post,Rect2(x-11,a.y-29,22,495-a.y),false,Color("#a3aa96"))
		for j in 3: v.draw_line(Vector2(x-6,a.y-24+j*3),Vector2(x+6,a.y-23+j*3),Color("#ccac79"),2)
	if deck.size.x>=140:
		var lantern:=a+Vector2(34,deck.size.y)
		v.Venom.glow(v,lantern+Vector2(0,15),118,112,Color("#ffc276"),.4+.04*sin(v.clock*2+a.y))
		v.draw_texture_rect(v.tex.prop_lantern,Rect2(lantern,Vector2(19,31)),false)
	var rope:=PackedVector2Array()
	for i in 25:
		rope.append(Vector2(lerpf(a.x+12,b.x-12,i/24.0),a.y-22+13*sin(PI*i/24)))
	v.draw_polyline(rope,Color("#231c23"),4,true)
	v.draw_polyline(rope,Color("#967946"),2,true)
	for j in 2:
		v.draw_texture_rect(BEAM,Rect2(a+Vector2(deck.size.x*j*.5,0),Vector2(deck.size.x*.5,deck.size.y)),false,Color("#bbac93"))

static func paint(v)->void:
	var r=v.model
	var m=r.swamp
	var area:Rect2=v.gutter.area
	area.size.y-=v._world_draw_y
	var size:=Vector2(maxf(area.size.x+260,area.size.y*3),area.size.y)
	var offset:=clampf(v.cam/(m.LENGTH-960),0,1)
	v.draw_texture_rect(SKY,Rect2(area.position-Vector2((size.x-area.size.x)*offset,0),size),false,Color("#a2b9bc"))
	fade(v,Rect2(area.position.x,0,area.size.x,m.BANK),Color("#56667c36"),Color("#8fae9e9c"))
	fade(v,Rect2(area.position.x,150,area.size.x,area.end.y-150),Color("#7fa8a500"),Color("#7fa8a5f0"))
	for i in 7:
		var x:float=fposmod(i*276-v.cam*.4-m.age*13,1740)-350
		v.Venom.glow(v,Vector2(x,347+24*sin(i)),440,108,Color("#abd6ae"),.22)
	var left:float=area.position.x+v.cam
	var right:float=area.end.x+v.cam
	var bank:float=m.BANK
	for i in [0,2,5,7]:
		var x:float=i*381.0-v.cam*.63
		if x<area.position.x-250 or x>area.end.x: continue
		var height:=102.0+32*sin(i*7.8)
		var ruin:Texture2D=v.tex["prop_ruin" if i%2==0 else "prop_night_ruin"]
		v.draw_texture_rect(ruin,Rect2(x,bank-height,1.28*height,height),false,Color(.48,.64,.59,.31))
	for i in range(floori(left/173),ceili(right/173)+1):
		var x:=i*173.0+34
		if m.floor_at(x)!=bank: continue
		var foot:=Vector2(x-v.cam,bank)
		reeds(v,foot,i,1.1)
		if posmod(i,4)==1:
			tile(v,4,Rect2(foot-Vector2(28,47),Vector2(55,51)),Color("#859aa5"))
			v.Venom.glow(v,foot-Vector2(0,29),86,55,GREEN,.24)
		elif posmod(i,5)==0:
			tile(v,1,Rect2(foot-Vector2(78,68),Vector2(176,106)),Color("#596d70"))
	var bed:float=m.floor_at(m.water.pools[0].get_center().x)
	soil(v,left,right,bed,area.end.y-bed,Color("#a1c6b6"),bed-bank)
	var cursor:=left
	for pool in m.water.pools:
		if pool.end.x<=left or pool.position.x>=right: continue
		if cursor<pool.position.x: soil(v,cursor,pool.position.x,bank,bed-bank,Color("#a1c6b6"))
		cursor=pool.end.x
		for side in [-1,1]:
			var x:float=(pool.position.x if side==1 else pool.end.x)-v.cam
			var edge:=Vector2(x,bank)
			for k in 4:
				var p:=edge+Vector2(0,12+k*10)
				var d:=Vector2(side*(6+k*4),0)
				v.draw_colored_polygon(PackedVector2Array([p-Vector2(0,8),p+d,p+d*.7+Vector2(0,8),p+Vector2(0,10)]),Color("#343933"))
		for edge in [pool.position.x,pool.end.x]:
			reeds(v,Vector2(edge-v.cam,bank),int(edge),.74)
	if cursor<right: soil(v,cursor,right,bank,bed-bank,Color("#a1c6b6"))
	for deck in m.decks:
		if deck.end.x>left and deck.position.x<right: bridge(v,deck)
	for i in m.water.islands.size():
		var island:Rect2=m.water.deck(i)
		if island.end.x<left or island.position.x>right: continue
		var p:=island.position-Vector2(v.cam,0)
		var tint:=Color("#e99570") if m.water.phase(i)==1 else Color("#98b590")
		tile(v,0,Rect2(p-Vector2(2,13),Vector2(island.size.x+4,56)),tint)
		soil(v,island.position.x,island.end.x,island.position.y,12,tint)
	fade(v,Rect2(area.position.x,bank+22,area.size.x,area.end.y-bank-22),Color("#09152200"),Color("#091522ec"))

	for burst in m.eruptions:
		var area_hint:Rect2=burst.area
		area_hint.position.x-=v.cam
		var charge:float=1.0-burst.left/.9
		fade(v,area_hint,Color(GREEN,.04),Color(GREEN,.22+charge*.38))
		v.draw_rect(area_hint,Color(GREEN,.65),false,1.5)
		for j in 6:
			var phase:=fposmod(charge+j*.28,1)
			var bubble:=area_hint.position+Vector2(9+j*13,(1-phase)*area_hint.size.y)
			v.draw_arc(bubble,3+phase*2,0,TAU,12,Color(GREEN,1-phase),1.5,true)
	v.HallInk.entrance(v)
	v.EncounterInk.world(v)
	for splash in m.aftermath:
		var at:Vector2=splash.at-Vector2(v.cam,0)
		var t:float=1.0-splash.life/.58
		for i in 12:
			var spray:=Vector2(cos(i*TAU/12)*splash.radius*t,-sin(PI*t)*(14+i%4*10))
			v.draw_circle(at+spray,2.0+3*(1-t),Color(GREEN,1-t),true,-1,true)
		var wave:=PackedVector2Array()
		for j in 33:
			var angle:=j*TAU/32
			wave.append(at+Vector2(cos(angle),sin(angle)*.18)*splash.radius*t)
		v.draw_polyline(wave,Color(GREEN,(1-t)*.72),2,true)
	if m.dialogue_ready(): return
	for e in r.foes:
		var pos:=Vector2(e.x-v.cam,e.y)
		if pos.x<area.position.x-200 or pos.x>area.end.x+200: continue
		if e.style!="marsh_fish" and not e.get("falling",false):
			v.Venom.glow(v,pos,100 if e.is_boss else 65,13,Color("#0c101b"),.85)
		if e.style=="marsh_fish" and e.wind<=0 and e.get("surge",0)<=0:
			v.draw_arc(Vector2(pos.x,418),18,PI,TAU,16,Color(GREEN,.42),2)
			continue
		var frame:int=FRAMES.get(e.style,7)
		var moving:bool=e.get("surge",0)>0
		if (e.is_boss and (e.wind>0 or moving)) or (moving and frame==5): frame+=1
		var src:Rect2=SOURCE[frame] if frame<8 else Rect2((frame%4)*313.5+3,(frame>>2)*313.5+3,307,307)
		var h:=112.0 if e.is_boss else 60.0
		var visibility:=1.0
		if m.cutscene==m.Cutscene.SEEKER and e.style=="seeker":
			var rise:=smoothstep(.06,.88,1.0-m.scene/m.scene_duration)
			pos.y+=88*(1.0-rise)
			visibility=rise
			v.Venom.glow(v,Vector2(pos.x,418),162,63,GREEN,.52*sin(PI*rise))
		elif m.cutscene==m.Cutscene.DUO and e.style=="drow":
			var rise:=smoothstep(.16,.85,1.0-m.scene/m.scene_duration)
			pos.y+=13*(1.0-rise)
			visibility=rise
			v.Venom.glow(v,pos-Vector2(0,23),141,89,Color("#aab7ec"),.36*sin(PI*rise))
		if e.wind>0 and not m.locked():
			var a:Vector2=r.foe_center(e)-Vector2(v.cam,0)
			var b:Vector2=e.aim_point-Vector2(v.cam,0)
			if e.style=="marsh_fish":
				for j in 17:
					var f:=j/16.0
					v.draw_circle(Vector2(lerpf(e.x,e.to_x,f)-v.cam,427-172*sin(PI*f)),26,Color(GREEN,.11))
			elif e.get("slam",false):
				var center:Vector2=e.impact_at-Vector2(v.cam,0)
				var zone:=Rect2(center-Vector2(112,66),Vector2(224,90))
				fade(v,zone,Color(GREEN,.035),Color(GREEN,.29))
				v.draw_rect(zone,Color(GREEN,.60),false,1.5)
			elif e.style in ["butcher","drow"]:
				for angle in (m.arrow_angles(e) if e.style=="drow" else [0.0]):
					var end:=a+a.direction_to(b).rotated(angle)*640
					v.draw_line(a,end,Color(GREEN,.13),20,true)
					v.draw_line(a,end,Color(GREEN,.55),2,true)
			else:
				var end:=Vector2(e.to_x-v.cam,a.y)
				var zone:=Rect2(minf(a.x,end.x)-58,a.y-58,absf(end.x-a.x)+116,116)
				fade(v,zone,Color(GREEN,.03),Color(GREEN,.29))
				v.draw_rect(zone,Color(GREEN,.54),false,1.5)
		if moving and e.style=="seeker":
			for i in range(3,0,-1):
				var trail_x:float=signf(e.to_x-e.from_x)*i*20
				v.creep_picture(pos-Vector2(trail_x,0),-e.facing,ART,Rect2(-h*.5,-h*.97,h,h),src,Color(.65,.94,.46,.24/i))
		if e.is_boss and not e.falling and not moving:
			var crouch:float=6*smoothstep(0,.8,e.wind) if e.wind>0 else 1.7*sin(m.age*4+e.combat_id)
			h-=crouch
		var tint:=Color("#e2dfd3") if e.flash<=0 else Color(1.7,1.7,1.7)
		v.creep_picture(pos,-e.facing,ART,Rect2(-h*.5,-h*.97,h,h),src,Color(tint,visibility))
		if not m.locked(): v.strip(Rect2(pos.x-39,pos.y-h-12,78,6),e.hp,e.max_hp,v.RED)
static func surface(v)->void:
	var m=v.model.swamp
	var area:Rect2=v.gutter.area
	for i in m.water.pools.size():
		var pool:Rect2=m.water.water_rect(i)
		pool.position.x-=v.cam
		if pool.end.x<area.position.x or pool.position.x>area.end.x: continue
		var y:=pool.position.y
		var left:=pool.position.x
		var w:=pool.size.x
		var depth:=minf(53,area.end.y-v._world_draw_y-y)
		fade(v,Rect2(left,y,w,depth),Color("#60995585"),Color("#0c32347d"))
		fade(v,Rect2(left,y+depth,w,minf(59,area.end.y-v._world_draw_y-y-depth+1)),Color("#0c32347d"),Color("#09152200"))
		for side in [-1,1]:
			var edge:=Vector2(left if side==1 else left+w,y+6)
			v.Venom.glow(v,edge,65,58,Color("#88ab58"),.32)
		var wave:=PackedVector2Array()
		for j in 71:
			wave.append(Vector2(left+w*j/70.0,y+1.4*sin(m.age*2.7+j*.55)))
		v.draw_polyline(wave,Color("#92bd62a0"),5,true)
		v.draw_polyline(wave,Color("#dbed94"),1.4,true)
		for j in 24:
			var x:float=left+18+fposmod(j*129.8+m.age*6,w-36)
			var p:=Vector2(x,y+5+fposmod(j*33.8,46))
			v.draw_line(p,p+Vector2(7+5*cos(m.age+j),0),Color("#b4db8b65"),1.6,true)
			if j%3!=0: continue
			var u:=fposmod(m.age*.44+j*.37,1)
			v.draw_arc(Vector2(x,y+23-u*39),2+u*2,0,TAU,12,Color(GREEN,.75*(1-u)),1.3,true)

const INTROS={
	1:[["seeker","Слышишь? Внизу уже точат когти."],["hero","Мне нужен проход через шахту."],["seeker","Тогда попробуй пройти мимо меня."]],
	2:[["drow","На льду каждый шаг слышен за полверсты."],["hero","Значит, ты давно меня ждёшь."],["drow","С первой трещины."]],
	3:[["butcher","Дальше только топь. Даже я туда не хожу."],["hero","Что там, за болотом?"],["butcher","Спроси у тех, кто оттуда вернулся. Если найдёшь."]]
}
const BOSS_NAMES=["","Сикер","Ледяная лучница","Ночной мясник"]
static var typeface:=SystemFont.new()

static func portrait(v,id:String,box:Rect2,lit:bool)->void:
	var tint:=Color("#fff2db") if lit else Color("#64697a")
	var index:int=PORTRAIT_INDEX[id]
	var flip:=false
	if id=="hero":
		match v.model.hero:
			0,1,2:
				index=[5,7,6][v.model.hero]
				flip=true
			3:
				v.actor_transform(box.get_center(),0,Vector2(5,5))
				v.HudInk.ShieldInk.helmet(v,Vector2.ZERO,tint)
				v.actor_transform(Vector2.ZERO)
				return
			4:
				if v.model.human.altered:
					v.draw_texture_rect(ALTERED,box,false,tint)
					return
	elif not v.model.swamp: index+=4
	var cell:=Vector2(PORTRAITS.get_size())/Vector2(4,2)
	var src:=Rect2(Vector2(index%4,index>>2)*cell,cell).grow(-3)
	if flip: box.size.x=-box.size.x
	v.draw_texture_rect_region(PORTRAITS,box,src,tint)

static func lettering(v,text:String,y:float,size:int,color:Color)->void:
	if typeface.font_names.is_empty():
		typeface.font_names=PackedStringArray(["Georgia","Noto Serif","Droid Serif","serif"])
	while size>15 and typeface.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>878: size-=1
	var at:=Vector2(35,y)
	v.draw_string_outline(typeface,at,text,HORIZONTAL_ALIGNMENT_CENTER,890,size,5,Color("#080d17"))
	v.draw_string(typeface,at,text,HORIZONTAL_ALIGNMENT_CENTER,890,size,color)

static func dialogue(v)->void:
	var m=v.model.swamp
	var phase=v.model.phases
	var lines:Array
	var current:int
	if m:
		lines=m.lines
		current=m.line_index
	elif phase.dialogue_ready():
		lines=phase.phase_lines
		current=phase.phase_line
	else:
		lines=INTROS[v.model.stage]
		current=v.model.boss_line
	var row:Array=lines[current]
	var speaker:String=row[0]
	var other:=""
	for i in range(current,-1,-1):
		if lines[i][0]!="hero":
			other=lines[i][0]
			break
	if other=="":
		for line in lines:
			if line[0]!="hero":
				other=line[0]
				break
	var area:Rect2=v.gutter.area
	var edge:=minf(76,-area.position.x)
	portrait(v,"hero",Rect2(-edge,63,365,365),speaker=="hero")
	if other!="": portrait(v,other,Rect2(595+edge,63,365,365),speaker==other)
	fade(v,Rect2(area.position.x,315,area.size.x,113),Color("#080f1900"),Color("#080f19"))
	fade(v,Rect2(area.position.x,428,area.size.x,112),Color("#080f19"),Color("#080f19b0"))
	var name:String=v.model.hero_data().name
	if speaker!="hero": name=SPEAKER_NAMES[speaker] if m else BOSS_NAMES[v.model.stage]
	lettering(v,name,408,28,v.hero_accent(v.model.hero) if speaker=="hero" else v.GOLD)
	lettering(v,row[1],451,25,Color("#fff5df"))
	var prompt:="Дальше  ›" if current+1<lines.size() else "Продолжить  ›"
	v.draw_string(typeface,Vector2(699,494),prompt,HORIZONTAL_ALIGNMENT_CENTER,201,21,v.GOLD)

static func overlay(v)->void:
	var m=v.model.swamp
	if m.dialogue_ready():
		dialogue(v)
		return
	if m.locked():
		var bounds:Rect2=v.gutter.area
		var strength:=clampf(m.scene*5,0,1) if m.scene>0 else smoothstep(0,.6,m.sink)
		var height:=32*strength
		v.draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,height)),Color("#091522"))
		v.draw_rect(Rect2(bounds.position.x,bounds.end.y-height,bounds.size.x,height),Color("#091522"))
	if m.age<m.until:
		var box:=Rect2(272,452 if m.locked() else 77,416,40)
		v.ui_face(box,Color("#0c171cdd"),GREEN.darkened(.5),8)
		v.middle(box,m.caption,18,v.LIGHT)
	if m.sink>0:
		v.draw_rect(v.gutter.area,Color(0,0,0,smoothstep(.25,2.1,m.sink)))
		if m.sink>1.3: v.middle(Rect2(0,232,960,56),"@#&$#&$",22,GREEN)
