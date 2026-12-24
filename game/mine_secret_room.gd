extends RefCounted
## A sealed, elevated store gallery above an ordinary Mine approach.
## Before reveal it is background artwork, not invisible collision or loot.
## Revealing the cracked entrance exposes a real ladder and a walkable room.
const STAGE := 1
const ACTION := "open_secret_room"
const WIDTH := 252.0
const FLOOR_RISE := 190.0
const SHELF_RISE := 82.0
const REACH := 48.0
const LEVEL := 8.0
const ENTRY_MARGIN := 54.0

static func _ordinary(w,stage:int,s:Dictionary)->Dictionary:
	# The old niche, the lever cache, fork and parkour prize have their own
	# routes. Reuse an ordinary container, never add another roll.
	for kind:String in ["chest","crate"]:
		for obj:Dictionary in s.loot:
			if obj.kind!=kind or obj.get("indoor",false) or obj.get("bridge_prize",false): continue
			if obj.has("cache") or obj.has("secret") or obj.has("key_cache") or obj.has("plains_poi"): continue
			if obj.id==s.get("fork",{}).get("reward_id",-1): continue
			if s.get("waysides",[]).any(func(scene):return scene.get("supply_id",-1)==obj.id): continue
			if absf(obj.foot.y-w.floor_y_at(stage,obj.foot.x))>.05: continue
			return obj
	return {}

static func _reserved(w,stage:int,s:Dictionary,target:Dictionary)->Array:
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	for p:Dictionary in s.props:
		occupied.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for obj:Dictionary in s.loot:
		if obj.id==target.id: continue
		var dims:Vector2=w.LootProps.SIZES.get(obj.kind,Vector2(45,46))
		occupied.append(Rect2(obj.foot-Vector2(dims.x*.5+22,dims.y+18),dims+Vector2(44,18)))
		# Never overlap an existing chest lever's context.
		if obj.has("cache"):
			occupied.append(Rect2(obj.cache.lever-Vector2(112,60),Vector2(224,90)))
	for e:Array in s.enemies: occupied.append(Rect2(e[1]-38,e[2]-89,76,89))
	for scene:Dictionary in s.get("waysides",[]): occupied.append(scene.bounds.grow(8))
	if not s.get("fork",{}).is_empty():
		var f:Dictionary=s.fork
		occupied.append(Rect2(f.left-46,0,f.right-f.left+92,720))
	for room:Dictionary in s.chunks:
		if room.id in ["wood_cabin","short_gap"]:
			occupied.append(Rect2(room.origin-18,0,w.MODULE_WIDTH+36,720))
		if room.id==w.OptionalRoutes.MINE.id:
			# The functioning lift and its remote controls stay separate.
			occupied.append(Rect2(room.origin-20,0,w.MODULE_WIDTH+40,720))
	var gap=w.short_gap(stage)
	if gap:
		occupied.append(Rect2(gap.left-76,0,gap.span()+152,720))
		var key:Vector2=gap.key_foot()
		occupied.append(Rect2(key-Vector2(104,72),Vector2(208,104)))
	if s.has("swing"):
		var swing:Dictionary=s.swing
		occupied.append(Rect2(swing.base-Vector2(95,150),Vector2(190,200)))
	return occupied

static func _at(left:float,local:float,mirror:bool)->float:
	return left+(WIDTH-local if mirror else local)

static func _rect(left:float,local:float,y:float,width:float,height:float,mirror:bool)->Rect2:
	return Rect2(_at(left,local+width if mirror else local,mirror),y,width,height)

