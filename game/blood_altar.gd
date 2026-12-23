extends RefCounted
## Optional trade on the original floor of the fallen gate. It changes no
## world arrays, inventory, spawn, roll, or collision. State is run-local.
const STAGE := 3
const ROOM := "fallen_gate"
const ACTION := "blood_altar"
const LOCATIONS := [622.0,619.0,630.0,281.0,282.0]
const REACH := 56.0
const LEVEL := 8.0
const COST_DIVISOR := 10.0
const BONUS := .15
const DURATION := 25.0
const DIRECT := ["","attack","blood_mark","frost","volley","butcher_hook","butcher_cleave"]

var _layout:Dictionary={}
var _planned:=false
var _used_at:=-1.0

static func layout_for(world) -> Dictionary:
	for room:Dictionary in world.chunks(STAGE):
		if room.id!=ROOM: continue
		# Use the canonical loot plan as a constraint, never add or move loot
		# to fit. Candidates live inside the original gap between the ruins.
		for offset:float in LOCATIONS:
			var x:float=world._at(room.origin,offset,room.mirrored)
			var y:float=world.floor_y_at(STAGE,x)
			var clear:=true
			var body:=Rect2(x-39.0,y-76.0,78.0,76.0)
			for dx in [-52.0,52.0]:
				if absf(float(world.floor_y_at(STAGE,x+dx))-y)>.08: clear=false
			if not clear or absf(world.gate_x(STAGE)-x)<512.0: continue
			for r:Rect2 in world.rocks(STAGE)+world.scaffolds(STAGE)+world.ladders(STAGE):
				if body.intersects(r): clear=false;break
			if not clear: continue
			for prop:Dictionary in world.props(STAGE):
				if body.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)): clear=false;break
			if not clear: continue
			for foe:Array in world.enemies(STAGE):
				var gap:=512.0 if int(foe[0])==world.NIGHT_BOSS_SPECIES else 55.0
				if absf(float(foe[1])-x)<gap: clear=false;break
			if not clear: continue
			for obj:Dictionary in world.loot_props(STAGE):
				if absf(float(obj.foot.x)-x)<=REACH+world.LootProps.OPEN_REACH and absf(float(obj.foot.y)-y)<=world.LootProps.OPEN_HEIGHT+LEVEL:
					clear=false;break
			if clear: return {"foot":Vector2(x,y)}
	return {}

func reset() -> void:
	_layout={}
	_planned=false
	_used_at=-1.0

func enter(world) -> void:
	if _planned: return
	_layout=layout_for(world)
	_planned=true

func _near(r) -> bool:
	if _layout.is_empty() or r.stage!=STAGE or r.state!="combat" or r.hp<=0.0:
		return false
	if not r.grounded or r.climbing or r.dropping_through or r.night_controls_locked() or r.gear_dash_active():
		return false
	var delta:Vector2=_layout.foot-r.p
	return absf(delta.x)<=REACH and absf(delta.y)<=LEVEL and r.clear_line(r.p-Vector2(0,30),_layout.foot-Vector2(0,30))

func _cost(r) -> int:
	return ceili(float(r.max_hp)/COST_DIVISOR)

func _left(now:float) -> float:
	return maxf(0.0,DURATION-(now-_used_at)) if _used_at>=0.0 else 0.0

func can_use(r) -> bool:
	return _used_at<0.0 and _near(r) and r.hp>_cost(r)

func snapshot(r) -> Dictionary:
	if _layout.is_empty() or r.stage!=STAGE: return {}
	var cost:=_cost(r)
	var near:=_near(r)
	var age:float=-1.0 if _used_at<0.0 else maxf(0.0,float(r.elapsed)-_used_at)
	var left:=_left(r.elapsed)
	return {"foot":_layout.foot,"cost":cost,"bonus":BONUS,"duration":DURATION,
		"near":near,"can_use":near and _used_at<0.0 and r.hp>cost,
		"phase":"idle" if _used_at<0.0 else ("active" if left>0.0 else "spent"),"age":age,"left":left}

func use(r) -> bool:
	if not can_use(r): return false
	_used_at=r.elapsed
	# Paying HP is not being hit: no invulnerability, mitigation, enemy
	# aggro, hit effect, slow, retaliation or damage-triggered heal.
	r.hp-=_cost(r)
	r.audio_cue.emit("mark")
	return true

func damage_scale(stage:int,now:float,source:String) -> float:
	if stage!=STAGE or _used_at<0.0 or _left(now)<=0.0: return 1.0
	return 1.0+BONUS if source in DIRECT else 1.0
