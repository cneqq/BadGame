extends RefCounted
## Rear ice wall and the original lever animation. Timed surfaces reuse the
## existing shelf frames (the walking edge is their exact collision top).
const FALLS:=preload("res://assets/regions/ice/background/frozen_falls.png")
const KeyInk:=preload("res://game/night_key_ink.gd")

static func on_screen(site:Dictionary,cam:float,bounds:Rect2)->bool:
	return not site.is_empty() and site.bounds.end.x>=cam+bounds.position.x and site.bounds.position.x<=cam+bounds.end.x

static func rear(c,state:Dictionary,cam:float,bounds:Rect2)->void:
	if state.is_empty() or not on_screen(state.layout,cam,bounds):return
	var s:Dictionary=state.layout
	var area:Rect2=s.bounds
	# Seat a shaded rear glacier wall against both banks. It is intentionally
	# far darker than the playable snow-covered shelf crests.
	var x:float=area.position.x+22.0
	var w:float=area.size.x-44.0
	var h:=w*FALLS.get_height()/FALLS.get_width()
	var bottom:float=s.lever.y
	for i in range(ceili(w/24.0)+1): bottom=maxf(bottom,c.model.floor_y_at(minf(x+w,x+i*24.0)))
	c.draw_texture_rect(FALLS,Rect2(x-cam,bottom+12.0-h,w,h),false,Color(.42,.60,.71,.55))

static func surfaces(c,state:Dictionary,panels:Array,cam:float,bounds:Rect2,ice_ink)->void:
	if state.is_empty() or not on_screen(state.layout,cam,bounds):return
	var s:Dictionary=state.layout
	var foot:Vector2=s.lever-Vector2(cam,0)
	var t:float=-1.0 if state.phase in ["ready","failed"] or state.get("retry_pending",false) else state.age
	c.expansion_motion.play(c,"lever",foot,t)
	# The goal is the only permanent ledge, locked until actually reached.
	ice_ink.surface(c,{"rect":s.goal,"phase":"idle","age":0.0},cam,bounds)
	for panel:Dictionary in panels:ice_ink.surface(c,panel,cam,bounds)
	if not state.goal_reached:
		var lock:Vector2=s.reward_foot-Vector2(cam,47.0)
		KeyInk._padlock(c,lock)

static func warnings(c,panels:Array,cam:float,bounds:Rect2,ice_ink)->void:
	for panel:Dictionary in panels:ice_ink.warning(c,panel,cam,bounds)
