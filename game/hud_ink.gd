extends RefCounted
## Pixel art is independent of hit testing: every actionable plate uses the owner's rectangle.
const ShieldInk := preload("res://game/shieldbearer_ink.gd")
const Stats := preload("res://game/stats.gd")
const AltarInk := preload("res://game/blood_altar_ink.gd")
const NightKeyInk := preload("res://game/night_key_ink.gd")
const CREAM := Color("#f7f0dc")
const GOLD := Color("#e7b874")
const CORAL := Color("#ed8e7c")
const CYAN := Color("#83d2df")
const CHARCOAL := Color("#172027ef")
const RIM := Color("#54595a")
const SKILLS := [
	[preload("res://assets/hud/skill_fury.png"),preload("res://assets/hud/skill_mark.png")],
	[preload("res://assets/hud/skill_frost.png"),preload("res://assets/hud/skill_volley.png")],
	[preload("res://assets/hud/skill_hook.png"),preload("res://assets/hud/skill_cleave.png")],
	[preload("res://assets/hud/skill_bash.png"),preload("res://assets/hud/skill_guard.png")]
]
const FACES := [preload("res://assets/hud/face_0.png"),preload("res://assets/hud/face_1.png"),preload("res://assets/hud/face_2.png")]
const GLYPHS := {
	"bag":preload("res://assets/hud/g_bag.png"),
	"blade":preload("res://assets/hud/g_blade.png"),
	"bow":preload("res://assets/hud/g_bow.png"),
	"climb":preload("res://assets/hud/g_climb.png"),
	"down":preload("res://assets/hud/traverse_down.svg"),
	"drop":preload("res://assets/hud/g_drop.png"),
	"heart":preload("res://assets/hud/g_heart.png"),
	"jump":preload("res://assets/hud/traverse_jump.svg"),
	"left":preload("res://assets/hud/g_left.png"),
	"pause":preload("res://assets/hud/g_pause.png"),
	"right":preload("res://assets/hud/g_right.png"),
	"skull":preload("res://assets/hud/g_skull.png"),
}

static func skill_icon(hero: int, index: int) -> Texture2D:
	if hero==4:
		var texture:=AtlasTexture.new()
		texture.atlas=preload("res://assets/human_icons.png")
		texture.region=Rect2(512*(2-clampi(index,0,1)),0,512,512)
		return texture
	return SKILLS[hero][clampi(index,0,1)]

static func icon(v, tex: Texture2D, center: Vector2, width: float, color: Color=Color.WHITE) -> void:
	v.draw_texture_rect(tex,Rect2(center-Vector2.ONE*width*.5,Vector2.ONE*width),false,color)

static func accent(hero:int) -> Color:
	return [Color("#ed9884"),Color("#98d6ef"),Color("#e2b580"),ShieldInk.ACCENT,Color("#d699ff")][hero]

static func panel(v,r:Rect2) -> void:
	v.ui_face(Rect2(r.position+Vector2(0,2),r.size),Color("#101619aa"),Color("#10161955"),7)
	v.ui_face(r,CHARCOAL,RIM,7)

static func pool_string(n:float) -> String:
	return str(maxi(0,floori(n)))

static func counter(v,p:Vector2,key:String,value:float,cap:float,color:Color) -> void:
	icon(v,GLYPHS[key],p+Vector2(8,16),17)
	v.draw_string(v.title_font,p+Vector2(20,23),pool_string(value),HORIZONTAL_ALIGNMENT_LEFT,64,20,CREAM)
	v.draw_rect(Rect2(p+Vector2(0,32),Vector2(67,3)),Color("#455158"))
	var width:float=67.0*clampf(value/maxf(1,cap),0,1)
	if width>0: v.draw_rect(Rect2(p+Vector2(0,32),Vector2(width,3)),color)

