extends RefCounted
# Renderer-only state sampling. Collision, damage, release, RNG and movement belong to Run.
const Lib := preload("res://game/hero_animation_data.gd")
const Run := preload("res://game/run_model.gd")
const IDLE := 0
const RUN := 1
const ATTACK := 2
const FURY := 3
const MARK := 4
const FROST := 5
const VOLLEY := 6
const THRUST := 7
const UPPERCUT := 8
const SNAP := 9
const HIGH_SHOT := 10
const ACTIONS := ["idle","run","attack","fury","mark","frost","volley","thrust","uppercut","snap","high_shot"]
const BASIC_CLIPS := {"hunter":[ATTACK,THRUST,UPPERCUT],"archer":[ATTACK,SNAP,HIGH_SHOT]}
const FURY_CLIP := .34
const MARK_CLIP := .55
const HUNTER_CONTACT := 8
const HUNTER_CONTACT_HOLD := .022
const HUNTER_WINDUP_MAX := .077
const BOW_RELEASE := 8
# Pixel coordinates in the artist's 512×512 rig; use a fixed pivot for every clip/frame.
const PIVOTS := {"hunter":Vector2(245,411),"archer":Vector2(294,453)}
const INK_HEIGHT := {"hunter":341.0,"archer":403.0}
# Hero is deliberately shorter, not squeezed shorter: geometry preserves original aspect.
const HEIGHT_SCALE := {"hunter":.90,"archer":1.0}

static func count(sprite: String, action: int) -> int:
	var clips: Array = Lib.CLIPS[sprite]
	return clips[action].x if action<clips.size() else 0

static func key(sprite: String, a: int) -> String:
	return sprite+"@"+ACTIONS[a]

static func install(textures: Dictionary, sprite: String) -> bool:
	var ready := {}
	for a in range(ACTIONS.size()):
		var n:=count(sprite,a)
		if n<=0:
			if a<=ATTACK: return false
			continue
		var path := "res://assets/hero_motion/%s_%s.png"%[sprite,ACTIONS[a]]
		var art := (load(path) as Texture2D) if ResourceLoader.exists(path) else null
		var grid: Vector2i = Lib.CLIPS[sprite][a]
		if not art or art.get_width()!=grid.y*Lib.CELL or art.get_height()!=ceili(float(grid.x)/grid.y)*Lib.CELL:
			if a<=ATTACK: return false
			continue
		var canvas := CanvasTexture.new()
		canvas.diffuse_texture=art
		canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		canvas.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
		ready[key(sprite,a)] = canvas
	textures.merge(ready,true)
	return true

static func source(sprite: String, pose: Vector2i) -> Rect2:
	var grid: Vector2i=Lib.CLIPS[sprite][pose.x]
	var index:=clampi(pose.y,0,grid.x-1)
	var xy:=Vector2(index % grid.y, floori(float(index)/grid.y))*Lib.CELL+Vector2(Lib.GUTTER,Lib.GUTTER)
	var side:=Lib.CELL-Lib.GUTTER*2
	return Rect2(xy,Vector2(side,side))

static func destination(sprite: String, height: float) -> Rect2:
	var factor: float = height*float(HEIGHT_SCALE[sprite])/float(INK_HEIGHT[sprite])
	return Rect2(-Vector2(PIVOTS[sprite])*factor, Vector2(512,512)*factor)

static func loop_pose(sprite: String, a: int, cycles: float) -> Vector2i:
	var n:=count(sprite,a)
	return Vector2i(a,posmod(floori(cycles*n),n))

static func player_pose(model, stride: float, move_age: float=-1.0, left_release: bool=false) -> Vector2i:
	var s: String=model.hero_data().sprite
	var dur: float=model.visual_attack_duration
	var age: float=model.elapsed-model.visual_attack_at
	if model.hero==0:
		var skill_age:float=model.elapsed-model.visual_skill_at
		var skill:=FURY if model.visual_skill_kind=="fury" else MARK
		var skill_dur:=FURY_CLIP if skill==FURY else MARK_CLIP
		# Don't obscure immediate melee contact or rewind to an old cast after a new hit.
		if model.visual_skill_kind!="" and model.visual_skill_at>model.visual_attack_at and (dur<=0.0 or age>.135):
			if skill_age>=0.0 and skill_age<skill_dur and count(s,skill)>0:
				return Vector2i(skill,clampi(floori(skill_age/skill_dur*count(s,skill)),0,count(s,skill)-1))
	if dur>0.0 and age>=0.0:
		if model.hero==0:
			# Render all three beats (including the raised hands) on EVERY accepted
			# strike. The existing hit and cooldown have already fired immediately.
			if age<dur: return hunter_swing(dur,age,basic_clip(s,model.visual_basic_variant))
		else:
			if age<dur:
				var clip:=bow_clip(model.visual_attack_kind,model.visual_basic_variant)
				# Use the model's real pending event rather than guessing by the video or wall clock.
				if model.visual_attack_grounded and model.archer_release>0.0:
					return preparation(BOW_RELEASE,1.0-model.archer_release/Run.ARCHER_DRAW,clip)
				var delay: float = Run.ARCHER_DRAW if model.visual_attack_grounded else 0.0
				var sample_age:=age
				# After a grounded shot the game's short plant has already ended. On
				# turning, switch straight to the new run instead of flipping the bow
				# during release. Same-direction running eases out of recovery early.
				if left_release: return locomotion(s,model,stride)
				if move_age>=0.0:
					var window:=minf(.095,dur-move_age)
					if window<=0.0 or age>=move_age+window: return locomotion(s,model,stride)
					sample_age=lerpf(move_age,dur,clampf((age-move_age)/window,0.0,1.0))
				return recovery(s,BOW_RELEASE,clampf((sample_age-delay)/(dur-delay),0.0,1.0),clip)
	return locomotion(s,model,stride)

