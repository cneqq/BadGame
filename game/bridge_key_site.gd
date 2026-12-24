extends RefCounted
## The lock's collectible belongs to a prior REAL room, never the gap
## approach. Pick a foot on ordinary terrain after all gameplay layout has
## settled. Visual props don't support or block movement.
const Flag := preload("res://game/arena_challenge.gd")
const Lift := preload("res://game/mine_lift.gd")
const HALF := 24.0
const BODY_HEIGHT := 55.0

# Separate slot decision from the seeded room/mirror/terrain streams. Put
# at least two real rooms before the gap where possible; even with the
# cabin in the first slot, a normal room always precedes the collectible.
static func slot(seed_value:int,stage:int,cabin:int)->int:
	var eligible:Array[int]=[]
	for k in range(1,4):
		if k==cabin or (k==1 and cabin==0): continue
		eligible.append(k)
	return eligible[posmod(hash([seed_value,stage,"bridge-room-slot-v2"]),eligible.size())]

static func install(w,stage:int,s:Dictionary)->bool:
	var gap=w.short_gap(stage)
	if gap==null: return true
	var props:Array=[]
	var solid:Array=s.rocks+s.scaffolds+s.ladders
	for p:Dictionary in s.props:
		props.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for site:Dictionary in s.get("waysides",[]):
		props.append(site.bounds)
	for o:Dictionary in s.loot:
		var dims:Vector2=w.LootProps.SIZES.get(o.kind,Vector2(45,46))
		props.append(Rect2(o.foot-Vector2(dims.x*.5,dims.y),dims))
		if o.has("plains_poi"): props.append(w.PlainsPoi.bounds(o.plains_poi))
	var flag:Dictionary=Flag.layout_for(w) if stage==0 else {}
	var earlier:Array[Dictionary]=[]
	for room:Dictionary in s.chunks:
		if room.origin>=gap.origin_x: break
		if room.id in ["wood_cabin","short_gap"]: continue
		earlier.append(room)
	# Prefer the nearest real room to the west, then previous rooms. Sample
	# each room’s 144 positions in a seeded coprime permutation. Most maps finish within
	# a few plane checks, instead of scanning the entire map on mobile.
	for k in earlier.size():
		var backup:Dictionary={}
		var room:Dictionary=earlier[earlier.size()-1-k]
		var offset:=posmod(hash([w.run_seed,stage,room.id,"bridge-key-pos-v2"]),144)
		for j in 144:
			var foot:=Vector2(room.origin+44+4*((offset+j*37)%144),w.FLOOR)
			if not _geometry_clear(w,stage,s,solid,foot,room,flag): continue
			var detail:=_detail(props,solid,foot)
			if detail>=0.0 and detail<=120.0:
				gap.set_key_site(foot,room.id,room.origin)
				return true
			if backup.is_empty(): backup={"foot":foot,"room":room.id,"origin":room.origin}
		# Prefer a safe stance in THIS room over an artificial long search
		# back through further structures. The icon is painted in front of props.
		if not backup.is_empty():
			gap.set_key_site(backup.foot,backup.room,backup.origin)
			return true
		# Check the narrow clear edges of THIS room before trying an older
		# room. A centered 19px hero needs a 20px stance, not the broad
		# 44px composition margin used to prefer a key beside scenery.
		for dx:int in range(24,637,2):
			var foot:=Vector2(room.origin+dx,w.FLOOR)
			if _geometry_clear(w,stage,s,solid,foot,room,flag,20.0):
				gap.set_key_site(foot,room.id,room.origin)
				return true
	# A new candidate with no legal site can now be rejected in favor of
	# the original safe layout instead of failing generation.
	return false

static func _geometry_clear(w,stage:int,s:Dictionary,solid:Array,foot:Vector2,room:Dictionary,flag:Dictionary,half:float=HALF)->bool:
	for a:float in [-half,0.0,half]:
		if absf(w.floor_y_at(stage,foot.x+a)-foot.y)>.05: return false
	var body:=Rect2(foot-Vector2(half,BODY_HEIGHT),Vector2(half*2,BODY_HEIGHT-.06))
	for rect:Rect2 in solid:
		if body.intersects(rect): return false
	# None of the unrelated gameplay objects may share the pickup prompt.
	# Chest/lever/interact reach is broader than the visible prop footprint.
	for obj:Dictionary in s.loot:
		var delta:Vector2=obj.foot-foot
		if obj.kind=="chest" and absf(delta.x)<107.0 and absf(delta.y)<44.0: return false
		if obj.has("cache") and _near(obj.cache.lever,foot,99.0,15.0): return false
		if obj.has("secret") and _near(obj.foot,foot,93.0,11.0): return false
		if body.intersects(Rect2(obj.foot-Vector2(25,49),Vector2(50,49))): return false
		if obj.has("plains_poi") and body.intersects(w.PlainsPoi.bounds(obj.plains_poi)): return false
	if not flag.is_empty() and _near(flag.foot,foot,99.0,14.0): return false
	if stage==1 and room.id==w.OptionalRoutes.MINE.id:
		if absf(w._at(room.origin,Lift.X,room.mirrored)-foot.x)<86.0: return false
	for e:Array in s.enemies:
		if absf(foot.x-e[1])<52.0 and absf(foot.y-e[2])<76.0: return false
	return true

