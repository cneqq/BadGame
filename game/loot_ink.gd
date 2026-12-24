extends RefCounted
## One animation per actual loot transition; drawing owns no reward or fuse.
const Loot := preload("res://game/loot_props.gd")
const Secret := preload("res://game/secret_cache.gd")
const RoutePropArt := preload("res://game/route_prop_art.gd")
const PlainsPoiInk := preload("res://game/plains_poi_ink.gd")
const NightKeyInk := preload("res://game/night_key_ink.gd")
const CHESTS := ["chest","rare","epic"]
const EMBER := Color("#f57549")

static func clip(obj:Dictionary) -> String:
	if obj.kind==Loot.CHEST: return CHESTS[obj.tier]
	return obj.kind

static func age(obj:Dictionary,now:float) -> float:
	var at:float=obj.motion_at
	return -1.0 if at<0.0 else maxf(0.0,now-at)

static func visible(x:float,bounds:Rect2) -> bool: return x>=bounds.position.x-Loot.BLAST and x<=bounds.end.x+Loot.BLAST

static func objects(v,bounds:Rect2) -> void:
	for obj: Dictionary in v.model.loot.objects:
		if obj.get("room_hidden",false): continue
		if obj.get("indoor",false) and v.model.cabin_reveal()<.5: continue
		var pos: Vector2=obj.foot-Vector2(v.cam,0)
		if PlainsPoiInk.draw(v,obj,v.cam,bounds): continue
		if obj.has("secret"):
			var hidden:bool=Secret.hidden(obj)
			if visible(pos.x,bounds): RoutePropArt.wall(v,pos,not hidden)
			if hidden: continue
		var cache:Dictionary=obj.get("cache",{})
		var gate_age:float=-1.0
		if not cache.is_empty():
			var lever:Vector2=cache.lever-Vector2(v.cam,0)
			if not Loot.locked(obj): gate_age=maxf(0.0,float(v.model.elapsed)-float(cache.opened_at))
			if visible(lever.x,bounds): v.expansion_motion.play(v,"lever",lever,gate_age)
		if not visible(pos.x,bounds): continue
		if not cache.is_empty() and gate_age>=0.0: v.expansion_motion.play(v,"gate",pos,gate_age)
		if obj.kind==Loot.BARREL and obj.state=="live":
			var progress:=1.0-clampf(float(obj.fuse)/Loot.FUSE,0,1)
			# Continuous glow, not a strobe. The always-visible arc carries time and radius.
			var tint:=Color.WHITE.lerp(Color("#ff9666"),progress*.6)
			v.expansion_motion.sprite(v,"loot",6,pos,36.0,1.0,1.0,tint)
		else:
			# The real loot_gold event is the only coin burst; gallery samples
			# still demonstrate chest + coins by default independently.
			v.expansion_motion.play(v,clip(obj),pos,age(obj,v.model.elapsed),false)
		if obj.get("potion_ready",false):
			var at:=pos-Vector2(0,28+3*sin(v.clock*5))
			v.draw_circle(at,16,Color("#c6d6ee38"))
			v.ui_item_icon(obj.potion,at,28)
		if not cache.is_empty() and gate_age<0.0:
			# The short grate belongs to the chest, not to the hallway geometry.
			v.expansion_motion.play(v,"gate",pos,gate_age)

static func warnings(v,bounds:Rect2) -> void:
	# Above ambient darkness, below the fighters and other combat tells.
	NightKeyInk.world(v,NightKeyInk.snapshot(v.model))
	for obj: Dictionary in v.model.loot.objects:
		if obj.kind!=Loot.BARREL or obj.state!="live": continue
		var center:=Loot.middle(obj)-Vector2(v.cam,0)
		if not visible(center.x,bounds): continue
		var t:=1.0-clampf(float(obj.fuse)/Loot.FUSE,0,1)
		v.draw_arc(center,Loot.BLAST,0,TAU,32,Color(EMBER,.50+.32*t),2.1,true)
		v.draw_arc(center,Loot.BLAST-5,0,maxf(.02,TAU*t),32,Color("#ffd184"),2.8,true)
