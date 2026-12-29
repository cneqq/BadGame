extends RefCounted
## One optional use per run. It is not a solid or a reward-inventory item.
const STAGE := 0
const REACH := 57.0
const LEVEL_TOLERANCE := 9.0
const NO_ACTION := ""
const READY := "well"
const FULL := "full"
const SPENT := "spent"
const NO_FORM := "no_form"

var present := false
var foot := Vector2.ZERO
var used_at := -1.0

func reset() -> void:
	present=false
	foot=Vector2.ZERO
	used_at=-1.0

func enter(world,stage:int) -> void:
	present=false
	if stage!=STAGE: return
	for room:Dictionary in world.chunks(stage):
		if room.id!=world.OptionalRoutes.PLAINS.id: continue
		var local:Vector2=world.OptionalRoutes.PLAINS_WELL
		var x:float=world.MODULE_WIDTH-local.x if room.mirrored else local.x
		foot=Vector2(float(room.origin)+x,world.FLOOR-local.y)
		present=true
		return

func status(r) -> String:
	if not present or r.stage!=STAGE or r.state!="combat" or r.night_controls_locked() or not r.grounded or r.climbing: return NO_ACTION
	var delta:Vector2=foot-r.p
	if absf(delta.x)>REACH or absf(delta.y)>LEVEL_TOLERANCE: return NO_ACTION
	if not r.clear_line(r.p-Vector2(0,30),foot-Vector2(0,28)): return NO_ACTION
	if used_at>=0.0: return SPENT
	if not r.has_mana_pool(): return NO_FORM
	return FULL if r.missing_mana()<=0.0 else READY

func use(r) -> bool:
	if status(r)!=READY: return false
	var restored:float=r.restore_mana(r.missing_mana())
	used_at=r.elapsed
	r.effects.append({"pos":r.p-Vector2(0,88),"kind":"mana_well","amount":restored,"life":.76})
	r.audio_cue.emit("drink")
	return true
