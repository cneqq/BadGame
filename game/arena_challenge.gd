extends RefCounted
## An optional way to meet the Plains' original miniboss, not another spawn
## or a gate. The generator and reward path keep their existing inputs.
const STAGE := 0
const ACTION := "arena_challenge"
const REACH := 56.0
const LEVEL := 8.0
const FLAG_HALF := 24.0
const FLAG_HEIGHT := 76.0
const BOSS_MIN := 120
const BOSS_MAX := 384
const MAX_STANDING_RISE := 72.0

var _planned := false
var _layout: Dictionary = {}
var _entrant: Dictionary = {}
var _started_at := -1.0
var _completed_at := -1.0

static func layout_for(world) -> Dictionary:
	var bridge_override=world.bridge_flag_override()
	if bridge_override!=null: return bridge_override.duplicate()
	if posmod(hash([world.run_seed,STAGE,"voluntary-plains-trial-v1"]),2)!=0: return {}
	var target := Vector2.ZERO
	for spawn: Array in world.enemies(STAGE):
		if int(spawn[0])==world.PLAINS_MINIBOSS_SPECIES:
			target=Vector2(float(spawn[1]),float(spawn[2]))
			break
	if target==Vector2.ZERO: return {}
	var origin := -1.0
	for room: Dictionary in world.chunks(STAGE):
		if room.id in ["wood_cabin","short_gap"]: continue
		if target.x>=float(room.origin) and target.x<float(room.origin)+world.MODULE_WIDTH:
			origin=float(room.origin)
			break
	if origin<0.0: return {}
	var first: int = 1 if posmod(hash([world.run_seed,"voluntary-trial-side"]),2)==0 else -1
	var rocks:Array=world.rocks(STAGE)
	var platforms:Array=rocks+world.scaffolds(STAGE)
	var solids:Array=platforms+world.ladders(STAGE)
	for dx: int in range(BOSS_MIN,BOSS_MAX+1,8):
		for side: int in [first,-first]:
			var x: float = target.x+side*dx
			if x<origin+FLAG_HALF+12.0 or x>origin+world.MODULE_WIDTH-FLAG_HALF-12.0: continue
			var foot:=Vector2(x,float(world.floor_y_at(STAGE,x)))
			if absf(foot.y-target.y)>.05: continue
			if _clear_site(world,solids,rocks,foot,Rect2()): return {"foot":foot,"target":target}
	# A low real rock or deck is also a flat optional foothold, provided
	# both the marker geometry and a normal jump approach fit it.
	for dx:int in range(BOSS_MIN,BOSS_MAX+1,6):
		for side:int in [first,-first]:
			var x:float=target.x+side*dx
			if x<origin+FLAG_HALF+12.0 or x>origin+world.MODULE_WIDTH-FLAG_HALF-12.0: continue
			for top:Rect2 in platforms:
				var foot:=Vector2(x,top.position.y)
				var rise:=target.y-foot.y
				if rise<30.0 or rise>MAX_STANDING_RISE or x<top.position.x+FLAG_HALF+7.0 or x>top.end.x-FLAG_HALF-7.0: continue
				if not _has_jump_approach(world,platforms,top,foot): continue
				if _clear_site(world,solids,rocks,foot,top): return {"foot":foot,"target":target}
	return {}

static func _has_jump_approach(world,platforms:Array,top:Rect2,foot:Vector2)->bool:
	# Even the slowest unupgraded hero reaches a 72px top with a stock
	# jump from this nearby flat runway. No other ledge is required.
	for side:float in [-1.0,1.0]:
		var edge:=top.position.x if side<0.0 else top.end.x
		var start:=edge+side*57.0
		var floor_y:float=world.floor_y_at(STAGE,start)
		if absf(floor_y-foot.y)>MAX_STANDING_RISE or floor_y<foot.y: continue
		var path:=Rect2(minf(start,edge)-19.0,foot.y-63.0,95.0,floor_y-foot.y+63.0)
		var clear:=true
		for s:Rect2 in platforms:
			if s!=top and s.intersects(path): clear=false;break
		if clear and absf(float(world.floor_y_at(STAGE,start+side*20.0))-floor_y)<.05: return true
	return false

