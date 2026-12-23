extends RefCounted
## A single hanging shard above a side catwalk. It is not a collider and
## never searches for a target after the support begins to crack.
const STAGE := 2
const ROOM := "blue_mine"
const LOCAL_X := 340.0
const LENGTH := 38.0
const RADIUS := 6.0
const ARM_DISTANCE := 33.0
const WARNING := .85
const DROP_TIME := .46
const SHATTER_TIME := .38
const DAMAGE := 75.0
const CHILL_SECONDS := 2.0
const EPS := .000001

var _layout:Dictionary={}
var _planned:=false
var _phase:="idle"
var _age:=0.0
var _contacted:=false

static func layout_for(world) -> Dictionary:
	# Follow existing room selection/mirroring. There is NO new RNG draw,
	# terrain, spawn or payout. Nothing hangs above the mandatory ground.
	var rooms:Array=world.chunks(STAGE)
	for i in range(1,rooms.size()-1):
		var room:Dictionary=rooms[i]
		if room.id!=ROOM: continue
		var x:float=world._at(room.origin,LOCAL_X,room.mirrored)
		var upper:=Rect2()
		var landing:=Rect2()
		for r:Rect2 in world.scaffolds(STAGE):
			if r.position.x>x-RADIUS or r.end.x<x+RADIUS: continue
			if upper==Rect2() or r.position.y<upper.position.y:
				landing=upper
				upper=r
			elif landing==Rect2() or r.position.y<landing.position.y:
				landing=r
		if upper==Rect2() or landing==Rect2(): return {}
		var tip:=upper.end.y+LENGTH
		if landing.position.y-tip<100.0 or world.floor_y_at(STAGE,x)-landing.position.y<80.0: return {}
		var shaft:=Rect2(x-RADIUS,upper.end.y,2.0*RADIUS,landing.position.y-upper.end.y)
		for r:Rect2 in world.rocks(STAGE)+world.scaffolds(STAGE)+world.ladders(STAGE):
			if r!=upper and r!=landing and r.intersects(shaft): return {}
		for obj:Dictionary in world.loot_props(STAGE):
			var foot:Vector2=obj.foot
			if absf(foot.x-x)<50.0 and foot.y>=tip and foot.y<=landing.position.y+2.0: return {}
		return {"x":x,"ceiling_y":upper.end.y,"anchor_y":tip,"impact_y":landing.position.y}
	return {}

func reset() -> void:
	_layout={}
	_planned=false
	_phase="idle"
	_age=0.0
	_contacted=false

func enter(world) -> void:
	# Leaving for a shop, another level, or re-entering this room is not a
	# new copy of the shard. Only a genuinely new run resets it.
	if _planned: return
	_layout=layout_for(world)
	_planned=true

func _tip(fall_age:float) -> float:
	var t:=clampf(fall_age/DROP_TIME,0.0,1.0)
	return lerpf(_layout.anchor_y,_layout.impact_y,t*t)

func snapshot(player_half:float) -> Dictionary:
	if _layout.is_empty(): return {}
	var s:=_layout.duplicate()
	s.radius=RADIUS
	s.danger_half_width=RADIUS+player_half
	s.phase=_phase
	s.age=_age
	s.duration=WARNING if _phase=="warn" else (DROP_TIME if _phase=="fall" else (SHATTER_TIME if _phase=="spent" else 0.0))
	s.tip_y=_tip(_age) if _phase=="fall" else (_layout.impact_y if _phase=="spent" else _layout.anchor_y)
	return s

# Sweep the sharp tip relative to the moving player's body. At common mobile
# steps this avoids tunnelling on a dash/drop without hitting someone outside
# the indicated horizontal lane. Only the falling tip hurts, not its mount,
# the warning, the stationary shaft or the fragments on the catwalk.
func _touches_fall(a:Vector2,b:Vector2,t0:float,t1:float,half:float,height:float) -> bool:
	# Clip the time interval horizontally first. Vertically the tip follows
	# a parabola and the moving feet a line; solve the range on that same
	# interval rather than testing an over-large bounding box at low FPS.
	var left:=0.0
	var right:=1.0
	var x:float=_layout.x
	var dx:=b.x-a.x
	if absf(dx)<EPS:
		if absf(a.x-x)>half: return false
	else:
		var enter_x:float=(x-half-a.x)/dx
		var exit_x:float=(x+half-a.x)/dx
		left=maxf(0.0,minf(enter_x,exit_x))
		right=minf(1.0,maxf(enter_x,exit_x))
		if left>right: return false
	var k:float=(_layout.impact_y-_layout.anchor_y)/(DROP_TIME*DROP_TIME)
	var dt:=t1-t0
	var c:=_tip(t0)-a.y
	var q:=k*dt*dt
	var m:=2.0*k*t0*dt-(b.y-a.y)
	var vl:float=(q*left+m)*left+c
	var vr:float=(q*right+m)*right+c
	var lowest:=minf(vl,vr)
	if q>EPS:
		var turn:=clampf(-m/(2.0*q),left,right)
		lowest=minf(lowest,(q*turn+m)*turn+c)
	return maxf(vl,vr)>=-height-EPS and lowest<=EPS

func step(r,old_feet:Vector2,dt:float) -> void:
	if _layout.is_empty() or dt<=0.0: return
	if _phase=="spent":
		_age=minf(SHATTER_TIME,_age+dt)
		return
	var x:float=_layout.x
	if _phase=="idle":
		# Passing underneath on the ground, or above on the roof, neither
		# triggers nor consumes the event. Use only a foot actually on this deck.
		if r.grounded and not r.climbing and absf(r.p.y-_layout.impact_y)<.1 and absf(r.p.x-x)<=ARM_DISTANCE:
			_phase="warn"
			_age=0.0
		return
	var remaining:=dt
	if _phase=="warn":
		var until:=maxf(0.0,WARNING-_age)
		if remaining+EPS<until:
			_age+=remaining
			return
		remaining=maxf(0.0,remaining-until)
		_phase="fall"
		_age=0.0
	if _phase!="fall" or remaining<=0.0: return
	var old_age:=_age
	var part:=minf(DROP_TIME-_age,remaining)
	_age+=part
	var a:=old_feet.lerp(r.p,clampf((dt-remaining)/dt,0.0,1.0))
	var b:=old_feet.lerp(r.p,clampf((dt-remaining+part)/dt,0.0,1.0))
	if not _contacted and _touches_fall(a,b,old_age,_age,RADIUS+r.PLAYER_HALF,r.PLAYER_HEIGHT):
		# Immunity or armor can prevent/reduce this hit. Never reattempt it
		# after the old immunity runs out while the same shard is still visible.
		_contacted=true
		var before:float=r.hp
		r.take_environment_hit(r.hazard_damage(DAMAGE))
		if r.hp<before: r.chill_left=CHILL_SECONDS
	if _age>=DROP_TIME-EPS:
		_phase="spent"
		_age=minf(SHATTER_TIME,maxf(0.0,remaining-part))
		if absf(r.p.x-x)<=500: r.audio_cue.emit("drop")