static func _make(w,stage:int,s:Dictionary,target:Dictionary,entry_x:float,mirror:bool,occupied:Array)->Dictionary:
	var entry:=Vector2(entry_x,float(w.floor_y_at(stage,entry_x)))
	for dx:float in [-46,-34,-25,0,25,34,46]:
		if absf(w.floor_y_at(stage,entry_x+dx)-entry.y)>.05: return {}
	var left:float=entry_x-(WIDTH-ENTRY_MARGIN if mirror else ENTRY_MARGIN)
	var base:float=w.FLOOR-FLOOR_RISE
	var top:float=base-SHELF_RISE
	var deck:=Rect2(left,base,WIDTH,15)
	var shelf:=_rect(left,123,top,103,15,mirror)
	var walls:Array[Rect2]=[
		Rect2(left,top-37,24,SHELF_RISE+37),
		Rect2(left+WIDTH-24,top-37,24,SHELF_RISE+37)]
	var rails:Array[Rect2]=[
		Rect2(entry_x-22,base,44,entry.y-base),
		Rect2(_at(left,154,mirror)-22,top,44,base-top)]
	var prize:=Vector2(_at(left,193,mirror),top)
	var visible:=Rect2(left-14,top-50,WIDTH+28,w.FLOOR+100-(top-50))
	if visible.position.x<s.chunks[0].origin+35 or visible.end.x>s.crossing.left-290: return {}
	for rect:Rect2 in occupied:
		if rect.intersects(visible): return {}
	# Pillars attach to the same floor used by walking; the foreground
	# terrain hides the few sunk pixels at each inclined foot.
	var columns:Array[Rect2]=[]
	for x:float in [left+16,left+WIDTH-16]:
		var y:float=maxf(w.floor_y_at(stage,x-10),maxf(w.floor_y_at(stage,x),w.floor_y_at(stage,x+10)))
		if y-base<96: return {}
		columns.append(Rect2(x-12,base+7,24,y-(base+7)+2.0))
	return {"entry":entry,"deck":deck,"shelf":shelf,"walls":walls,"rails":rails,
		"columns":columns,"bounds":visible,"reward_id":target.id,"reward_foot":prize,
		"opened_at":-1.0,"mirrored":mirror}

static func install(w,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([w.run_seed,"mine-store-room-v1"]),3)==0: return
	var target:=_ordinary(w,stage,s)
	if target.is_empty(): return
	var occupied:=_reserved(w,stage,s,target)
	var sections:Array[Dictionary]=s.terrain.sections
	var initial:=posmod(hash([w.run_seed,"mine-store-room-join"]),sections.size()-1)
	for j in sections.size()-1:
		var sec:Dictionary=sections[(initial+j)%(sections.size()-1)]
		var prefer_mirror:bool=posmod(hash([w.run_seed,j,"mine-store-room-facing"]),2)==1
		for mirror:bool in [prefer_mirror,not prefer_mirror]:
			for offset:float in [56,50,66,78]:
				var x:float=sec.finish+offset if mirror else sec.start-offset
				var site:=_make(w,stage,s,target,x,mirror,occupied)
				if site.is_empty(): continue
				s.secret_room=site
				target.foot=site.reward_foot
				target.room_hidden=true
				return

static func nearby(r)->bool:
	if r.stage!=STAGE or r.state!="combat" or r.hp<=0 or r.night_controls_locked(): return false
	var room:Dictionary=r.world.secret_room_layout(STAGE)
	if room.is_empty() or room.opened_at>=0.0: return false
	if not r.grounded or r.climbing or r.dropping_through or r.gear_dash_active() or r.creep_ride.attached(): return false
	var delta:Vector2=room.entry-r.p
	return absf(delta.x)<=REACH and absf(delta.y)<=LEVEL and r.clear_line(r.p-Vector2(0,30),room.entry-Vector2(0,27))

static func use(r)->bool:
	if not nearby(r): return false
	var room:Dictionary=r.world.secret_room_layout(STAGE)
	var s:Dictionary=r.world._stages[STAGE]
	for obj:Dictionary in r.loot.objects:
		if obj.id!=room.reward_id or not obj.get("room_hidden",false): continue
		room.opened_at=r.elapsed
		obj.room_hidden=false
		for spec:Dictionary in s.loot:
			if spec.id==room.reward_id: spec.room_hidden=false;break
		# Native support, contact, projectiles and foe navigation all read
		# these same arrays. No separate render-only or actor-only collider.
		s.rocks.append_array(room.walls)
		s.scaffolds.append_array([room.deck,room.shelf])
		s.ladders.append_array(room.rails)
		r.world._add_light(s,room.entry.x,room.entry.y-18,115,Color("#ffc78b"))
		r.world._add_light(s,room.shelf.get_center().x,room.shelf.position.y-20,170,Color("#ffc78b"))
		r._refresh_combat_geometry()
		r.effects.append({"pos":room.entry-Vector2(0,25),"kind":"dust","life":.42,"amount":0})
		r.audio_cue.emit("rung")
		return true
	return false
