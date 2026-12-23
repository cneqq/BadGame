extends RefCounted
## Run-local one-way creature support. It is not a map platform: bodies
## still take damage normally, and the deck list used by combat never changes.
const ELITES := preload("res://game/elite_creeps.gd")
const SPECIES := ["creature_ram","creature_mole","creature_toad","creature_bird","creature_moth"]
const SHAKE_AFTER := .70
const EPS := .05
var carrier: Dictionary = {}
var previous := Vector2.ZERO
var hostile_time := 0.0

static func ordinary(e:Dictionary) -> bool:
	return SPECIES.has(e.get("sprite","")) and not e.get("is_boss",false) and not e.get("mini_boss",false) and not e.get("elite_add",false) and ELITES.kind(e).is_empty()

static func rideable(r,e:Dictionary) -> bool:
	var cast:Dictionary=e.get("creep_cast",{})
	var special_motion:bool=not cast.is_empty() and (cast.get("phase")!="tell" or cast.get("kind")=="moth")
	return ordinary(e) and e.hp>0.0 and not e.falling and not special_motion and e.charge_timer<=0.0 and is_nan(e.ladder_exit) and not (r.hero==2 and r.butcher.holding(e))

static func top(r,e:Dictionary) -> float:
	var lift:float=r.foe_hover(e)
	# Body contact and riding use the same upper edge on ground enemies.
	# On flyers the useful perch is the back, not the top of a wing.
	return e.y-lift-(clampf(e.h*.52,18.0,36.0) if e.hover>0.0 else clampf(e.h*.62,18.0,48.0))

static func half_width(e:Dictionary)->float:
	return clampf(e.h*.34,18.0,31.0)

static func clear_pose(r,feet:Vector2)->bool:
	if feet.x<r.PLAYER_HALF or feet.x>r.width()-r.PLAYER_HALF or feet.y<69.0: return false
	var body:=Rect2(feet-Vector2(r.PLAYER_HALF-EPS,r.PLAYER_HEIGHT-EPS),Vector2(2.0*(r.PLAYER_HALF-EPS),r.PLAYER_HEIGHT-2.0*EPS))
	for solid:Rect2 in r.combat_solids:
		if body.intersects(solid): return false
	if r.stage==r.MineLift.STAGE:
		var lift:Dictionary=r.optional_mine_lift()
		if not lift.is_empty() and body.intersects(lift.deck): return false
	for offset:float in [-r.PLAYER_HALF+EPS,0.0,r.PLAYER_HALF-EPS]:
		if feet.y>r.floor_y_at(feet.x+offset)+EPS: return false
	return true

func attached() -> bool:
	return not carrier.is_empty()

func reset()->void:
	carrier={}
	hostile_time=0.0

func leave(r)->void:
	if not attached(): return
	reset()
	r.grounded=false

func _retain(r)->bool:
	return attached() and carrier in r.foes and rideable(r,carrier) and not r.night_controls_locked() and not r.gear_dash_active() and not r.climbing and not r.dropping_through and not r.diving and r.grounded

func before_move(r)->void:
	if attached() and (not _retain(r) or absf(r.p.y-previous.y)>EPS or absf(float(carrier.x)-previous.x)>EPS or absf(top(r,carrier)-previous.y)>EPS): leave(r)

## Returns an optional surface and installs its stable run-local reference.
## Called only after regular world collision candidates have been collected.
func landing(r,old_p:Vector2,landing_y:float,was_grounded:bool) -> float:
	if attached():
		var y:=top(r,carrier)
		if _retain_while_moving(r) and absf(old_p.y-y)<=EPS and absf(r.p.x-carrier.x)<=half_width(carrier) and y<landing_y-EPS and clear_pose(r,Vector2(r.p.x,y)):
			return y
		reset()
		return landing_y
	if was_grounded or not r.jumped or r.diving or r.gear_dash_active() or r.dropping_through or r.v.y<=0.0: return landing_y
	var t_delta:float=r.p.y-old_p.y
	if t_delta<=EPS: return landing_y
	var best:Dictionary={}
	for foe in r.foes:
		if not rideable(r,foe): continue
		var y:=top(r,foe)
		if y>=landing_y-EPS or y<old_p.y-EPS or r.p.y<y: continue
		var swept_x:=lerpf(old_p.x,r.p.x,clampf((y-old_p.y)/t_delta,0.0,1.0))
		if absf(swept_x-foe.x)>half_width(foe) or absf(r.p.x-foe.x)>half_width(foe): continue
		if not clear_pose(r,Vector2(r.p.x,y)): continue
		best=foe
		landing_y=y
	if not best.is_empty():
		carrier=best
		previous=Vector2(best.x,landing_y)
		hostile_time=0.0
	return landing_y

func _retain_while_moving(r)->bool:
	# move() temporarily clears grounded while gathering landing candidates.
	return rideable(r,carrier) and carrier in r.foes and not r.night_controls_locked() and not r.gear_dash_active() and not r.climbing and not r.dropping_through and not r.diving and r.v.y>=0.0

## The hero update precedes enemy AI. Apply the carrier's displacement once,
## after the carrier moves, only through empty world space. A failed movement
## simply releases the support so the existing gravity/path handles the fall.
func after_foes(r,dt:float)->void:
	if not attached(): return
	if not _retain(r) or r.hp<=0.0:
		if carrier in r.foes and carrier.hp>0.0 and r.hp>0.0 and r.grounded and not carrier.get("peaceful",false) and not r.night_controls_locked() and not r.gear_dash_active() and (carrier.charge_timer>0.0 or carrier.get("creep_cast",{}).get("phase","")=="move"):
			_shake(r)
			return
		leave(r)
		return
	if carrier.get("peaceful",false):
		hostile_time=0.0
	else:
		hostile_time+=dt
		if hostile_time>=SHAKE_AFTER:
			_shake(r)
			return
	var current:=Vector2(carrier.x,top(r,carrier))
	var delta:=current-previous
	if absf(delta.x)>420.0*dt+EPS or absf(delta.y)>260.0*dt+EPS or absf(r.p.y-previous.y)>EPS:
		leave(r)
		return
	var n:=maxi(1,ceili(delta.length()/3.0))
	for i in range(1,n+1):
		if not clear_pose(r,r.p+delta*float(i)/n):
			leave(r)
			return
	# Don't push through another ground creature. Side contacts are otherwise
	# still enforced in the normal movement loop.
	for e in r.foes:
		if is_same(e,carrier) or not r.creep_contact.solid(e): continue
		var target:Vector2=r.p+delta
		if r.creep_contact.same_height(target.y,e,r.PLAYER_HEIGHT) and absf(target.x-e.x)<r.creep_contact.clearance(e):
			leave(r)
			return
	r.p+=delta
	previous=current

func _shake(r)->void:
	var direction:=signf(r.p.x-carrier.x)
	if direction==0.0: direction=-float(carrier.facing)
	# Existing horizontal force uses ordinary collisions. No damage, new
	# immunity, new stun or changes to enemy attack timing.
	var side:=Vector2(direction*32.0,-12.0)
	if not clear_pose(r,r.p+side): direction=-direction
	leave(r)
	r.jumped=false
	r.v.y=-150.0
	r.gust_push=direction*48.0