static func vitals(v) -> void:
	var m=v.model
	var p:Vector2=Vector2(18,14)+v.hud_left_offset()
	var hero: int = m.hero
	panel(v,Rect2(p,Vector2(240,55)))
	v.ui_face(Rect2(p+Vector2(5,5),Vector2(44,45)),Color("#373438"),Color("#4b4844"),4)
	if hero==4:
		v.HumanInk.icon(v,Rect2(p+Vector2(6,5),Vector2(42,31)),0,m.human.altered)
	elif hero==Stats.SHIELDBEARER:
		ShieldInk.helmet(v,p+Vector2(26,21),Color.WHITE)
	else:
		v.draw_texture_rect(FACES[hero],Rect2(p+Vector2(6,5),Vector2(42,36)),false)
	v.ui_face(Rect2(p+Vector2(5,36),Vector2(44,14)),Color("#22292d"),Color("#303538"),3)
	v.ui_heading(Rect2(p+Vector2(5,35),Vector2(44,14)),"УР. %d"%m.level,10,CREAM)
	var goal:int=m.xp_target()
	v.draw_rect(Rect2(p+Vector2(8,50),Vector2(38*(clampf(float(m.xp)/goal,0,1) if goal>0 else 1.0),2)),GOLD)
	v.draw_line(p+Vector2(55,10),p+Vector2(55,45),Color("#464c4f"),1)
	counter(v,p+Vector2(63,7),"heart",m.hp,m.max_hp,CORAL)
	if hero==4 and not m.human.altered:
		v.middle(Rect2(p+Vector2(140,5),Vector2(99,43)),"Человек",15,GOLD)
	else: counter(v,p+Vector2(149,7),"drop",m.mana,m.max_mana,CYAN)
	var center:Vector2=(v.hud_left_offset()+v.hud_right_offset())*.5

	var boss_bar: bool = not v.battle.boss.is_empty()
	if boss_bar: boss_health(v,center)
	var y:=64.0 if boss_bar else 19.0
	if m.night_stun_left>0.0:
		var r:=Rect2(Vector2(428,y)+center,Vector2(104,24))
		panel(v,r)
		v.middle(r,"Оглушение",13,GOLD)
	elif not m.near_gate() and m.world_action().is_empty() and m.mana_well.status(m).is_empty() and not m.loot.near_locked_chest(m) and (v.use_note_time>0.0 or m.mana_flash>0.0):
		v.middle(Rect2(Vector2(328,y)+center,Vector2(300,24)),v.use_note if v.use_note_time>0 else "Не хватает маны",16,GOLD if v.use_note_time>0 else CYAN)
	var timed:Dictionary=m.optional_timed_room()
	if m.state=="combat" and timed.get("phase","")=="active":
		var plate:=Rect2(Vector2(414,94.0 if boss_bar else 49.0)+center,Vector2(132,31))
		panel(v,plate)
		var left:float=timed.left
		v.middle(Rect2(plate.position,Vector2(plate.size.x,25)), "Обвал  %.1f"%left,15,CORAL if left<1.6 else CREAM)
		v.draw_rect(Rect2(plate.position+Vector2(7,25),Vector2(118,2)),RIM)
		v.draw_rect(Rect2(plate.position+Vector2(7,25),Vector2(118*clampf(left/timed.duration,0,1),2)),GOLD)

