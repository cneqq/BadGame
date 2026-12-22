extends RefCounted
## Preparation and ability sheets; all values are read from the active run.
## Geometry is in 960x540 game units and follows the same transform as input.
const PAPER := Color("#f9f0e2")
const MUTED := Color("#b0bec1")
const DIM := Color("#83959b")
const LINE := Color("#526369")
const GOLD := Color("#f1c784")
const SURFACE := Color("#243239")
const LOW := Color("#18252c")
const SOFT := Color("#33413e")
const BORDER := Color("#837b64")
const INK := Color("#262b28")
const POT_TONES := {"health_potion": Color("#df8f84"), "mana_potion": Color("#83c4de"), "field_tonic": Color("#b7c989")}
const REG = preload("res://assets/fonts/Manrope_400Regular.ttf")
const BOLD = preload("res://assets/fonts/Manrope_700Bold.ttf")

const SKILLS = [
	[preload("res://assets/hud/skill_fury.png"), preload("res://assets/hud/skill_mark.png")],
	[preload("res://assets/hud/skill_frost.png"), preload("res://assets/hud/skill_volley.png")],
	[preload("res://assets/hud/skill_hook.png"), preload("res://assets/hud/skill_cleave.png")],
]

static func label(v, p: Vector2, text: String, size: int, color: Color=PAPER, width: float=-1, bold:=false, align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = BOLD if bold else REG
	# All persistent names/stats fit their column; on a very long translated
	# string a slightly smaller font beats clipped numbers or a spilled button.
	while width>0 and size>12 and f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	v.draw_string(f,p,text,align,width,size,color)

static func ink(v, r: Rect2, s: String, size: int, c: Color=PAPER) -> void:
	label(v,Vector2(r.position.x,r.get_center().y+size*.34),s,size,c,r.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)

static func line(v, a: Vector2, b: Vector2, color: Color, w:=1.0) -> void:
	v.draw_line(a,b,color,w,true)

static func motif(v, at: Vector2, mode: String, scale: float=1.0, c: Color=GOLD) -> void:
	var sets: Array = []
	match mode:
		"bag": sets=[[Vector2(3,10),Vector2(22,10),Vector2(24,25),Vector2(1,25),Vector2(3,10)],[Vector2(7,11),Vector2(7,6),Vector2(9,3),Vector2(15,3),Vector2(18,6),Vector2(18,11)],[Vector2(8,17),Vector2(17,17)]]
		"spark": sets=[[Vector2(13,1),Vector2(16,9),Vector2(25,13),Vector2(16,17),Vector2(13,25),Vector2(9,17),Vector2(1,13),Vector2(9,9),Vector2(13,1)]]
		"arrow": sets=[[Vector2(2,13),Vector2(23,13)],[Vector2(15,5),Vector2(23,13),Vector2(15,21)]]
	for path in sets:
		var pts := PackedVector2Array()
		for q: Vector2 in path: pts.append(at+q*scale)
		v.draw_polyline(pts,c,maxf(1.25,2*scale),true)

static func start(v,title: String,is_shop: bool) -> void:
	v.draw_rect(Rect2(0,0,960,540),Color("#14212a"))
	if v.tex.has("cave"):
		v.draw_texture_rect(v.tex["cave"],Rect2(0,0,960,540),false,Color(1.,1.,1.,.47))
	v.draw_rect(Rect2(0,0,960,540),Color("#0c141b8c"))
	v.ui_face(Rect2(34,24,46,46),Color("#233139"),Color("#59645e"),11)
	motif(v,Vector2(44,34),"bag" if is_shop else "spark",1.01)
	label(v,Vector2(93,61),title,37,PAPER,415,true)
	var pill := Rect2(817,26,109,42) if is_shop else Rect2(739,26,187,42)
	v.ui_face(pill,Color("#1c292f"),Color("#56615a"),10)
	if is_shop:
		if v.tex.has("coin"): v.draw_texture_rect(v.tex["coin"],Rect2(830,34,26,26),false)
		label(v,Vector2(858,55),str(v.model.shop.gold),21,PAPER,57,true,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		motif(v,Vector2(751,36),"spark",.75)
		label(v,Vector2(782,54),"%d %s" % [v.model.points,point_word(v.model.points)],16,PAPER,135,true)
	line(v,Vector2(34,82),Vector2(926,82),Color("#52605d"))
	line(v,Vector2(34,450),Vector2(926,450),Color("#52605d"))

static func point_word(count: int) -> String:
	if count%100 not in [11,12,13,14]:
		if count%10==1: return "очко навыков"
		if count%10 in [2,3,4]: return "очка навыков"
	return "очков навыков"

static func cta(v,r:Rect2,title:String,primary:=false) -> void:
	v.ui_face(r,GOLD if primary else Color("#26353d"),GOLD if primary else Color("#84908a"),10)
	var c:=INK if primary else PAPER
	label(v,r.position+Vector2(15,r.size.y*.5+6),title,18,c,r.size.x-55,true)
	motif(v,Vector2(r.end.x-36,r.get_center().y-10),"arrow",.8,c)

static func slot(v,r:Rect2,id:String,count:int,tier:int) -> void:
	v.ui_face(r,LOW,Color("#64756e") if id!="" else Color("#43545b"),9)
	var center:=r.get_center()
	if id=="":
		line(v,center-Vector2(5,0),center+Vector2(5,0),Color("#61727a"),1.8)
		return
	v.ui_item_icon(id,center,40)
	var badge:=str(count) if count>0 else (str(v.model.shop.tier_label(tier)) if tier>1 else "")
	if badge!="":
		var k:=Rect2(r.end-Vector2(24,21),Vector2(22,19))
		v.ui_face(k,Color("#202b2e"),Color("#51605d"),5)
		ink(v,k,badge,12,PAPER)

static func card_details(v, at: Vector2, s: String, max_width: float) -> void:
	var current:=""
	var row:=0
	for part in s.split(" ",false):
		var next:=part if current=="" else current+" "+part
		if current!="" and REG.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>max_width:
			label(v,at+Vector2(0,row*20),current,15,MUTED,max_width)
			row+=1
			current=part
		else: current=next
	if current!="": label(v,at+Vector2(0,row*20),current,15,MUTED,max_width)

static func product(v,i:int,it:Dictionary,upgrading:bool) -> void:
	var at:=Vector2(34+210*i,147)
	var r:=Rect2(at,Vector2(200,265))
	var id:=str(it.id)
	var current:int=v.model.shop.item_tier(id)
	var cap:int=v.model.equipment_tier_cap() if upgrading else 1
	var at_cap:=upgrading and current>=cap
	var ok:bool=v.model.can_upgrade_item(id) if upgrading else v.model.shop.can_buy(id)
	var tone:Color=POT_TONES.get(id,GOLD)
	v.ui_face(Rect2(at+Vector2(0,3),r.size),Color("#111b22"),Color("#111b22"),11)
	v.ui_face(r,SURFACE,LINE,11)
	var center:=at+Vector2(100,65)
	for j in range(5,0,-1):
		v.draw_circle(center,22+j*6,Color(tone,.025),true,-1,true)
	v.draw_arc(center,43,0,TAU,58,Color("#a6afb12e"),1,true)
	v.draw_arc(center,37,-2.9,-1.7,20,Color("#a5afab55"),1.3,true)
	v.draw_arc(center,37,.4,1.42,20,Color("#a5afab55"),1.3,true)
	for j in [-1,1]:
		var a:Vector2=center+Vector2(75,35)*int(j)
		line(v,a-Vector2(4,0),a+Vector2(4,0),Color("#718287"))
		line(v,a-Vector2(0,4),a+Vector2(0,4),Color("#718287"))
	v.ui_item_icon(id,center,69)
	label(v,at+Vector2(12,134),str(it.name),19,PAPER,176,true)
	var desc:=str(it.description)
	if it.kind=="consumable":
		var hp:int=it.get("hp",0)
		var mana:int=it.get("mana",0)
		if hp>0 and mana>0: desc="До %d здоровья и %d маны." % [hp,mana]
		elif hp>0: desc="Восстанавливает до %d здоровья." % hp
		else: desc="Восстанавливает до %d маны." % mana
	if upgrading:
		var next_tier:int=current if at_cap else current+1
		desc=v.model.shop.tier_description(id,next_tier)
		var tier_text:String=v.model.shop.tier_label(current) if at_cap else "%s → %s" % [v.model.shop.tier_label(current),v.model.shop.tier_label(next_tier)]
		label(v,at+Vector2(10,24),tier_text,13,GOLD,95,true)
	card_details(v,at+Vector2(12,158),desc,176)
	line(v,at+Vector2(12,199),at+Vector2(188,199),LINE)
	var price:int=v.model.shop.upgrade_cost(id) if upgrading else it.price
	if not at_cap:
		if v.tex.has("coin"): v.draw_texture_rect(v.tex["coin"],Rect2(at+Vector2(9,221),Vector2(21,21)),false)
		label(v,at+Vector2(30,239),str(price),17,PAPER,34,true)
	var rect:Rect2=v.item_rect(i)
	var caption:="Улучшить" if upgrading else "Купить"
	if at_cap: caption="Готово"
	elif not ok:
		if not upgrading and it.kind=="passive" and current>0: caption="В мешке"
		elif v.model.shop.gold<price: caption="Нет золота"
		else: caption="Нет места"
	v.ui_face(rect,SOFT if ok else LOW,BORDER if ok else LINE,8)
	ink(v,rect,caption,16,GOLD if ok else DIM)

static func shop(v) -> void:
	start(v,"Магазин",true)
	var up:bool=v.late_preparation() and v.shop_tab==0
	for i in range(2):
		var t:Rect2=v.SHOP_TABS[i]
		var selected:bool=i==v.shop_tab
		var text:="Расходники" if i==1 else ("Улучшения" if v.late_preparation() else "Снаряжение")
		label(v,t.position+Vector2(2,30),text,19,PAPER if selected else MUTED,t.size.x-3,true)
		if selected: line(v,Vector2(t.position.x,t.end.y-1),Vector2(t.end.x-13,t.end.y-1),GOLD,2.4)
	if v.page_limit()>0:
		for i in range(2):
			var p:Rect2=v.PAGE_LEFT if i==0 else v.PAGE_RIGHT
			var active:bool=v.shop_page>0 if i==0 else v.shop_page<v.page_limit()
			v.ui_face(p,LOW,LINE,8)
			ink(v,p,"‹" if i==0 else "›",23,PAPER if active else DIM)
		label(v,Vector2(457,117),"%d / %d" % [v.shop_page+1,v.page_limit()+1],15,MUTED,67,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var items:Array=v.page_items()
	if items.is_empty():
		v.ui_face(Rect2(34,147,620,265),SURFACE,LINE,11)
		ink(v,Rect2(50,232,586,48),"Нечего улучшать",24)
		ink(v,Rect2(50,281,586,33),"Расходники всё ещё можно купить.",16,MUTED)
	for i in range(mini(3,items.size()-v.shop_page*3)):
		product(v,i,items[v.shop_page*3+i],up)
	line(v,Vector2(675,106),Vector2(675,416),LINE)
	label(v,Vector2(704,130),"С собой",25,PAPER,202,true)
	label(v,Vector2(704,183),"Быстрые ячейки",16,MUTED,212,true)
	label(v,Vector2(704,291),"Мешок",16,MUTED,212,true)
	var drinks:Array=v.model.shop.consumables
	var gear:Array=v.model.shop.equipment
	for i in range(2):
		slot(v,v.shop_slot_rect(i),drinks[i] if i<drinks.size() else "",v.model.shop.stack_count(i),0)
		var id:String=gear[i] if i<gear.size() else ""
		slot(v,v.shop_equipment_rect(i),id,0,v.model.shop.item_tier(id))
	v.ui_face(v.SHOP_EXIT,LOW,LINE,9)
	ink(v,v.SHOP_EXIT,"К героям" if v.model.pending_stage==0 else "В меню",16,MUTED)
	var msg:String=v.shop_note if v.shop_note!="" else "Покупки действуют до конца забега."
	label(v,Vector2(174,501),msg,16,GOLD if v.shop_note!="" else MUTED,510)
	var dest:String=["Начать уровень","В пещеру","В ледяную пещеру","На ночную равнину"][clampi(v.model.pending_stage,0,3)]
	cta(v,v.GUIDEBACK,dest,true)

static func skills(v) -> void:
	start(v,"Умения",false)
	label(v,Vector2(35,115),v.model.hero_name(),18,GOLD,660,true)
	var cap:int=v.Run.MAX_SKILL_RANK
	for i in range(2):
		var at:=Vector2(34+458*i,130)
		v.ui_face(Rect2(at+Vector2(0,4),Vector2(434,306)),Color("#111b22"),Color("#111b22"),11)
		v.ui_face(Rect2(at,Vector2(434,306)),SURFACE,LINE,11)
		var rank:int=v.model.skill_ranks[i]
		var ready:bool=rank<cap and v.model.points>0
		var tone:=Color("#94d9e8") if v.model.hero==1 else (Color("#efaa94") if i==1 else GOLD)
		v.ui_face(Rect2(at+Vector2(14,14),Vector2(70,70)),LOW,Color("#656760"),10)
		var art:Texture2D=SKILLS[v.model.hero][i]
		if art: v.draw_texture_rect(art,Rect2(at+Vector2(19,19),Vector2(60,60)),false)
		label(v,at+Vector2(98,43),v.model.skill_name(i),24,PAPER,323,true)
		label(v,at+Vector2(99,73),"Ранг %d" % rank,16,GOLD,79,true)
		for j in range(cap):
			var r:=Rect2(at+Vector2(178+j*20,65),Vector2(15,5))
			v.ui_face(r,GOLD if j<rank else LINE,GOLD if j<rank else LINE,2,0)
		label(v,at+Vector2(15,113),v.upgrade_explanation(i),16,MUTED,405)
		line(v,at+Vector2(15,128),at+Vector2(419,128),LINE)
		var current:PackedStringArray=v.upgrade_lines(i,rank)
		var next:PackedStringArray=v.upgrade_lines(i,mini(cap,rank+1))
		for j in range(floori(current.size()/2.0)):
			var y:=157+j*30
			label(v,at+Vector2(15,y),current[j*2],16,MUTED,237)
			label(v,at+Vector2(246,y),current[j*2+1],17,PAPER,60,true,HORIZONTAL_ALIGNMENT_RIGHT)
			if rank<cap:
				motif(v,at+Vector2(319,y-14),"arrow",.66,DIM)
				label(v,at+Vector2(350,y),next[j*2+1],17,tone,66,true,HORIZONTAL_ALIGNMENT_RIGHT)
		var btn:Rect2=v.UPGRADE_CARDS[i]
		v.ui_face(btn,SOFT if ready else LOW,BORDER if ready else LINE,8)
		ink(v,btn,("Улучшить   ·   1 очко" if ready else ("Максимальный ранг" if rank>=cap else "Нет очков")),17,GOLD if ready else MUTED)
	motif(v,Vector2(36,482),"spark",.82)
	label(v,Vector2(71,501),"Очки можно оставить на потом.",16,MUTED,590)
	cta(v,v.UPGRADE_BACK,"Вернуться в бой")
