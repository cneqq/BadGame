extends RefCounted
## The hero and night boss share the walk only.
const WorldInk=preload("res://game/world_ink.gd")
const IDLE := 0
const RUN := 1
const JUMP := 2
const ATTACK := 3
const HOOK := 4
const FRAMES := [8,16,12,12,14]
const START := [0,8,24,36,48]
const SHEET := "res://assets/hero_motion/butcher_player.png"
const KEY := "butcher@player"
const CELL := Vector2(212,192)
const PAD := Vector2(4,4)
const SIZE := Vector2(204,184)
const CROP := Vector2(64,96)
const ORIGINAL_SIZE := Vector2(408,368)
const PIVOT := Vector2(226,448)
const INK_HEIGHT := 339.0
const IDLE_SECONDS := 1.76
# The planted foot moves about 7.7 atlas pixels per frame at half scale.
const STRIDE_PIXELS := 124.0

static func stride_length(height:float)->float:
	return STRIDE_PIXELS*2.0*height/INK_HEIGHT

static func walk_pose(cycles:float)->Vector2i:
	# The authored track moves the planted foot forward. Read it backwards
	# in local space, then mirror the entire actor exactly once.
	return Vector2i(RUN,15-posmod(floori(cycles*16.0),16))
const LAND_SECONDS := .10

static func install(textures:Dictionary)->bool:
	var art:=load(SHEET) as Texture2D
	if art==null or art.get_size()!=CELL*8.0: return false
	var canvas:=CanvasTexture.new()
	canvas.diffuse_texture=art
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	canvas.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	textures[KEY]=canvas
	return true

static func loop_pose(track:int,cycles:float)->Vector2i:
	return Vector2i(track,posmod(floori(cycles*FRAMES[track]),FRAMES[track]))

static func region(pose:Vector2i)->Rect2:
	var i:int=START[pose.x]+clampi(pose.y,0,FRAMES[pose.x]-1)
	return Rect2(Vector2(i%8,floori(i/8.0))*CELL+PAD,SIZE)

static func destination(height:float)->Rect2:
	return Rect2((CROP-PIVOT)*height/INK_HEIGHT,ORIGINAL_SIZE*height/INK_HEIGHT)

static func paint(v,feet:Vector2,height:float,face:int,tint:Color,pose:Vector2i,stance:=Vector2.ONE)->void:
	var art:Texture2D=v.tex.get(KEY)
	if art==null: return
	v.actor_transform(feet,0.0,Vector2(face,1)*stance)
	v.draw_texture_rect_region(art,destination(height),region(pose),tint,false,true)
	v.actor_transform(Vector2.ZERO)

static func player_pose(model,stride:float,landing_remaining:float)->Vector2i:
	var hook_frame:int=model.butcher_hook_frame()
	if hook_frame>=0: return Vector2i(HOOK,clampi(hook_frame,0,13))
	var age:float=model.elapsed-model.visual_attack_at
	if model.visual_attack_kind in ["attack","cleave"] and model.visual_attack_duration>0.0 and age>=0.0 and age<model.visual_attack_duration:
		return Vector2i(ATTACK,clampi(floori(age*12.0/model.visual_attack_duration+0.000001),0,11))
	if model.climbing: return Vector2i(JUMP,4+posmod(floori(model.p.y/16.0),4))
	if not model.grounded:
		# Feet are moved by the game, not by a baked jump displacement. Select
		# launch / tuck / descent by real velocity; no second jump offset.
		var jump_speed:float=model.PLAYER_JUMP_SPEED
		var arc:=clampf((model.v.y/jump_speed+1.0)*.5,0.0,1.0)
		return Vector2i(JUMP,clampi(floori(arc*10.0),0,9))
	var land_age:=.155-landing_remaining
	if land_age>=0 and land_age<LAND_SECONDS:
		return Vector2i(JUMP,10 if land_age<LAND_SECONDS*.52 else 11)
	if absf(model.v.x)>1.0: return walk_pose(stride)
	return loop_pose(IDLE,model.elapsed/IDLE_SECONDS)

static func facing_for(model,pose:Vector2i)->int:
	return model.visual_attack_face if pose.x in [ATTACK,HOOK] else model.face

static func chain_points(v,b:Dictionary)->PackedVector2Array:
	var m=v.model
	var physical:Vector2=m.butcher_hook_hand()
	var hand:=WorldInk.socket(m.p,physical)
	var tip:=WorldInk.free_tip(physical,hand,b.pos)
	if b.phase=="reel":
		var e=m.foe_for_arrow(b.target_id)
		if e!=null:
			var feet:=Vector2(e.x,e.y-m.foe_hover(e))
			tip=WorldInk.socket(feet,b.pos)+(v.foe_ink_feet(e)-feet)
	var camera:=Vector2(v.cam,0)
	return PackedVector2Array([hand-camera,tip-camera])

static func chain(v)->void:
	var b:Dictionary=v.model.butcher_chain
	if b.is_empty(): return
	var points:=chain_points(v,b)
	var eye:=points[0]
	var end:=points[1]
	var span:=eye.distance_to(end)
	var dir:=eye.direction_to(end) if span>.01 else Vector2(float(v.model.visual_attack_face),0)
	var normal:=Vector2(-dir.y,dir.x)
	# Thin, alternating steel links follow the palm on the animated frame.
	if span>1.0:
		v.draw_line(eye,end,Color("#302c30"),2.9,true)
		var count:=clampi(ceili(span/6.4),1,68)
		for j in count:
			var mid:=eye.lerp(end,(j+.5)/count)
			var d:=dir*(span/count*.48)
			var n:=normal*(1.1 if j%2==0 else .45)
			var links:=PackedVector2Array([mid-d,mid-d*.48+n,mid+d*.48+n,mid+d,mid+d*.48-n,mid-d*.48-n,mid-d])
			v.draw_polyline(links,Color("#d4c6a9") if j%2==0 else Color("#938a80"),1.05,true)
	var item:Texture2D=v.tex.get("boss_night_butcher_hook")
	if item!=null:
		var head_size:=item.get_size()*(WorldInk.height(24)/item.get_width())
		var sign_x:float=-1.0 if dir.x<0.0 else 1.0
		v.actor_transform(end,(dir*sign_x).angle(),Vector2(sign_x,1))
		v.draw_texture_rect(item,Rect2(-head_size*Vector2(.033,.367),head_size),false)
		v.actor_transform(Vector2.ZERO)
