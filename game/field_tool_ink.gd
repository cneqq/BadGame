extends RefCounted

const Tools = preload("res://game/field_tools.gd")
const Loot = preload("res://game/loot_props.gd")
const TINT := {Tools.HARPOON:Color("#ffac7e"),Tools.HOOK:Color("#87dcff"),Tools.LAMP:Color("#ffda79")}

static func button(v) -> Rect2:
	if v.model.tools.held==Tools.LAMP:
		return Rect2(v.hud_left_offset()+Vector2(291,71),Vector2(56,56))
	var safe: Rect2 = v.control_area()
	var jump: Rect2 = v.hud_control_rect("jump")
	var interaction: Rect2 = v.hud_action_rect("loot")
	var box := Rect2(Vector2.ZERO,Vector2(70,70))
	var preferred := Vector2(jump.position.x-82,jump.get_center().y-35)
	var occupied: Array[Rect2]=[interaction]
	for key in v.CONTROLS: occupied.append(v.hud_control_rect(key))
	var best := INF
	for row in range(0,10):
		for col in range(0,8):
			var at := Vector2(safe.end.x-88-col*39,safe.position.y+64+row*36)
			var candidate := Rect2(at,box.size)
			if not safe.encloses(candidate): continue
			var distance := at.distance_squared_to(preferred)
			if distance>=best: continue
			var free := true
			for other in occupied:
				if candidate.grow(5).intersects(other):
					free=false
					break
			if free:
				best=distance
				box=candidate
	if best==INF: return Rect2(safe.end.x-86,safe.position.y+64,60,60)
	return box

static func icon(v,kind: String,p: Vector2) -> void:
	var c: Color = TINT[kind]
	var light := c.lightened(.55)
	if kind==Tools.LAMP:
		v.draw_arc(p+Vector2(0,-10),6,PI,TAU,14,c,2,true)
		v.Venom.bloom(v,p,22,Color(c,.34))
		v.draw_rect(Rect2(p-Vector2(7,7),Vector2(14,16)),c)
		v.draw_circle(p,4,light)
		for y in [-10,12]: v.draw_line(p+Vector2(-10,y),p+Vector2(10,y),light,3,true)
	elif kind==Tools.HOOK:
		v.draw_circle(p-Vector2(0,12),4,light,false,2,true)
		v.draw_line(p-Vector2(0,8),p+Vector2(0,12),c,3,true)
		for side in [-1,1]:
			var tip := p+Vector2(side*13,-3)
			v.draw_polyline(PackedVector2Array([p+Vector2(0,12),p+Vector2(side*10,8),tip,tip+Vector2(-side*6,5)]),light,3,true)
	else:
		v.draw_line(p+Vector2(-12,12),p+Vector2(10,-10),c,4,true)
		v.draw_colored_polygon(PackedVector2Array([p+Vector2(14,-14),p+Vector2(10,2),p+Vector2(4,-4),p+Vector2(-2,-10)]),light)
		v.draw_line(p+Vector2(-13,6),p+Vector2(-6,13),light,3,true)

static func world(v,bounds: Rect2) -> void:
	var r = v.model
	var t = r.tools
	var offset := Vector2(v.cam,0)
	if t.offer!="":
		var site: Vector2 = t.site-offset
		if site.x<bounds.position.x-45 or site.x>bounds.end.x+45: return
		var tint: Color = TINT[t.offer]
		var at := site-Vector2(0,39+3*sin(v.clock*3))
		v.draw_line(site-Vector2(17,2),site+Vector2(17,-2),tint,3,true)
		v.Venom.bloom(v,at,54,Color(tint,.30))
		v.draw_circle(at,23,Color("#172432"))
		v.draw_circle(at,23,tint,false,2,true)
		icon(v,t.offer,at)
	elif t.held==Tools.LAMP:
		for obj in r.loot.objects:
			if obj.state!="ready" or obj.kind==Loot.BARREL or r.p.distance_squared_to(obj.foot)>480*480: continue
			if obj.get("indoor",false) and r.cabin_reveal()<.5: continue
			var p: Vector2 = obj.foot-offset
			var c: Color = TINT[Tools.LAMP]
			var size: Vector2 = Loot.SIZES[obj.kind]
			v.Venom.bloom(v,p-Vector2(0,size.y*.5),56,Color(c,.33))
			var tip := p-Vector2(0,size.y+10+sin(v.clock*4)*2)
			v.draw_polyline(PackedVector2Array([tip-Vector2(7,6),tip,tip+Vector2(7,-6)]),c,3,true)
			v.draw_line(p-Vector2(size.x*.5,2),p+Vector2(size.x*.5,-2),c,2,true)
	elif t.active():
		var a: Vector2 = r.p-offset-Vector2(0,34)
		var b: Vector2 = t.anchor-offset
		v.draw_line(a,b,Color("#142231"),5,true)
		v.draw_line(a,b,TINT[t.held],2,true)
		v.draw_circle(b,5,TINT[t.held],false,2,true)

static func reticle(v) -> void:
	var r = v.model
	var t = r.tools
	if t.aim.is_finite() and not r.night_controls_locked() and r.state=="combat":
		var focus: Vector2 = t.aim-Vector2(v.cam,0)
		for i in 4:
			var start := i*PI*.5+.28
			v.draw_arc(focus,15,start,start+1.0,9,Color("#172432"),4,true)
			v.draw_arc(focus,15,start,start+1.0,9,TINT[t.held],2,true)

static func hud(v) -> void:
	var m = v.model
	var t = m.tools
	if t.held!="":
		var box := button(v)
		var tint: Color = TINT[t.held]
		v.ui_face(box,Color("#15222f"),tint,10)
		var left: float = t.ready_at-m.elapsed
		if left>0:
			v.middle(box,"%.1f"%left,19,tint)
			v.draw_arc(box.get_center(),22,-PI/2,-PI/2+TAU*left/Tools.COOLDOWN[t.held],32,tint,2,true)
		else: icon(v,t.held,box.get_center())
	elif t.nearby(m):
		var info := Rect2(304,80,352,48)
		v.ui_face(info,Color("#12202ef2"),TINT[t.offer],10)
		v.middle(Rect2(307,82,346,22),Tools.HINT[t.offer],15)
		v.middle(Rect2(307,104,346,20),"После выбора остальные исчезнут",13,TINT[t.offer])
