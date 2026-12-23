extends RefCounted
# Per-hero sheets are 8×4. Rows: breathing ready, run, attack, aerial/climb.
# The body draws and releases while the grounded archer plants her feet.
const Run = preload("res://game/run_model.gd")
const HERO_CELL := Vector2(216,144)
const FOE_CELL := Vector2(144,132)
const ENEMY_SPRITES := ["creature_moth","creature_bird","creature_toad","creature_ram","creature_mole"]
const HERO_SPRITES := ["hunter","archer"]

static func phase(frame: float) -> int:
	return posmod(floori(frame),8)

static func hero_frames(m, stride: float) -> Vector4i:
	var row := 0
	var frame := phase(m.elapsed*3.1)
	if m.climbing:
		row = 3
		frame = 4+posmod(floori(m.p.y/9.0),4)
	elif not m.grounded:
		row = 3
		frame = clampi(floori((m.v.y+Run.PLAYER_JUMP_SPEED)/(Run.PLAYER_JUMP_SPEED*.51)),0,3)
	elif absf(m.v.x)>1.0:
		row = 1
		frame = phase(stride*8.0)
	var dur: float = m.visual_attack_duration
	var age: float = m.elapsed-m.visual_attack_at
	if dur>0.0 and age>=0.0 and age<dur:
		if m.hero==1:
			# Attack row 0 is full draw, 1 is the string snapping, 2–3 recoil,
			# then the last four poses reset the bow. Movement can resume during reset.
			var draw_time := Run.ARCHER_DRAW if m.visual_attack_grounded else 0.0
			var upper: int
			if age<draw_time-.00001:
				var draw_progress := age/draw_time
				upper = 5 if draw_progress<.27 else (6 if draw_progress<.61 else 0)
			else:
				var release_age := clampf((age-draw_time)/(dur-draw_time),0.0,1.0)
				upper = clampi(1+floori(release_age*7.0),1,7)
			if m.archer_plant>0.0:
				return Vector4i(0,2,upper,2)
			return Vector4i(upper if row==0 else frame,2 if row==0 else row,upper,2)
		# The Hunter's melee impact remains immediate.
		var frac := clampf(age/dur,0.0,1.0)
		var upper := clampi(floori(sqrt(frac)*8.0),0,7)
		return Vector4i(upper if row==0 else frame,2 if row==0 else row,upper,2)
	return Vector4i(frame,row,frame,row)

static func foe_frames(e: Dictionary, seconds: float) -> Vector2i:
	if e.wind>0.0:
		return Vector2i(clampi(floori(8.0*(1.0-float(e.wind)/e.windup)),0,7),1)
	if e.charge_timer>0.0:
		return Vector2i(clampi(floori((.32-float(e.charge_timer))*11.0),0,4),2)
	var after: float = e.recovery-e.cooldown
	if after >= 0.0 and after < .27:
		return Vector2i(clampi(floori(after*8.0/.27),0,7),2)
	# Root stops striding/flying, not preparing a legal attack from the same spot.
	if float(e.get("rooted",0.0))>0.0: return Vector2i(0,0)
	if e.hover>0.0:
		return Vector2i(phase(seconds*(14.0 if e.style=="bolt" else 10.0)+float(e.home)*.047),0)
	if not is_nan(float(e.get("ladder_exit",NAN))):
		return Vector2i(phase(float(e.y)/5.7),0)
	if e.get("falling",false): return Vector2i(2,0)
	if absf(float(e.get("motion_vx",0.0)))>0.5:
		return Vector2i(phase(float(e.get("walk_distance",0))*.17+float(e.home)*.03),0)
	return Vector2i(0,0)

static func landing_scale(remaining: float) -> Vector2:
	# Ease down and rebound around the planted soles rather than sliding the player.
	var p := 1.0-clampf(remaining/.155,0.0,1.0)
	var compression := sin(PI*p)*(1.0-p)*.23
	return Vector2(1.0+compression*.57,1.0-compression)

static func cell(frame: Vector2i, size: Vector2) -> Rect2:
	return Rect2(Vector2(frame)*size,size)