static func _clear_site(world,solids:Array,rocks:Array,foot:Vector2,support:Rect2)->bool:
	if absf(foot.x-float(world.gate_x(STAGE)))<225.0 or absf(foot.x-float(world.cabin(STAGE)))<150.0:
		return false
	# Check footing on both sides. A pre-existing jump or ladder farther
	# away stays passable and does not become an invisible arena boundary.
	if not support.has_area():
		for x:int in range(floori(foot.x-75.0),ceili(foot.x+75.0)+1,5):
			if absf(float(world.floor_y_at(STAGE,x))-foot.y)>.05: return false
	var body:=Rect2(foot-Vector2(FLAG_HALF+12.0,FLAG_HEIGHT+6.0),Vector2((FLAG_HALF+12.0)*2.0,FLAG_HEIGHT+6.0))
	var approach:=Rect2(foot-Vector2(70.0,55.0),Vector2(140.0,55.0))
	for solid:Rect2 in solids:
		if solid!=support and (body.intersects(solid) or (solid in rocks and approach.intersects(solid))): return false
	for prop:Dictionary in world.props(STAGE):
		if body.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)): return false
	for spawn:Array in world.enemies(STAGE):
		if absf(foot.x-float(spawn[1]))<91.0 and absf(foot.y-float(spawn[2]))<84.0: return false
	for room:Dictionary in world.chunks(STAGE):
		if room.id!=world.OptionalRoutes.PLAINS.id: continue
		var well:Vector2=world.OptionalRoutes.PLAINS_WELL
		var x:float=world._at(room.origin,well.x,room.mirrored)
		if absf(foot.x-x)<114.0 and absf(foot.y-(world.FLOOR-well.y))<78.0: return false
	for obj:Dictionary in world.loot_props(STAGE):
		var margin:=126.0 if obj.kind in [world.LootProps.CHEST,world.LootProps.BARREL] else 89.0
		if absf(foot.x-float(obj.foot.x))<margin and absf(foot.y-float(obj.foot.y))<84.0: return false
	return true

func reset() -> void:
	# The original spawning plan remains intact; only the run-local encounter resets.
	_planned=false
	_layout={}
	_entrant={}
	_started_at=-1.0
	_completed_at=-1.0

func enter(r) -> void:
	if r.stage!=STAGE: return
	if not _planned:
		_layout=layout_for(r.world)
		_planned=true
	if _layout.is_empty(): return
	for i:int in range(r.foes.size()):
		var e:Dictionary=r.foes[i]
		if not e.mini_boss: continue
		if _completed_at>=0.0:
			r.foes.remove_at(i)
			return
		# Re-entering refreshes normal navigation fields, not spent state or
		# health. A pending lethal hit still settles through the death loop.
		if _started_at>=0.0 and not _entrant.is_empty():
			e.hp=_entrant.hp
			if e.hp<=0.0:
				e.slain_by_hero=_entrant.get("slain_by_hero",false)
				e.slain_by_kind=_entrant.get("slain_by_kind","")
		_entrant=e
		if _started_at<0.0: r.foes.remove_at(i)
		return

func _near(r) -> bool:
	if _layout.is_empty() or r.stage!=STAGE or r.state!="combat" or r.hp<=0.0: return false
	if not r.grounded or r.climbing or r.ascent_rail.has_area() or r.dropping_through or r.night_controls_locked() or r.gear_dash_active() or r.archer_release>0.0:
		return false
	var delta:Vector2=_layout.foot-r.p
	return absf(delta.x)<=REACH and absf(delta.y)<=LEVEL and r.clear_line(r.p-Vector2(0,30),_layout.foot-Vector2(0,30))

func can_use(r) -> bool:
	return _started_at<0.0 and not _entrant.is_empty() and _near(r)

func use(r) -> bool:
	if not can_use(r): return false
	_started_at=r.elapsed
	# Restore the underlying spawn order as well as the reserved identity.
	# Nearby optional foes or pit enemies may still have larger original IDs.
	var index:int=r.foes.size()
	for i:int in range(r.foes.size()):
		if int(r.foes[i].combat_id)>int(_entrant.combat_id):
			index=i
			break
	r.foes.insert(index,_entrant)
	r.audio_cue.emit("tap")
	return true

func settle(r,e:Dictionary) -> void:
	if r.stage!=STAGE or _started_at<0.0 or _completed_at>=0.0 or not is_same(e,_entrant) or e.hp>0.0: return
	_completed_at=r.elapsed
	_entrant={}

func snapshot(r) -> Dictionary:
	if r.stage!=STAGE or _layout.is_empty(): return {}
	var since:=_completed_at if _completed_at>=0.0 else _started_at
	var phase:="spent" if _completed_at>=0.0 else ("active" if _started_at>=0.0 else "ready")
	return {"foot":_layout.foot,"target":_layout.target,"phase":phase,
		"age":maxf(0.0,float(r.elapsed)-since) if since>=0.0 else -1.0,"near":_near(r)}
