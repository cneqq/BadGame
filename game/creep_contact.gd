extends RefCounted
## Horizontal body contacts only. Never deals damage, grants immunity, displaces the
## player, or provides a vertical platform. Terrain/one-way layers still own Y.
const HOLD_TO_SLIP := 0.42
const BACK_MARGIN := 4.0
const EPS := 0.001
var slip_ids: Dictionary = {}
var waiting_id := -1
var waiting_direction := 0
var waiting_time := 0.0

func reset() -> void:
	slip_ids.clear()
	clear_wait()

func clear_wait() -> void:
	waiting_id=-1
	waiting_direction=0
	waiting_time=0.0

static func solid(e: Dictionary) -> bool:
	if float(e.get("hp",0.0))<=0.0 or e.get("is_boss",false) or float(e.get("hover",0.0))>0.0: return false
	var cast: Dictionary=e.get("creep_cast",{})
	return not (cast.get("kind") in ["mole","leap"] and cast.get("phase")=="move")

static func half_width(e:Dictionary)->float:
	return clampf(float(e.h)*0.22,9.0,19.0)

static func body_height(e:Dictionary)->float:
	return clampf(float(e.h)*0.62,18.0,48.0)

static func clearance(e: Dictionary) -> float:
	# Gameplay core, not the transparent margins of the illustrated frame.
	return 13.0+half_width(e)

static func same_height(feet: float, e: Dictionary, hero_height: float) -> bool:
	var height:=body_height(e)
	return feet>float(e.y)-height+EPS and feet-hero_height<float(e.y)-EPS

# One-way decks split walking lanes. A head can peek through the artwork
# when jumping below a deck without entering its upper lane. Don't turn the
# creep above into an invisible wall below the deck (notably plains seed 8).
static func shares_lane(r, e: Dictionary, hero_x: float) -> bool:
	var feet:float=r.p.y
	if not same_height(feet,e,r.PLAYER_HEIGHT): return false
	if feet>float(e.y)+0.1 and float(e.y)<r.floor_y_at(e.x)-0.1 and not e.falling:
		if r.foe_support(e)!=null: return false
	if float(e.y)>feet+0.1 and r.grounded and feet<r.floor_y_at(hero_x)-0.1:
		for deck in r.combat_solids:
			if absf(feet-deck.position.y)<0.1 and hero_x+r.PLAYER_HALF>deck.position.x and hero_x-r.PLAYER_HALF<deck.end.x:
				return false
	return true

# Clip a crossing, including a large single step. If forced movement or a
# landing left centres overlapping, retreat is legal in the outward direction.
static func limit_x(old: float, goal: float, centre: float, radius: float) -> float:
	if goal>old and centre>old+EPS: return minf(goal,maxf(old,centre-radius))
	if goal<old and centre<old-EPS: return maxf(goal,minf(old,centre+radius))
	return goal

# Gear supplies the actual dash movement/duration, if that feature is present.
# Only this horizontal creature filter is bypassed, never world geometry or hits.
static func dash_active(r) -> bool:
	return r.has_method("gear_dash_active") and r.gear_dash_active()

func hero_x(r, old: float, goal: float, dt: float) -> float:
	if dash_active(r):
		reset()
		return goal
	var dir:=int(signf(goal-old))
	var result:=goal
	var front_id:=-1
	var rear:=false
	var checked:=slip_ids.duplicate() if not slip_ids.is_empty() else {}
	for e in r.foes:
		if not solid(e): continue
		# Most enemies are outside the current swept interval.
		if float(e.x)<minf(old,goal)-40.0 or float(e.x)>maxf(old,goal)+40.0: continue
		if not shares_lane(r,e,old): continue
		var span:=clearance(e)
		var offset:=float(e.x)-old
		if slip_ids.has(int(e.combat_id)) and absf(offset)<=span+BACK_MARGIN:
			checked.erase(int(e.combat_id))
			continue
		if dir!=0 and offset*dir<0.0 and absf(offset)<=span+BACK_MARGIN: rear=true
		var clipped:=limit_x(old,result,e.x,span)
		if absf(clipped-result)>EPS:
			front_id=e.combat_id
			result=clipped
	for id in checked: slip_ids.erase(id)
	if front_id<0 or absf(old-result)>EPS or dir==0:
		clear_wait()
		return result
	# A lone blocker can never be walked through by holding a direction.
	# In an actual sandwich (another creep, a wall or the world edge behind
	# us), keep the ordinary jump; holding towards one body also slips only
	# past the blocking body. No teleport, damage immunity, or wall bypass.
	if not rear: rear=backed_into_wall(r,old,dir)
	if not rear or not r.grounded:
		clear_wait()
		return result
	if waiting_id!=front_id or waiting_direction!=dir:
		clear_wait()
		waiting_id=front_id
		waiting_direction=dir
	waiting_time+=dt
	if waiting_time>=HOLD_TO_SLIP:
		slip_ids[front_id]=true
		clear_wait()
		# Still clip this tick: next tick checks any other obstacle in front.
	return result

static func backed_into_wall(r, old: float, dir: int) -> bool:
	var back:=old-dir*float(r.PLAYER_HALF)
	if (dir>0 and back<=BACK_MARGIN) or (dir<0 and back>=r.width()-BACK_MARGIN): return true
	for wall in r.rocks():
		if r.p.y<=wall.position.y+0.05 or r.p.y-r.PLAYER_HEIGHT>=wall.end.y-0.05: continue
		var gap:float=(back-wall.end.x) if dir>0 else (wall.position.x-back)
		if gap>=-EPS and gap<=BACK_MARGIN: return true
	return false

func foe_x(r, e: Dictionary, old: float, goal: float) -> float:
	if r.p.x<minf(old,goal)-40.0 or r.p.x>maxf(old,goal)+40.0: return goal
	if dash_active(r) or not solid(e) or slip_ids.has(int(e.combat_id)) or not shares_lane(r,e,r.p.x): return goal
	# An authored special movement owns its trajectory and existing hit test.
	# In particular the mole can emerge under the player, and a charging ram
	# must be able to finish its sweep against a wall *after* hitting a hero.
	var cast: Dictionary=e.get("creep_cast",{})
	if cast.get("phase")=="move" or float(e.get("charge_timer",0.0))>0.0: return goal
	return limit_x(old,goal,r.p.x,clearance(e))
