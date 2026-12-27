extends RefCounted
## Pure presentation of an interpolated best-run sample. The ghost never
## receives a model actor, collision body, HUD, weapon effect or input.
const HeroInk := preload("res://game/illustrated_heroes.gd")
const ShieldInk := preload("res://game/shieldbearer_ink.gd")
const Stats := preload("res://game/stats.gd")
const HumanInk := preload("res://game/human_ink.gd")
const ButcherInk := preload("res://game/butcher_player_ink.gd")
const WorldInk := preload("res://game/world_ink.gd")
const GHOST_TINT := Color(.57,.84,1.22,.44)
const HEIGHT := WorldInk.SCALE*81.0

static func visible_frame(v)->Dictionary:
	# Active combat (including frozen pause backdrop) shares the exact
	# recorded simulation clock; preparing/terminal menus never show a trace.
	if v.model.state!="combat": return {}
	var sample:Dictionary=v.model.optional_ghost()
	if sample.is_empty() or int(sample.hero)!=v.model.hero or int(sample.stage)!=v.model.GhostTrace.stage_of(v.model): return {}
	var world_pos:Vector2=sample.pos
	if not is_finite(world_pos.x) or not is_finite(world_pos.y): return {}
	var feet:=world_pos-Vector2(v.cam,0)
	var sprite:String=v.model.STATS.HEROES[int(sample.hero)].sprite
	var frame: Rect2
	match int(sample.hero):
		Stats.HUMAN: frame=_human_extent(_human_pose(sample,int(sample.altered)))
		Stats.SHIELDBEARER: frame=Rect2(-HEIGHT*.5,-HEIGHT,HEIGHT,HEIGHT)
		2: frame=ButcherInk.destination(HEIGHT)
		_: frame=HeroInk.destination(sprite,HEIGHT)
	var face:=1 if int(sample.face)>=0 else -1
	if face<0: frame.position.x=-frame.end.x
	# Use the actual illustrated extent and ALL camera gutters. The same
	# vertical offset applies to the hero, ghost, and world draw transform.
	frame.position+=feet+Vector2(0,v.camera_lift)
	if not v.gutter.area.intersects(frame.grow(8),true): return {}
	return {"feet":feet,"hero":int(sample.hero),"sprite":sprite,"face":face,
		"pose":str(sample.get("pose","idle")),"time":float(sample.time),"altered":sample.get("altered",false)}

static func _ordinary_pose(frame:Dictionary)->Vector2i:
	var sprite:String=frame.sprite
	var clock:float=frame.time
	match frame.pose:
		"run": return HeroInk.loop_pose(sprite,HeroInk.RUN,clock*2.65)
		"climb": return HeroInk.loop_pose(sprite,HeroInk.RUN,Vector2(frame.feet).y/76.0)
		"air": return HeroInk.loop_pose(sprite,HeroInk.RUN,.36)
		"attack": return HeroInk.loop_pose(sprite,HeroInk.ATTACK,clock*2.8)
		"skill":
			var clip:=HeroInk.MARK if sprite=="hunter" else HeroInk.FROST
			if HeroInk.count(sprite,clip)>0: return HeroInk.loop_pose(sprite,clip,clock*2.25)
			return HeroInk.loop_pose(sprite,HeroInk.ATTACK,clock*2.8)
	return HeroInk.loop_pose(sprite,HeroInk.IDLE,clock*.68)

static func _butcher_pose(frame:Dictionary)->Vector2i:
	var clock:float=frame.time
	match frame.pose:
		"run": return ButcherInk.walk_pose(clock*2.0)
		"climb": return Vector2i(ButcherInk.JUMP,4+posmod(floori(Vector2(frame.feet).y/16.0),4))
		"air": return Vector2i(ButcherInk.JUMP,4)
		"attack","skill": return ButcherInk.loop_pose(ButcherInk.ATTACK,clock*2.8)
	return ButcherInk.loop_pose(ButcherInk.IDLE,clock/ButcherInk.IDLE_SECONDS)

static func _human_pose(frame:Dictionary,altered:int)->int:
	var pose:int=4 if frame.pose=="air" else (HumanInk.RUN[int(frame.time*10)%4] if frame.pose=="run" else 0)
	return pose+8*altered

static func _human_extent(pose:int)->Rect2:
	var cell_size:=Vector2(HumanInk.ART.get_size())/4.0
	var cell:=Rect2(Vector2(pose%4,pose>>2)*cell_size,cell_size).grow(-5)
	var scale:=HEIGHT/266.0
	return Rect2((cell.position-HumanInk.ANCHORS[pose])*scale,cell.size*scale)

static func draw(v)->void:
	var frame:=visible_frame(v)
	if frame.is_empty(): return
	paint(v,frame,GHOST_TINT)

static func paint(v,frame: Dictionary,tint: Color) -> void:
	if frame.hero==Stats.HUMAN:
		HumanInk.paint(v,frame.feet,frame.face,_human_pose(frame,int(frame.get("altered",v.model.human.altered))),HEIGHT,tint)
		return
	if frame.hero==Stats.SHIELDBEARER:
		var strike := absf(sin(frame.time*8.0)) if frame.pose in ["attack","skill"] else 0.0
		ShieldInk.paint(v,frame.feet,HEIGHT,frame.face,tint,frame.time*2.7,
			frame.pose in ["run","climb"],frame.pose=="air",frame.time,strike,frame.pose=="skill")
		return
	if frame.hero==2:
		ButcherInk.paint(v,frame.feet,HEIGHT,frame.face,tint,_butcher_pose(frame))
		return
	var pose:=_ordinary_pose(frame)
	# Fallback sheets are supported by the same normal hero renderer if an
	# optional high-resolution atlas isn't available.
	var row:=1 if frame.pose=="run" else (3 if frame.pose in ["air","climb"] else (2 if frame.pose in ["attack","skill"] else 0))
	var cell:=posmod(pose.y,8)
	v.hero_actor(frame.sprite,frame.feet,HEIGHT,frame.face,tint,
		Vector4i(cell,row,cell,row),frame.face,Vector2.ONE,pose)
