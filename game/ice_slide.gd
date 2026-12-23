extends RefCounted
## Slippery ice glaze on an original optional, flat ice shelf. The lower
## ground route, ledges, stairs, enemies and falling boss arena are unchanged.
const STAGE := 2
const SUPPORT_FROM := 262.0
const SUPPORT_WIDTH := 188.0
const SITE_FROM := 330.0
const SITE_WIDTH := 78.0
const LEVEL := 109.0
const ACCELERATION := 980.0
const COAST_BRAKE := 720.0
const TURN_BRAKE := 1900.0
var momentum := 0.0
var _entry := false

static func install(world,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([world.run_seed,"optional-ice-glaze-v1"]),2)!=0: return
	for room:Dictionary in s.chunks:
		if room.get("landmark","")!="sled_shelf": continue
		var y:float=world.FLOOR-LEVEL
		var support:=Rect2(world._left(room.origin,SUPPORT_FROM,SUPPORT_WIDTH,room.mirrored),y,SUPPORT_WIDTH,15.0)
		if not support in s.scaffolds: continue
		var rect:=Rect2(world._left(room.origin,SITE_FROM,SITE_WIDTH,room.mirrored),y,SITE_WIDTH,15.0)
		# Do not change any original collision or encounter. The glossy top
		# has a grippy approach and runoff on either end of the same shelf.
		s.ice_slide={"rect":rect,"support":support,"mirrored":room.mirrored}
		return

func reset()->void:
	momentum=0.0
	_entry=false

static func on_support(r,layout:Dictionary)->bool:
	if layout.is_empty() or r.stage!=STAGE or r.state!="combat" or r.hp<=0.0: return false
	if not r.grounded or r.climbing or r.ascent_rail.has_area() or r.dropping_through or r.diving or r.creep_ride.attached(): return false
	if r.gear_dash_active() or r.night_controls_locked() or r.archer_plant>0.0 or r.archer_release>0.0 or r.gust_push!=0.0: return false
	var support:Rect2=layout.support
	return absf(r.p.y-support.position.y)<=.08 and r.p.x>=support.position.x and r.p.x<support.end.x

static func on_ice(r,layout:Dictionary)->bool:
	if not on_support(r,layout): return false
	var rect:Rect2=layout.rect
	return r.p.x>=rect.position.x and r.p.x<rect.end.x

func velocity(r,desired:float,cap:float,dt:float)->float:
	if r.stage!=STAGE:
		reset()
		return desired
	var layout:Dictionary=r.world.ice_slide_layout(r.stage)
	_entry=on_support(r,layout)
	if not _entry or not on_ice(r,layout):
		momentum=0.0
		return desired
	# Existing speed, difficulty, equipment and debuffs remain the limit.
	# Holding a direction gradually accelerates; letting go coasts briefly;
	# pressing against the slide stops it faster than simply letting go.
	momentum=clampf(momentum,-cap,cap)
	var brake:=ACCELERATION
	if absf(desired)<.001: brake=COAST_BRAKE
	elif momentum*desired<0.0: brake=TURN_BRAKE
	return move_toward(momentum,clampf(desired,-cap,cap),brake*dt)

func finish(r,old_x:float,requested:float,dt:float)->void:
	if not _entry:
		reset()
		return
	var layout:Dictionary=r.world.ice_slide_layout(r.stage)
	var actual:float=r.p.x-old_x
	if not on_ice(r,layout) or absf(actual-requested)>.015 or dt<=0.0:
		reset()
		return
	# Carry only a completed, unclipped walking step on this same shelf,
	# even on the first frame walking onto ice from its ordinary approach.
	momentum=actual/dt
