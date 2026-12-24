extends RefCounted
## A cracked niche on an already-existing optional mine siding. It hides
## one normally rolled chest, never a new reward or a solid on the main path.
const STAGE := 1
const ACTION := "secret_wall"
const SITE := Vector2(595.0,166.0) # local x, height above the floor
const WIDTH := 64.0
const HEIGHT := WIDTH*201.0/191.0
# The approved revealed niche is wider than its closed face at same height.
const OPEN_WIDTH := HEIGHT*309.0/228.0
const REACH := 50.0
const LEVEL := 5.0

static func hidden(obj:Dictionary)->bool:
	return obj.has("secret") and float(obj.secret.revealed_at)<0.0

static func install(world,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([world.run_seed,"secret-cache-v1"]),2)!=0: return
	var target:Dictionary={}
	for obj:Dictionary in s.loot:
		if obj.get("bridge_prize",false): continue
		# Never stack a secret on the original lower lever/cache lock. The
		# separate parkour chest sits on a platform, not the sampled floor.
		if obj.has("cache") or obj.has("key_cache"): return
		if obj.kind=="chest" and absf(float(world.floor_y_at(stage,obj.foot.x))-obj.foot.y)<.05:
			target=obj
	if target.is_empty(): return
	for room:Dictionary in s.chunks:
		if room.get("landmark","")!="cart_siding": continue
		var foot:=Vector2(world._at(room.origin,SITE.x,room.mirrored),world.FLOOR-SITE.y)
		# Enough real, uninterrupted decking for both approaches and the art.
		var seated:=false
		for deck:Rect2 in s.scaffolds:
			if absf(deck.position.y-foot.y)<.05 and foot.x-REACH>=deck.position.x and foot.x+REACH<=deck.end.x:
				seated=true
				break
		if not seated: continue
		var bounds:=Rect2(foot-Vector2(OPEN_WIDTH*.5+3.0,HEIGHT+3.0),Vector2(OPEN_WIDTH+6.0,HEIGHT+3.0))
		var occupied:Array=s.rocks+s.scaffolds+s.ladders
		for prop:Dictionary in s.props:
			occupied.append(Rect2(Vector2(prop.x-prop.w*.5,prop.y-prop.h),Vector2(prop.w,prop.h)))
		for obj:Dictionary in s.loot:
			if obj==target: continue
			var dims:Vector2=world.LootProps.SIZES.get(obj.kind,Vector2(45,46))
			occupied.append(Rect2(obj.foot-Vector2(dims.x*.5+12.0,dims.y+8.0),dims+Vector2(24,8)))
		for spawn:Array in s.enemies:
			occupied.append(Rect2(Vector2(spawn[1]-25.0,spawn[2]-77.0),Vector2(50,77)))
		var clear:=true
		for rect:Rect2 in occupied:
			if rect.intersects(bounds):
				clear=false
				break
		if not clear: continue
		target.foot=foot
		target.secret={"revealed_at":-1.0}
		return

static func nearby(r,obj:Dictionary)->bool:
	if not hidden(obj) or obj.state!="ready" or r.stage!=STAGE or r.state!="combat" or r.hp<=0.0: return false
	if not r.grounded or r.climbing or r.dropping_through or r.gear_dash_active() or r.night_controls_locked() or r.creep_ride.attached(): return false
	var delta:Vector2=obj.foot-r.p
	return absf(delta.x)<=REACH and absf(delta.y)<=LEVEL and r.clear_line(r.p-Vector2(0,30),obj.foot-Vector2(0,HEIGHT*.5))

static func reveal(r,obj:Dictionary)->bool:
	if not nearby(r,obj): return false
	obj.secret.revealed_at=r.elapsed
	r.effects.append({"pos":obj.foot-Vector2(0,HEIGHT*.36),"kind":"dust","life":.32,"amount":0})
	r.audio_cue.emit("hit")
	return true
