extends RefCounted
## A small, optional working hoist next to the gallery's eastern mezzanine.
## It never amends world geometry, combat sight-lines or pathfinding. Only
## a parked upper car or one explicitly occupied by the hero supports feet.
const STAGE := 1
const X := 384.0
const WIDTH := 48.0
const RISE := 76.0
const RIDE_TIME := 1.05
const BOARD_FROM := -23.0
const BOARD_TO := 4.0 # clear the adjacent static deck, even with full body width
const BOARD_HINT := "stand_on_deck"
const CALL_REACH := 43.0 # a caller must remain on a real landing (not thin air)

var present := false
var x := 0.0
var towards_landing := 1.0
var bottom_y := 0.0
var top_y := 0.0
var y := 0.0
var docked_top := false
var moving := false
var occupied := false
var age := 0.0

func enter(world,stage:int) -> void:
	present=false
	moving=false
	occupied=false
	docked_top=false
	age=0.0
	if stage!=STAGE: return
	for room:Dictionary in world.chunks(stage):
		if room.id!=world.OptionalRoutes.MINE.id: continue
		towards_landing=-1.0 if room.mirrored else 1.0
		x=world._at(room.origin,X,room.mirrored)
		bottom_y=world.floor_y_at(stage,x)
		top_y=world.FLOOR-RISE
		y=bottom_y
		present=true
		return

func deck() -> Rect2:
	return Rect2(x-WIDTH*0.5,y,WIDTH,7.0)

func snapshot() -> Dictionary:
	if not present: return {}
	return {"deck":deck(),"top_y":top_y,"bottom_y":bottom_y,"occupied":occupied,"player_support":player_support(),
		"phase":(&"down" if docked_top else &"up") if moving else &"idle"}

func status(r) -> String:
	if not present or r.stage!=STAGE or r.state!="combat" or moving or r.hp<=0.0 or not r.grounded or r.climbing or r.dropping_through or r.night_controls_locked() or r.gear_dash_active(): return ""
	var dx:=absf(float(r.p.x)-x)
	var at_top:=absf(float(r.p.y)-top_y)<0.2
	var at_bottom:=absf(float(r.p.y)-bottom_y)<0.2
	if not at_top and not at_bottom: return ""
	if at_top!=docked_top:
		return "lift_call" if dx<=CALL_REACH else ""
	# The booth is clear of the fixed deck. Don't pull somebody through its
	# lip simply because they pressed F on the adjacent upper landing.
	var local_x:float=(float(r.p.x)-x)*towards_landing
	if local_x<BOARD_FROM or local_x>BOARD_TO:
		return BOARD_HINT if dx<=CALL_REACH else ""
	return "lift_down" if at_top else "lift_up"

func use(r) -> bool:
	var command:=status(r)
	if command.is_empty() or command==BOARD_HINT: return false
	moving=true
	occupied=command!="lift_call"
	age=0.0
	r.audio_cue.emit("rung")
	return true

func player_support() -> bool:
	return present and (occupied if moving else docked_top)

func step(r,dt:float) -> void:
	if not moving: return
	var old_y:=y
	if occupied and (not r.grounded or r.climbing or r.dropping_through or r.night_controls_locked() or r.gear_dash.active() or absf(float(r.p.x)-x)>WIDTH*0.5+r.PLAYER_HALF-.02 or absf(float(r.p.y)-y)>.10):
		occupied=false
	age=minf(RIDE_TIME,age+maxf(0.0,dt))
	var f:=smoothstep(0.0,RIDE_TIME,age)
	y=lerpf(top_y,bottom_y,f) if docked_top else lerpf(bottom_y,top_y,f)
	if occupied: r.p.y+=y-old_y
	if age>=RIDE_TIME:
		docked_top=not docked_top
		moving=false
		occupied=false
		y=top_y if docked_top else bottom_y
