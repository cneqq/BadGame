extends RefCounted
## Pure presentation of an existing lock, not a second loot or reward path.
const KEY_CELL := 11
const KEY_WIDTH := 20.0
const PICKUP_TIME := .48
const STEEL := Color("#dce8f6")
const BRASS := Color("#edcc93")
const SHADE := Color("#202632")

static func snapshot(m) -> Dictionary:
	return m.loot.key_cache_snapshot(m) if m.stage==3 and m.loot.has_method("key_cache_snapshot") else {}

static func prompt(s:Dictionary,action:String) -> String:
	if s.is_empty(): return ""
	if s.phase=="waiting":
		if s.near_key and action=="key_pickup": return "Взять ключ"
		if s.near_chest and action.is_empty(): return "Нужен ключ"
	elif s.phase=="carrying" and s.near_chest and action=="chest": return "Открыть ключом"
	return ""

static func carrying(s:Dictionary) -> bool:
	return s.get("phase","")=="carrying"

static func in_view(x:float,width:float) -> bool:
	return x>=-48.0 and x<=width+48.0

static func frame(s:Dictionary,cam:float,width:float,now:float) -> Dictionary:
	if s.is_empty(): return {}
	var art:Dictionary={}
	var foot:Vector2=s.foot-Vector2(cam,0)
	var chest:Vector2=s.chest_foot-Vector2(cam,0)
	if s.phase=="waiting":
		if in_view(foot.x,width): art.key=foot
		# Sit just above the crest of the original closed epic chest.
		if in_view(chest.x,width): art.lock=chest-Vector2(0,49)
	elif carrying(s) and in_view(foot.x,width):
		var age:=now-float(s.picked_at)
		if float(s.picked_at)>=0.0 and age>=0.0 and age<PICKUP_TIME:
			var rise:=smoothstep(0.0,PICKUP_TIME,age)
			art.burst={"foot":foot-Vector2(0,30.0*rise),"age":age,
				"width":KEY_WIDTH+2.0*sin(PI*rise),"alpha":1.0-smoothstep(.22,PICKUP_TIME,age)}
	return art

static func icon(v,foot:Vector2,width:float,alpha:=1.0) -> void:
	v.expansion_motion.sprite(v,"loot",KEY_CELL,foot,width,alpha,1.0,STEEL)

static func _padlock(v,center:Vector2) -> void:
	v.draw_circle(center,9.3,SHADE,true,-1,true)
	v.draw_arc(center+Vector2(0,-1),3.0,PI,TAU,12,BRASS,1.5,true)
	v.draw_rect(Rect2(center+Vector2(-4,-1),Vector2(8,6)),BRASS)
	v.draw_circle(center+Vector2(0,1.5),1.0,SHADE,true)

static func world(v,s:Dictionary) -> void:
	if s.is_empty(): return
	var f:=frame(s,v.cam,v.BOARD.x,v.model.elapsed)
	if f.has("key"):
		var foot:Vector2=f.key
		# Tight reflection so a small contact-aligned item remains visible at night.
		v.draw_circle(foot-Vector2(0,20),15.0,Color(STEEL,.095),true,-1,true)
		icon(v,foot,KEY_WIDTH)
	if f.has("lock"): _padlock(v,f.lock)
	if f.has("burst"):
		var effect:Dictionary=f.burst
		var point:Vector2=effect.foot-Vector2(0,18)
		var t:=float(effect.age)
		var alpha:=float(effect.alpha)
		# A brief silver rising glint, not the coin reward or a second collectible.
		for i in 5:
			var dir:=Vector2.from_angle(2.0*PI*i/5.0+.45)
			var p:=point+dir*(9.0+25.0*t)
			v.draw_line(p,p+dir*3.0,Color(STEEL,alpha*.8),1.35,true)
		icon(v,effect.foot,effect.width,alpha)
