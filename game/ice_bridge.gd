extends RefCounted
## An optional upper ledge in selected Ice Terrace rooms. The original ground
## and both old terraces stay intact before, during and after a fracture.
const ROOM := "ice_terrace"
const WARNING := .90
const LANDING_FROM := 186.0
const START := 240.0
const END := 327.0
const UPPER := 163.0
const LOWER := 80.0
const RAIL := 211.0
const THICKNESS := 15.0

var _layout:Dictionary={}
var _phase:="idle"
var _since:=0.0

static func install(world,s:Dictionary)->void:
	# Only the middle rooms may receive the side ledge: leave arrival and
	# the exit approach quiet. Run after canonical loot generation, with
	# no changes to its candidates, payouts or RNG.
	for i in range(1,s.chunks.size()-1):
		var room:Dictionary=s.chunks[i]
		if room.id!=ROOM: continue
		var mirror:bool=room.mirrored
		var origin:float=room.origin
		var y:float=world.FLOOR-UPPER
		var landing:=Rect2(world._left(origin,LANDING_FROM,START-LANDING_FROM,mirror),y,START-LANDING_FROM,THICKNESS)
		var bridge:=Rect2(world._left(origin,START,END-START,mirror),y,END-START,THICKNESS)
		var rail:=Rect2(world._at(origin,RAIL,mirror)-22.0,y,44.0,UPPER-LOWER)
		s.scaffolds.append(landing)
		s.ladders.append(rail)
		# Two narrow struts sit inside both decks' load-bearing edges and
		# behind the ladder art. They are dressing, not gameplay colliders.
		for offset in [204.0,222.0]:
			s.props.append({"sprite":"prop_ice_support","x":world._at(origin,offset,mirror),
				"y":rail.end.y,"w":12.0,"h":rail.end.y-y-7.0})
		s.ice_bridge={"rect":bridge,"landing":landing,"mirrored":mirror}
		return

func reset()->void:
	_layout={}
	_phase="idle"
	_since=0.0

func enter(layout:Dictionary)->void:
	# Re-entering the same room in this run never restores its panel.
	if _layout==layout: return
	reset()
	_layout=layout

func deck()->Rect2: return _layout.get("rect",Rect2())
func solid()->bool: return not _layout.is_empty() and _phase!="broken"

func snapshot(now:float)->Dictionary:
	if _layout.is_empty(): return {}
	var result:=_layout.duplicate()
	result.phase=_phase
	result.age=0.0 if _phase=="idle" else maxf(0.0,now-_since)
	result.duration=WARNING
	return result

# True only when the surface is removed. Broken lasts for the run: restoring
# under a character or an arrow never becomes possible.
func step(feet:Vector2,supported:bool,now:float)->bool:
	if not solid(): return false
	var r:=deck()
	if _phase=="idle":
		# An airborne skim or a foot still centered on the normal ledge won't
		# start the warning. Only actually stepping onto the fragile panel does.
		if supported and absf(feet.y-r.position.y)<=.06 and feet.x>r.position.x+.06 and feet.x<r.end.x-.06:
			_phase="crack"
			_since=now
		return false
	if now-_since<WARNING-0.000001: return false
	_phase="broken"
	_since=now
	return true