static func _near(a:Vector2,b:Vector2,x:float,y:float)->bool:
	return absf(a.x-b.x)<x and absf(a.y-b.y)<y

static func _detail(props:Array,solid:Array,foot:Vector2)->float:
	var key_box:=Rect2(foot-Vector2(13,28),Vector2(26,28))
	var closest:=INF
	for rect:Rect2 in props+solid:
		if rect.intersects(key_box): return -1.0
		# Nearby visible tower/wall, post, lamp, scaffold or crate.
		var dx:=maxf(rect.position.x-foot.x,maxf(0,foot.x-rect.end.x))
		var dy:=maxf(rect.position.y-foot.y,maxf(0,foot.y-rect.end.y))
		closest=minf(closest,Vector2(dx,dy*.65).length())
	return closest

# A moved bridge cannot reroll the number/types of encounters or any payout.
# Room/spawn locations are allowed to change; the original order of ordinary
# room species, the optional tags and all loot's persistent metadata stay.
static func same_budget(a:Dictionary,b:Dictionary)->bool:
	if a.enemies.size()!=b.enemies.size() or a.loot.size()!=b.loot.size(): return false
	for i in a.enemies.size():
		if a.enemies[i].size()!=b.enemies[i].size() or a.enemies[i][0]!=b.enemies[i][0] or (
			a.enemies[i].size()>5 and a.enemies[i][5]!=b.enemies[i][5]): return false
	for i in a.loot.size():
		for k:String in ["id","kind","gold","tier","potion","indoor","bridge_prize"]:
			if a.loot[i].get(k)!=b.loot[i].get(k): return false
		for k:String in ["cache","secret","key_cache"]:
			if a.loot[i].has(k)!=b.loot[i].has(k): return false
		if a.loot[i].has("plains_poi") and not b.loot[i].has("plains_poi"): return false
	for k:String in ["swing","crumble","fork"]:
		if a.has(k)!=b.has(k): return false
	var old_flag:Dictionary=a.get("bridge_flag",{})
	var new_flag:Dictionary=b.get("bridge_flag",{})
	if old_flag.is_empty()!=new_flag.is_empty(): return false
	for old_room:Dictionary in a.chunks:
		if not old_room.has("landmark"): continue
		var existed:=false
		for room:Dictionary in b.chunks:
			if room.id==old_room.id and room.get("landmark","")==old_room.landmark: existed=true;break
		if not existed: return false
	return true

# Match the canonical entries to the newly placed same-kind objects.
# If a baseline barrel has no sampled site, look for a wider set of legal
# floor positions without inventing rewards or changing anything else.
static func fit_loot(w,stage:int,s:Dictionary,expected:Array[Dictionary])->Array[Dictionary]:
	var fitted:Array[Dictionary]=[]
	var missing:Array[Dictionary]=[]
	var used:Dictionary={}
	for prior:Dictionary in expected:
		var found:Dictionary={}
		for obj:Dictionary in s.loot:
			if used.has(obj.id) or obj.kind!=prior.kind or obj.get("indoor",false)!=prior.get("indoor",false) or obj.get("bridge_prize",false)!=prior.get("bridge_prize",false): continue
			found=obj.duplicate(true); used[obj.id]=true; break
		if found.is_empty():
			missing.append(prior)
			continue
		_restore_meta(prior,found)
		fitted.append(found)
	for prior:Dictionary in missing:
		var safe:Vector2=Vector2(INF,INF)
		for room:Dictionary in s.chunks:
			if room.id in ["wood_cabin","short_gap"]: continue
			for dx in range(36,701,4):
				var x:float=room.origin+dx
				var y:float=w.floor_y_at(stage,x)
				if w.LootProps._clear(w,stage,s,fitted,prior.kind,x,y):
					safe=Vector2(x,y)
					break
			if is_finite(safe.x): break
		# Search wider undressed flat shoulders away from the events and
		# boss approach; don't insert an interactive object into the pit.
		if not is_finite(safe.x):
			for x in range(370,floori(s.crossing.left-120),4):
				var legal:=true
				for room:Dictionary in s.chunks:
					if room.id in ["wood_cabin","short_gap"] and x>=room.origin-50 and x<=room.origin+w.MODULE_WIDTH+50:
						legal=false;break
				if not legal: continue
				var y:float=w.floor_y_at(stage,x)
				if w.LootProps._clear(w,stage,s,fitted,prior.kind,x,y):
					safe=Vector2(x,y);break
		if not is_finite(safe.x): return s.loot
		var obj:=prior.duplicate(true)
		obj.foot=safe
		obj.erase("cache")
		fitted.append(obj)
	fitted.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return int(a.id)<int(b.id))
	if stage==1: w.LootProps._attach_mine_cache(w,s,fitted)
	return fitted