static func boss_health(v, center: Vector2) -> void:
	var boss: Dictionary = v.battle.boss
	var tint := GOLD if boss.mini_boss else (CYAN if v.model.stage==2 else CORAL)
	var box := Rect2(center+Vector2(303,14),Vector2(354,44))
	panel(v,box)
	var reborn:bool=boss.get("reborn",false)
	v.txt(box.position+Vector2(12,21),"Сикер · Вторая фаза" if reborn else boss.name,17,CREAM)
	var hp := "%d / %d" % [ceili(boss.hp),ceili(boss.max_hp)]
	if v.model.phases.protected(v.model,boss): hp="Неуязвим"
	var size: Vector2 = v.font.get_string_size(hp,HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	v.txt(Vector2(box.end.x-size.x-12,box.position.y+21),hp,15,tint)
	var track := Rect2(box.position+Vector2(12,29),Vector2(box.size.x-24,7))
	v.draw_rect(track,Color("#46505a"))
	var trail := Rect2(track.position,Vector2(track.size.x*v.battle.boss_trail,track.size.y))
	v.draw_rect(trail,tint.lightened(.42))
	var fill := Rect2(track.position,Vector2(track.size.x*v.battle.boss_ratio(boss),track.size.y))
	v.draw_rect(fill,tint)
	if v.overlay=="":
		if reborn and v.model.phases.protected(v.model,boss):
			var hint:=Rect2(box.get_center().x-115.0,box.end.y+4,230,27)
			panel(v,hint)
			v.middle(hint,"Убей приспешников",14,CREAM)
		elif not reborn: v.battle.boss_title(v,center,tint)

# Same text and priority rules for the two contextual states. A different
# action (e.g. a nearby chest) takes precedence over a disabled altar hint.
static func altar_prompt(s:Dictionary,action:String) -> Dictionary:
	if s.is_empty() or not s.near or s.phase!="idle": return {}
	var enabled:bool=action=="blood_altar" and s.can_use
	if action not in ["","blood_altar"]: return {}
	var cost:int=s.cost
	var percent:=roundi(100.0*float(s.bonus))
	var seconds:=roundi(float(s.duration))
	return {"title":"Алтарь крови  ·  −%d HP"%cost,
		"effect":"Урон атак и навыков +%d%% · %d с"%[percent,seconds],
		"hint":"" if enabled else ("Нужно больше %d HP"%cost if not s.can_use else ""),
		"actionable":enabled}

static func altar_timer(s:Dictionary) -> Dictionary:
	if s.is_empty() or s.phase!="active" or float(s.left)<=0.0: return {}
	return {"text":"%d с"%ceili(float(s.left)), "remaining":clampf(float(s.left)/maxf(.001,float(s.duration)),0.0,1.0)}

static func status_marker(v,index:int) -> Rect2:
	return Rect2(Vector2(18+80*index,138)+v.hud_left_offset(),Vector2(76,38))

static func altar_plate(v,r:Rect2,p:Dictionary) -> void:
	v.ui_face(r,CHARCOAL,Color("#a66a63") if p.actionable else RIM,7)
	v.middle(Rect2(r.position+Vector2(0,2),Vector2(r.size.x,21)),p.title+("  ›" if p.actionable else ""),17,CORAL if p.actionable else CREAM)
	v.middle(Rect2(r.position+Vector2(0,22),Vector2(r.size.x,19)),p.effect,14,CREAM)
	if not p.hint.is_empty():
		var note:=Rect2(r.position+Vector2(48,46),Vector2(r.size.x-96,21))
		v.ui_face(note,CHARCOAL,RIM,5)
		v.middle(note,p.hint,12,CORAL)

static func fixed_controls(v) -> void:
	var m=v.model
	var tr:Vector2=v.hud_right_offset()
	var p:=Vector2(714,14)+tr
	panel(v,Rect2(p,Vector2(164,44)))
	icon(v,GLYPHS.skull,p+Vector2(22,22),22)
	v.draw_string(v.title_font,p+Vector2(41,29),str(m.foes.size()),HORIZONTAL_ALIGNMENT_LEFT,34,19,CREAM)
	v.draw_line(p+Vector2(72,10),p+Vector2(72,33),Color("#464c4f"),1)
	if v.tex.has("coin"): icon(v,v.tex.coin,p+Vector2(91,22),22)
	var gold_text:=str(m.shop.gold)
	v.draw_string(v.title_font,p+Vector2(107,28),gold_text,HORIZONTAL_ALIGNMENT_LEFT,55,14 if gold_text.length()>4 else 19,CREAM)
	var pause:Rect2=v.hud_action_rect("pause")
	panel(v,pause)
	icon(v,GLYPHS.pause,pause.get_center(),20)
	var altar:=AltarInk.snapshot(m)
	var night_key:=NightKeyInk.snapshot(m)
	var drinks:Array=m.shop.consumables
	for i in v.Shop.CONSUMABLE_SLOTS:
		var r:Rect2=v.slot_rect(i)
		panel(v,r)
		if i<drinks.size():
			v.ui_item_icon(drinks[i],r.get_center()-Vector2(2,1),39)
			var badge:=Rect2(r.end-Vector2(18,18),Vector2(16,16))
			v.ui_face(badge,Color("#14191fe8"),Color("#303638"),4)
			v.ui_heading(badge,str(m.shop.stack_count(i)),11,CREAM)
		else:
			v.draw_line(r.get_center()-Vector2(4,0),r.get_center()+Vector2(4,0),Color("#546067"),1.3,true)
	var active:Array=[]
	if m.haste_left>0.0: active.append(["haste_potion",m.haste_left])
	if m.guard_left>0.0: active.append(["guard_potion",m.guard_left])
	if m.gear_dash.cooldown_left(m.elapsed)>0.0: active.append(["dash",m.gear_dash.cooldown_left(m.elapsed)])
	for i in active.size():
		var marker:=status_marker(v,i)
		panel(v,marker)
		if active[i][0]=="dash":
			for x in [8,19]:
				var tip:=marker.position+Vector2(x,19)
				v.draw_polyline(PackedVector2Array([tip-Vector2(0,8),tip+Vector2(9,0),tip+Vector2(0,8)]),GOLD,3,true)
		else: v.ui_item_icon(active[i][0],marker.position+Vector2(18,19),27)
		v.ui_heading(Rect2(marker.position+Vector2(34,0),Vector2(38,38)),"%.1f"%active[i][1],17,CREAM)
	var altar_time:=altar_timer(altar)
	if not altar_time.is_empty():
		var mark:=status_marker(v,active.size())
		panel(v,mark)
		icon(v,GLYPHS.blade,mark.position+Vector2(13,12),17,CORAL)
		v.ui_heading(Rect2(mark.position+Vector2(22,0),Vector2(34,24)),altar_time.text,12,CREAM)
		v.draw_rect(Rect2(mark.position+Vector2(7,22),Vector2(44,1.3)),RIM)
		v.draw_rect(Rect2(mark.position+Vector2(7,22),Vector2(44*float(altar_time.remaining),1.3)),CORAL)
	if NightKeyInk.carrying(night_key):
		var badge:=status_marker(v,active.size()+(0 if altar_time.is_empty() else 1))
		badge.size.x=34.0
		panel(v,badge)
		NightKeyInk.icon(v,badge.get_center()+Vector2(0,8.0),9.0)
	p=Vector2(151,87)+v.hud_left_offset()
	v.draw_line(p-Vector2(5,0),p+Vector2(-5,31),Color("#595c5e"),1)
	panel(v,Rect2(p,Vector2(97+33*(m.shop.equipment_limit-2),33)))
	icon(v,GLYPHS.bag,p+Vector2(13,16),14)
	for i in m.shop.equipment_limit:
		var r:Rect2=v.equipment_rect(i)
		v.ui_face(r,Color("#293038"),Color("#48494a"),4)
		if i>=m.shop.equipment.size(): continue
		var item:String=m.shop.equipment[i]
		v.ui_item_icon(item,r.get_center(),20)
		var tier:int=m.shop.item_tier(item)
		if tier>1:
			for j in tier:
				v.draw_rect(Rect2(r.position+Vector2(4+3*j,r.size.y-4),Vector2(2,2)),GOLD)
	if m.near_gate():
		var r:Rect2=v.hud_action_rect("gate")
		panel(v,r)
		var opened: bool = m.gate_open()
		var target := "Сикера" if m.stage==1 else "Лучницу"
		v.middle(r,"Войти в портал  ›" if opened else ("Сначала победите "+target if m.gate_flash>0 else "Портал закрыт"),18,GOLD if opened else CREAM)
		if opened and not m.foes.is_empty():
			v.middle(Rect2(r.position+Vector2(0,43),Vector2(r.size.x,21)),"Можно оставить врагов: %d" % m.foes.size(),13,CREAM)

	else:
		var action:String=m.world_action()
		var well_hint:String=m.mana_well.status(m)
		var board_hint:bool=m.mine_lift_boarding_hint()
		var gap=m.world.short_gap(m.stage)
		var bridge_hint:bool=gap!=null and gap.needs_key(m)
		var prompt:=altar_prompt(altar,action)
		var key_prompt:=NightKeyInk.prompt(night_key,action)
		if not key_prompt.is_empty():
			var r:Rect2=v.hud_action_rect("loot")
			panel(v,r)
			v.middle(r,key_prompt,18,CREAM if action.is_empty() else GOLD)
		elif not prompt.is_empty(): altar_plate(v,v.hud_action_rect("loot"),prompt)
		elif not action.is_empty() or not well_hint.is_empty() or m.loot.near_locked_chest(m) or board_hint or bridge_hint:
			var r:Rect2=v.hud_action_rect("loot")
			panel(v,r)
			var label:String={"open_secret_room":"Осмотреть трещину","timed_ice_start":"Запустить обвал","timed_ice_retry":"Повторить испытание","secret_wall":"Разбить стену","short_bridge_key":"Взять ключ от моста","short_bridge_open":"Открыть мост ключом","merchant":"Торговать  ›","bridge":"Опустить мост","lever":"Поднять решётку  ›","chest":"Открыть сундук  ›","well":"Восстановить ману  ›",
				"lift_call":"Вызвать подъёмник","lift_up":"Подняться  ↑","lift_down":"Спуститься  ↓","arena_challenge":"Принять испытание"}.get(action,"Рычаг на ярусе ниже")
			if action.is_empty() and bridge_hint: label="Ключ в постройке слева"
			if action=="encounter": label=m.encounter.title()
			if action=="hall": label="Войти в тайник  ›" if not m.hall.complete else "Тайник открыт  ›"
			if action=="take_tool": label="Взять · "+m.tools.NAMES[m.tools.offer]
			if action.is_empty() and board_hint: label="Встаньте на площадку"
			if action.is_empty() and well_hint=="full": label="Мана уже полная"
			if action.is_empty() and well_hint=="spent": label="Колодец иссяк"
			if action.is_empty() and well_hint=="no_form": label="Колодец доступен во второй форме"
			v.middle(r,label,18,CYAN if action=="well" else (GOLD if not action.is_empty() else CREAM))

static func corners(r:Rect2) -> PackedVector2Array:
	var x:=r.position.x
	var y:=r.position.y
	var e:=r.end
	var c:=minf(r.size.x,r.size.y)*.19
	return PackedVector2Array([Vector2(x+c,y),Vector2(e.x-c,y),Vector2(e.x,y+c),Vector2(e.x,e.y-c),Vector2(e.x-c,e.y),Vector2(x+c,e.y),Vector2(x,e.y-c),Vector2(x,y+c),Vector2(x+c,y)])

static func plate(v, r:Rect2,kind:String,hero:int,state:int) -> void:
	var a:=accent(hero)
	var attack:=kind=="attack"
	var colored:=attack or kind=="skill"
	var rim:=a.darkened(.19) if colored else Color("#9b9485")
	# Keep the approved default treatment for every legacy profile.
	var fill:=Color("#1a2024d4")
	if state==v.ControlSkins.PRESSED: fill=Color("#453b38") if hero!=1 else Color("#34444e")
	elif state==v.ControlSkins.COOLDOWN: fill=Color("#20272be8")
	var pts:=corners(r.grow(-2))
	v.draw_colored_polygon(pts.slice(0,8),fill)
	v.draw_polyline(pts,Color(rim,.88),1.6,true)
	var inner:=corners(r.grow(-5))
	v.draw_polyline(inner,Color(rim,.27),1,true)
	var mid:=r.get_center().x
	var y:=r.position.y+2
	v.draw_line(Vector2(mid-r.size.x*.16,y),Vector2(mid+r.size.x*.16,y),a if colored else Color("#c1b6a2"),2.0,true)

static func action_glyph(key:String,hero:int,climbing:bool=false) -> Texture2D:
	match key:
		"drop": return GLYPHS.down
		"jump": return GLYPHS.climb if climbing else GLYPHS.jump
		"attack":
			return GLYPHS.bow if hero==1 else GLYPHS.blade
		_: return GLYPHS[key]

static func battle_controls(v,edit:bool) -> void:
	var m=v.model
	var hero:int=m.hero
	for key in v.CONTROLS:
		if key=="drop" and not (edit or m.can_drop() or m.can_prime_dive()): continue
		var r:Rect2=v.hud_control_rect(key)
		var idx:=0 if key=="fury" else (1 if key=="mark" else -1)
		var cd:float=m.cooldowns[idx] if idx>=0 and not edit else 0.0
		var down:bool=v.held.values().has(key) or (edit and v.layout.active_name==key)
		if key=="attack" and not edit and m.can_prime_dive() and m.elapsed<=m.down_until: down=true
		var state:int=v.ControlSkins.state_for(down,cd)
		var kind:String=v.ControlSkins.kind_for(key)
		plate(v,r,kind,hero,state)
		var c:=r.get_center()+Vector2(0,1 if down else 0)
		var shrink:=.93 if down else 1.0
		if idx>=0:
			var no_mana:bool=not edit and m.mana<m.mana_cost(idx)
			var color:Color=Color("#738ca4") if no_mana else Color.WHITE
			if cd>0: color=Color("#83868881")
			var image_box := Rect2(c-r.size*shrink*.5,r.size*shrink).grow(-7)
			image_box.size.y-=8
			var shape := corners(image_box).slice(0,8)
			var uv := PackedVector2Array()
			for point in shape: uv.append((point-image_box.position)/image_box.size)
			if hero==4:
				for i in uv.size(): uv[i]=v.HumanInk.icon_uv(2-idx,m.human.altered,uv[i])
			v.draw_polygon(shape,PackedColorArray([color*Color("#eedfc9")]),uv,v.HumanInk.ICONS if hero==4 else skill_icon(hero,idx))
			v.draw_polyline(corners(image_box),Color("#aa9169b0"),1.25,true)
			for j in v.Run.MAX_SKILL_RANK:
				v.draw_circle(Vector2(c.x+(j-(v.Run.MAX_SKILL_RANK-1)*.5)*5.5,r.end.y-10),1.45,accent(hero) if j<m.skill_ranks[idx] else Color("#676260"),true,-1,true)
			if cd>0:
				v.ui_heading(Rect2(r.position+Vector2(0,-2),r.size),"%.1f"%cd,20,CREAM)
			elif no_mana:
				icon(v,GLYPHS.drop,Vector2(r.end.x-16,r.position.y+15),11)
		else:
			var climbing:bool=key=="jump" and not edit and m.ascent_candidate()!=null
			var tex:=action_glyph(key,hero,climbing)
			var color:=Color("#c4daeb") if hero==1 and key=="attack" else Color.WHITE
			var glyph_size:=.59 if key=="attack" else (.57 if key in ["jump","drop"] else .45)
			if key=="jump" and not climbing and not edit and m.next_jump>m.elapsed:
				v.ui_heading(r,"%.1f"%maxf(.1,m.next_jump-m.elapsed),20,CREAM)
				continue
			icon(v,tex,c,minf(r.size.x,r.size.y)*glyph_size*shrink,color)
	if not edit: fixed_controls(v)
