extends RefCounted
## A visual point of interest around exactly one existing optional reward.
## No new loot, movement surface, hitbox, creature or random loot roll.
const STAGE := 0
const Flag := preload("res://game/arena_challenge.gd")
const KINDS := ["abandoned_wagon","ruined_camp","hidden_cache"]
const SPECS := {
	"abandoned_wagon":{"crop":Rect2(36,96,268,177),"anchor_x":170.0,"scale":.40,"size":Vector2(344,316)},
	"ruined_camp":{"crop":Rect2(29,67,286,215),"anchor_x":98.0,"scale":.40,"size":Vector2(333,316)},
	"hidden_cache":{"crop":Rect2(40,97,258,145),"anchor_x":173.0,"scale":.55,"size":Vector2(334,316)},
}

static func destination(poi:Dictionary,source:Rect2)->Rect2:
	var spec:Dictionary=SPECS[poi.kind]
	var scale_factor:float=spec.scale
	var crop:Rect2=spec.crop
	var offset:float=spec.anchor_x
	var x:float=poi.anchor.x+(offset-source.end.x if poi.mirrored else source.position.x-offset)*scale_factor
	var y:float=poi.anchor.y+1.0-(crop.end.y-source.position.y)*scale_factor
	return Rect2(x,y,source.size.x*scale_factor,source.size.y*scale_factor)

static func bounds(poi:Dictionary)->Rect2:
	return destination(poi,SPECS[poi.kind].crop)

static func _ordinary(world,s:Dictionary,obj:Dictionary,kind:String)->bool:
	if obj.get("bridge_prize",false) or obj.state!="ready" or obj.get("indoor",false) or obj.has("cache") or obj.has("key_cache") or obj.has("secret") or obj.has("site"): return false
	if obj.kind not in ["chest","crate"]: return false
	if kind=="ruined_camp" and obj.kind!="crate": return false
	if kind=="hidden_cache" and obj.kind!="chest": return false
	return absf(float(world.floor_y_at(STAGE,obj.foot.x))-obj.foot.y)<.05

static func _clear(world,s:Dictionary,room:Dictionary,obj:Dictionary,poi:Dictionary,foot:Vector2)->bool:
	var rect:=bounds(poi)
	# The level has genuinely level joins before the next rolling slope.
	# Let a point of interest occupy a clear room edge plus its flat
	# approach, but never let artwork bridge an incline.
	var lo:float=room.origin-50.0 if room.origin>world.Forest.ROOMS_FROM+50.0 else room.origin+12.0
	if rect.position.x<lo or rect.end.x>room.origin+world.MODULE_WIDTH+96.0: return false
	for i in range(ceili(rect.size.x/8.0)+1):
		var x:=minf(rect.position.x+i*8.0,rect.end.x)
		if absf(float(world.floor_y_at(STAGE,x))-poi.anchor.y)>.05: return false
	var body:=rect.grow(3.0)
	# If the optional crumbling spur has already been selected, reserve
	# exactly its painted span, lower bank and body clearance, including
	# the adjacent real loot for a wagon. Leave the spur itself unchanged.
	var crumble:Dictionary=s.get("crumble",{})
	if not crumble.is_empty():
		var a:Vector2=crumble.a
		var b:Vector2=crumble.b
		var swept:=Rect2(minf(a.x,b.x)-24.0,b.y-58.0,absf(a.x-b.x)+48.0,float(crumble.lower)-b.y+68.0)
		var loot_dims:Vector2=world.LootProps.SIZES[obj.kind]
		var loot_bounds:=Rect2(foot-Vector2(loot_dims.x*.5+14.0,loot_dims.y+12.0),loot_dims+Vector2(28,12))
		if swept.intersects(body) or swept.intersects(loot_bounds): return false
	for r:Rect2 in s.rocks+s.scaffolds+s.ladders:
		if body.intersects(r): return false
	for prop:Dictionary in s.props:
		if body.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)): return false
	for spawn:Array in s.enemies:
		if int(spawn[0])==world.PLAINS_MINIBOSS_SPECIES and spawn[1]>=room.origin and spawn[1]<=room.origin+world.MODULE_WIDTH:
			# The original flag placement remains independent; never put
			# a fresh landmark or loot variant in its search room.
			return false
		if body.intersects(Rect2(spawn[1]-31.0,spawn[2]-80.0,62,80)): return false
	for other:Dictionary in s.loot:
		if other.id==obj.id: continue
		var dims:Vector2=world.LootProps.SIZES[other.kind]
		if body.intersects(Rect2(other.foot-Vector2(dims.x*.5+12.0,dims.y+8.0),dims+Vector2(24,8))):return false
	return true