static func _restore_meta(prior:Dictionary,obj:Dictionary)->void:
	for key:String in ["id","gold","tier","potion","indoor","bridge_prize"]:
		if prior.has(key): obj[key]=prior[key]
		else: obj.erase(key)

# Last deterministic fallback: move the complete source slice of the first
# real room (including its original encounters, pickups and optional props)
# into the old arrival-gap slot and move only that gap back. All original
# reward IDs/balances survive. Joins, width and the boss approach stay.
static func relocate_original(w,stage:int,s:Dictionary)->Dictionary:
	var gap= s.short_gap
	var first:Dictionary=s.chunks[0]
	var second:Dictionary=s.chunks[1]
	var a:float=first.origin
	var b:float=second.origin
	var span:float=w.MODULE_WIDTH
	# Old arrival gap implies the cabin, if present, is at the far end.
	assert(first.id=="short_gap" and second.id not in ["short_gap","wood_cabin"])
	for list:String in ["rocks","scaffolds","ladders"]:
		for i in s[list].size():
			var rect:Rect2=s[list][i]
			rect.position.x+=_slice_delta(rect.get_center().x,a,b,span)
			s[list][i]=rect
	for list:String in ["props","lights"]:
		for item:Dictionary in s[list]:
			item.x+=_slice_delta(item.x,a,b,span)
	for enemy:Array in s.enemies:
		var dx:=_slice_delta(enemy[1],a,b,span)
		enemy[1]+=dx
		if enemy[3]>0.0: enemy[3]+=dx
		if enemy[4]>0.0: enemy[4]+=dx
	for obj:Dictionary in s.loot:
		var delta:=_slice_delta(obj.foot.x,a,b,span)
		if obj.has("plains_poi"):
			# The wagons and their supplies are one site. Their anchor and
			# chest may straddle a room edge; never translate them separately.
			var anchor_delta:=_slice_delta(obj.plains_poi.anchor.x,a,b,span)
			if not is_zero_approx(anchor_delta): delta=anchor_delta
			obj.plains_poi.anchor.x+=delta
		obj.foot.x+=delta
		if obj.has("cache"): obj.cache.lever.x+=delta
	if s.has("swing"):
		var swing:Dictionary=s.swing
		var delta:=_slice_delta(swing.base.x,a,b,span)
		var anchor:Rect2=swing.anchor
		anchor.position.x+=delta
		swing.anchor=anchor
		swing.base.x+=delta
		for i in swing.feet.size(): swing.feet[i].x+=delta
	# Join-based optional terrain, decks and reward destinations are outside
	# both slices, so the existing fork and crumble data remain as-is.
	first.origin=b
	second.origin=a
	s.chunks[0]=second
	s.chunks[1]=first
	gap.configure(0,b)
	gap.mine_floor=stage==1
	if stage==0:
		var flag:Dictionary=s.get("bridge_flag",{}).duplicate(true)
		if not flag.is_empty():
			flag.foot.x+=_slice_delta(flag.foot.x,a,b,span)
			flag.target.x+=_slice_delta(flag.target.x,a,b,span)
		s.bridge_flag_override=flag
	s.bridge_translated=true
	s.erase("bridge_raw")
	s.erase("bridge_flag")
	return s

static func _slice_delta(x:float,a:float,b:float,width:float)->float:
	if x>=a and x<a+width: return b-a
	if x>=b and x<b+width: return a-b
	return 0.0