static func facing_for(model, pose:Vector2i)->int:
	# Once the projectile releases, the art retains its shot direction until the
	# animation switches to actual locomotion. The independently simulated aim is untouched.
	if pose.x in [FURY,MARK]: return model.visual_skill_face
	if pose.x>=ATTACK:
		# Keep both hands and the entire silhouette in the accepted attack direction.
		return model.visual_attack_face
	return model.face

static func hunter_windup(duration:float) -> float:
	return minf(HUNTER_WINDUP_MAX,duration*.225)

static func hunter_swing(duration:float,age:float,clip:int=ATTACK) -> Vector2i:
	var windup:=hunter_windup(duration)
	if age<windup: return preparation(HUNTER_CONTACT,age/maxf(.001,windup),clip)
	var recover_at:=windup+HUNTER_CONTACT_HOLD
	if age<recover_at: return Vector2i(clip,HUNTER_CONTACT)
	var progress:=clampf((age-recover_at)/maxf(.001,duration-recover_at-1./60.),0.,1.)
	return recovery("hunter",HUNTER_CONTACT+1,progress,clip)

static func is_basic_clip(clip:int) -> bool:
	return clip==ATTACK or clip>=THRUST

static func basic_clip(sprite:String,variant:int) -> int:
	var which:int=BASIC_CLIPS[sprite][clampi(variant,0,2)]
	return which if count(sprite,which)>HUNTER_CONTACT else ATTACK

static func bow_clip(kind:String, variant:int=0) -> int:
	var clip:=FROST if kind=="frost" else (VOLLEY if kind=="volley" else basic_clip("archer",variant))
	return clip if count("archer",clip)>BOW_RELEASE else ATTACK

static func preparation(contact: int, t: float, clip:int=ATTACK) -> Vector2i:
	return Vector2i(clip,clampi(floori(clampf(t,0.,1.)*contact),0,contact-1))

static func recovery(s: String, contact: int, t: float, clip:int=ATTACK) -> Vector2i:
	var n:=count(s,clip)
	return Vector2i(clip,clampi(contact+floori(clampf(t,0.,1.)*(n-contact)),contact,n-1))

static func locomotion(s:String, model, stride:float) -> Vector2i:
	if model.climbing:
		return loop_pose(s,RUN,model.p.y/76.0)
	if not model.grounded:
		# Use an extended/tucked leg phase from the same painted run, never the old model.
		var air:=clampf((model.v.y+Run.PLAYER_JUMP_SPEED)/(Run.PLAYER_JUMP_SPEED*2.0),0.,1.)
		return loop_pose(s,RUN,lerpf(.18,.48,air))
	if absf(model.v.x)>1.0: return loop_pose(s,RUN,stride)
	return loop_pose(s,IDLE,model.elapsed*.68)

static func boss_pose(e: Dictionary, elapsed: float) -> Vector2i:
	var s:="archer"
	if e.wind>0.: return preparation(BOW_RELEASE,1.-float(e.wind)/maxf(float(e.windup),.001),bow_clip(str(e.get("boss_mode","aim"))))
	var released: float = e.get("boss_cast_timer",0.)
	if released>0.: return recovery(s,BOW_RELEASE,1.-released/.34,bow_clip(str(e.get("boss_cast","aim"))))
	if float(e.get("rooted",0.))>0.: return Vector2i(IDLE,0)
	if not is_nan(float(e.get("ladder_exit",NAN))): return loop_pose(s,RUN,float(e.y)/76.)
	if e.get("falling",false): return loop_pose(s,RUN,.3)
	if absf(float(e.get("motion_vx",0.)))>1.: return loop_pose(s,RUN,float(e.x)*float(e.facing)/87.)
	return loop_pose(s,IDLE,elapsed*.68)