static func _settle(world,obj:Dictionary,foot:Vector2,poi:Dictionary,flag:Dictionary)->bool:
	var original:Vector2=obj.foot
	obj.foot=foot
	var flag_overlap:=false
	if not flag.is_empty():
		var marker:Vector2=flag.foot
		flag_overlap=bounds(poi).intersects(Rect2(marker-Vector2(38,82),Vector2(76,82)))
	if flag_overlap or Flag.layout_for(world)!=flag:
		obj.foot=original
		return false
	obj.plains_poi=poi
	return true

static func _try(world,s:Dictionary,room:Dictionary,obj:Dictionary,kind:String,foot:Vector2,flag:Dictionary)->bool:
	if room.id in ["wood_cabin","short_gap","hollow_oak"]: return false
	if foot.x<room.origin-28.0 or foot.x>room.origin+world.MODULE_WIDTH+72.0: return false
	var poi:Dictionary={"kind":kind,"anchor":foot,"mirrored":room.mirrored}
	if kind=="abandoned_wagon":
		var spec:Dictionary=SPECS[kind]
		var half:float=world.LootProps.SIZES[obj.kind].x*.5+spec.crop.size.x*spec.scale*.5+12.0
		var side:=1.0 if posmod(hash([world.run_seed,obj.id,"wagon-side-v1"]),2)==0 else -1.0
		for sign_value:float in [side,-side]:
			poi.anchor=foot+Vector2(sign_value*half,0)
			if _clear(world,s,room,obj,poi,foot) and _settle(world,obj,foot,poi,flag):return true
	elif _clear(world,s,room,obj,poi,foot) and _settle(world,obj,foot,poi,flag):return true
	return false

static func _attach(world,s:Dictionary,kind:String,flag:Dictionary,relocate:bool)->bool:
	for obj:Dictionary in s.loot:
		if not _ordinary(world,s,obj,kind): continue
		var order:Array=range(s.chunks.size())
		var first:=posmod(hash([world.run_seed,kind,obj.id,"poi-room-v1"]),order.size())
		for j in order.size():
			var room:Dictionary=s.chunks[order[(j+first)%order.size()]]
			if not relocate:
				if _try(world,s,room,obj,kind,obj.foot,flag):return true
				continue
			if room.id in ["wood_cabin","short_gap","hollow_oak"]: continue
			var others:Array[Dictionary]=[]
			for other:Dictionary in s.loot:
				if other.id!=obj.id:others.append(other)
			# A private seed rotation samples free flat locations within the
			# existing room. The original reward ID and payout never change.
			var offsets:=range(-24,733,12)
			var start:=posmod(hash([world.run_seed,kind,obj.id,room.id,"poi-foot-v1"]),offsets.size())
			for i in offsets.size():
				var x:float=world._at(room.origin,offsets[(i+start)%offsets.size()],room.mirrored)
				var y:float=world.floor_y_at(STAGE,x)
				if x<world.Forest.ROOMS_FROM+12.0 or absf(y-world.FLOOR)>.05:continue
				if not world.LootProps._clear(world,STAGE,s,others,obj.kind,x,y):continue
				if _try(world,s,room,obj,kind,Vector2(x,y),flag):return true
	return false

static func install(world,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([world.run_seed,"plains-poi-v1"]),4)==0: return
	var first:=posmod(hash([world.run_seed,"plains-poi-kind-v1"]),KINDS.size())
	var flag:=Flag.layout_for(world)
	# Try the old foot first. If it has no safe room for the picture,
	# re-seat a single original reward in a clear existing optional room.
	for relocate:bool in [false,true]:
		for i in KINDS.size():
			if _attach(world,s,KINDS[(first+i)%KINDS.size()],flag,relocate): return
