extends RefCounted
## Small, readable dioramas on otherwise empty flat shoulders between rooms.
## They have their own visual-only list: gameplay systems must never treat an
## illustrated ruin or cart as a ladder, collision surface or extra reward.
# [hero-size silhouette, secondary piece, primary width, secondary width].
const GROUPS := [
	[["flag_wall","bones",97,31],["wagon","grass",98,31],["cart","flag_wall",82,58]],
	[["hoist","minecart",96,55],["blocked_adit","ore",100,47],["winch","lamp",85,48]],
	[["falls","shards",125,48],["sled","boulders",104,52],["crystals","broken_sled",73,81]]
]
# Crops trim padding to the dense base line measured on the supplied PNGs;
# a one-pixel overlap with the ground hides residual antialiasing.
const SPRITES := {
	"flag_wall":["regions/forest/decor/flag_wall.png",Rect2(3,2,403,344)],
	"cart":["regions/forest/decor/cart.png",Rect2(2,3,432,287)],
	"wagon":["expansion/plains/abandoned_wagon.png",Rect2(37,96,266,176)],
	"bones":["expansion/atlases/plains.webp",Rect2(40,822,303,274)],
	"grass":["expansion/atlases/plains.webp",Rect2(810,848,300,223)],
	"hoist":["regions/cave/decor/hoist.png",Rect2(2,3,442,360)],
	"minecart":["regions/cave/decor/minecart.png",Rect2(2,2,350,266)],
	"blocked_adit":["expansion/atlases/mine.webp",Rect2(1195,66,297,252)],
	"ore":["expansion/atlases/mine.webp",Rect2(432,844,288,230)],
	"winch":["expansion/atlases/mine.webp",Rect2(432,94,288,195)],
	"lamp":["expansion/atlases/mine.webp",Rect2(79,829,223,260)],
	"falls":["regions/ice/background/frozen_falls.png",Rect2(3,2,442,391)],
	"shards":["expansion/atlases/ice.webp",Rect2(801,507,318,136)],
	"sled":["regions/ice/decor/sled.png",Rect2(3,3,399,203)],
	"boulders":["regions/ice/decor/ice_boulders.png",Rect2(2,3,399,211)],
	"crystals":["regions/ice/decor/crystals.png",Rect2(3,3,403,366)],
	"broken_sled":["expansion/atlases/ice.webp",Rect2(1189,111,310,161)]
}
const TONE := [Color(.72,.74,.66),Color(.66,.69,.74),Color(.62,.75,.83)]
const GAP := 5.0
const PAD := 12.0
const Flag := preload("res://game/arena_challenge.gd")
static var _images:Dictionary={}

static func _reserved(w,stage:int,s:Dictionary)->Array:
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	for p:Dictionary in s.props:
		occupied.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for o:Dictionary in s.loot:
		var dims:Vector2=w.LootProps.SIZES.get(o.kind,Vector2(50,56))
		occupied.append(Rect2(o.foot-Vector2(dims.x*.5,dims.y),dims).grow(22))
		if o.has("plains_poi"): occupied.append(w.PlainsPoi.bounds(o.plains_poi))
	for e:Array in s.enemies: occupied.append(Rect2(e[1]-30,e[2]-84,60,84))
	for room:Dictionary in s.chunks:
		if room.id in ["wood_cabin","short_gap"]:
			occupied.append(Rect2(room.origin-18,0,w.MODULE_WIDTH+36,720))
	var gap=w.short_gap(stage)
	if gap:
		occupied.append(Rect2(gap.left-72,0,gap.span()+144,720))
		var foot:Vector2=gap.key_foot()
		occupied.append(Rect2(foot-Vector2(28,46),Vector2(56,46)))
	var f:Dictionary=s.get("fork",{})
	if not f.is_empty(): occupied.append(Rect2(f.left-46,0,f.right-f.left+92,720))
	var crumble:Dictionary=s.get("crumble",{})
	if not crumble.is_empty():
		occupied.append(Rect2(minf(crumble.a.x,crumble.b.x)-42,0,absf(crumble.a.x-crumble.b.x)+84,720))
	if stage==0:
		var flag:=Flag.layout_for(w)
		if not flag.is_empty(): occupied.append(Rect2(flag.foot-Vector2(45,90),Vector2(90,90)))
	return occupied

static func _piece(key:String,x:float,foot:float,width:float)->Dictionary:
	var src:Rect2=SPRITES[key][1]
	var h:=width*src.size.y/src.size.x
	return {"id":key,"rect":Rect2(x,foot+1.0-h,width,h)}

