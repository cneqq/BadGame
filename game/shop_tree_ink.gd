extends RefCounted
const Next := preload("res://game/shop_next.gd")
const Ink := preload("res://game/menu_ink.gd")
const CLOSE := Rect2(759,84,119,42)
const BACK := Rect2(402,420,156,45)

static func card(index: int) -> Rect2:
	return Rect2(78+204*index,167,192,226)

static func action_rect(index: int) -> Rect2:
	var r:=card(index)
	return Rect2(r.position+Vector2(12,176),Vector2(r.size.x-24,38))

static func paint(v,id: String) -> void:
	var model=v.model
	var current: int=model.shop.item_tier(id)
	var active_branch: String=model.shop.item_branch(id)
	v.draw_rect(Rect2(0,0,960,540),Color("#0b131beb"))
	v.ui_face(Rect2(66,69,828,415),Color("#1a2934"),Color("#746245"),16)
	v.ui_heading(Rect2(89,80,540,53),"Путь улучшения: "+str(Next.GEAR[id].name),29,Ink.PAPER)
	v.ui_face(CLOSE,Ink.LOW,Ink.LINE,8)
	v.middle(CLOSE,"Закрыть",16,Ink.MUTED)
	v.middle(Rect2(617,84,135,42),"%d золота" % model.shop.gold,17,Ink.GOLD)
	var hint:="Все уровни доступны в любой лавке. Улучшай предмет по порядку."
	if current==2: hint="Выбери одну ветку. Альтернативный эффект заменит все свойства II уровня."
	elif current==3: hint="Выбор сделан. Ветку нельзя заменить до нового забега."
	v.middle(Rect2(87,128,785,28),hint,15,Ink.MUTED)
	for index in range(4):
		var tier:=mini(3,index+1)
		var branch:=Next.ALTERNATE if index==3 else Next.STANDARD
		var just_here:=current==tier and (tier!=3 or active_branch==branch)
		var price:int = [Next.BUY,Next.SECOND,Next.FINAL,Next.FINAL][index]
		var available:bool = model.shop.can_buy(id) if index==0 else current==tier-1 and model.can_upgrade_item(id,branch)
		var pos:=card(index)
		v.ui_face(pos,Ink.SURFACE,Ink.GOLD if just_here else Ink.LINE,9,2 if just_here else 1)
		var title: String=Next.GEAR[id].alternate_name if index==3 else Next.GEAR[id].name+" "+Next.tier_label(tier)
		v.middle(Rect2(pos.position+Vector2(6,7),Vector2(180,30)),title,15,Ink.PAPER)
		v.draw_shop_asset(Next.icon_path(id,tier,branch),pos.position+Vector2(96,73),68)
		Ink.card_details(v,pos.position+Vector2(11,122),Next.describe(Next.stats_for(id,tier,branch)),170)
		var control:=action_rect(index)
		var caption: String
		if just_here: caption="В мешке"
		elif tier<current: caption="Пройдено"
		elif current>=3: caption="Другая ветка"
		elif current!=tier-1: caption="После %s · %d" % [Next.tier_label(tier-1),price]
		elif model.shop.gold<price: caption="Не хватает %d" % (price-model.shop.gold)
		elif not available: caption="Нет места"
		else: caption=("Купить · %d" if index==0 else "Улучшить · %d") % price
		v.ui_face(control,Ink.SOFT if available else Ink.LOW,Ink.BORDER if available else Ink.LINE,7)
		v.middle(control,caption,15,Ink.GOLD if available or just_here else Ink.MUTED)
	v.ui_face(BACK,Ink.LOW,Ink.LINE,8)
	v.middle(BACK,"В магазин",17,Ink.PAPER)