static func _try(w,stage:int,x:float,group:Array,reverse:bool,occupied:Array)->Dictionary:
	var left:String=group[1] if reverse else group[0]
	var right:String=group[0] if reverse else group[1]
	var a:float=group[3] if reverse else group[2]
	var b:float=group[2] if reverse else group[3]
	var span:=a+b+(GAP if right!="" else 0.0)
	var start:=x-span*.5
	var foot:float=w.floor_y_at(stage,start)
	var p:=_piece(left,start,foot,a)
	var parts:Array=[p]
	var area:Rect2=p.rect
	if right!="":
		var q:=_piece(right,start+a+GAP,foot,b)
		parts.append(q)
		area=area.merge(q.rect)
	var padded:=area.grow(PAD)
	for rect:Rect2 in occupied:
		if rect.intersects(padded): return {}
	# Foreground terrain and feet line up, even when a template is mirrored.
	for i in range(ceili(span/8)+1):
		if absf(w.floor_y_at(stage,minf(start+i*8,start+span))-foot)>.05: return {}
	return {"parts":parts,"bounds":area}

static func plan(w,stage:int,s:Dictionary)->Array:
	var result:Array=[]
	if stage<0 or stage>=GROUPS.size(): return result
	var occupied:=_reserved(w,stage,s)
	var variant:=posmod(hash([w.run_seed,stage,"wayside-art-v1"]),3)
	# One in each half when space allows. Prefer a pair; a cramped flat
	# shoulder can take its main landmark alone. Never move an encounter.
	for half_index in 2:
		var g:Array=GROUPS[stage][(variant+half_index)%3]
		var initial:=posmod(hash([w.run_seed,stage,half_index,"wayside-join-v1"]),2) if half_index>0 else 0
		var placed:=false
		for compact:bool in [false,true]:
			var layout:Array=[g[0],"",g[2],0] if compact else g
			for j in 2:
				var i:=half_index*2+(initial+j)%2
				var sec:Dictionary=s.terrain.sections[i]
				var reverse:=not compact and posmod(hash([w.run_seed,stage,i,"wayside-facing-v1"]),2)==1
				for dx:float in [-84,-98,-112,-132,-148,78,94,115,-167,139,-191,162,-215,190,-244,222,-272,-56,56]:
					var cx:float=sec.start+dx if dx<0 else sec.finish+dx
					if cx>=s.crossing.left-120: continue
					var site:=_try(w,stage,cx,layout,reverse,occupied)
					if site.is_empty(): continue
					site.join=i
					result.append(site)
					placed=true
					occupied.append(site.bounds)
					break
				if placed: break
			if placed: break
	# Dress an existing accessible supply, when it has its own empty shoulder.
	# Its ID, location, trigger, gold and contents remain untouched.
	var supply_group:Array=GROUPS[stage][(variant+2)%3]
	var room_start:float=s.chunks[0].origin
	for target:Dictionary in s.loot:
		if target.kind not in ["chest","crate"] or target.get("indoor",false) or target.has("cache") or target.has("secret") or target.has("plains_poi") or target.has("key_cache"): continue
		if target.id==s.get("fork",{}).get("reward_id",-1): continue
		var point:Vector2=target.foot
		if absf(point.y-w.floor_y_at(stage,point.x))>.05: continue
		for side:float in [-1,1]:
			var span:=minf(supply_group[2],84.0) # Second silhouette is the real supply itself.
			var width:float=w.LootProps.SIZES[target.kind].x
			var cx:=point.x+side*(width*.5+40.0+span*.5)
			if cx-span*.5<room_start+25 or cx+span*.5>=s.crossing.left-120: continue
			var crowded:=false
			for earlier:Dictionary in result:
				if absf(earlier.bounds.get_center().x-cx)<390: crowded=true
			if crowded: continue
			var site:=_try(w,stage,cx,[supply_group[0],"",span,0],false,occupied)
			if site.is_empty() or absf(site.bounds.end.y-1.0-point.y)>.05: continue
			site.supply_id=target.id
			result.append(site)
			return result
	return result

static func draw(v:CanvasItem,stage:int,sites:Array,cam:float,bounds:Rect2)->void:
	for site:Dictionary in sites:
		var area:Rect2=site.bounds
		if area.end.x<cam+bounds.position.x or area.position.x>cam+bounds.end.x: continue
		for p:Dictionary in site.parts:
			var row:Array=SPRITES[p.id]
			var path:String="res://assets/"+str(row[0])
			if not _images.has(path): _images[path]=load(path) as Texture2D
			var art:Texture2D=_images[path]
			if not art: continue
			var r:Rect2=p.rect
			r.position.x-=cam
			v.draw_texture_rect_region(art,r,row[1],TONE[stage])
			if p.id=="blocked_adit":
				# Board up the painted mouth. It is not a door or secret entrance.
				for pair:Array in [[Vector2(.37,.84),Vector2(.66,.67)],[Vector2(.39,.66),Vector2(.63,.91)]]:
					var from:Vector2=r.position+r.size*pair[0]
					var to:Vector2=r.position+r.size*pair[1]
					v.draw_line(from,to,Color("#362f30"),6.0,true)
					v.draw_line(from,to,Color("#766551"),3.0,true)
