extends SceneTree
# Isolated contract + real RunModel terrain/damage probe. Input routing, dash ownership and
# the live HUD belong to the separate shop integration. No touch hardware is emulated here.
const Dash = preload("res://game/gear_dash.gd")
const Run = preload("res://game/run_model.gd")
var checks := 0
var failures := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func started(direction: int, now: float=1.0):
	var d = Dash.new()
	ck(not d.press(direction, now-0.1, true), "first press does not start a dash")
	ck(d.press(direction, now, true), "same direction starts a dash")
	return d

func timings() -> void:
	var d = Dash.new()
	ck(not d.press(1, 0.0, false) and not d.press(1, 0.1, true), "disabled gear does not prime")
	ck(not d.press(-1, 0.2, true) and not d.press(1, 0.3, true), "alternating directions don't dash")
	ck(not d.press(1, 0.56 + 0.01, true) and not d.active(), "late press starts a new pair")
	ck(d.press(1, 0.83, true) and d.active(), "upper limit of double press accepted")
	ck(is_equal_approx(d.cooldown_left(0.83), 4.0), "cooldown starts on activation")
	ck(d.request_dx(0.0)==0.0 and d.request_dx(-1.0)==0.0 and d.request_dx(NAN)==0.0, "invalid dt doesn't move")
	ck(is_equal_approx(d.request_dx(1.0), 140.0), "even a long tick requests at most 140 pixels")
	ck(not d.press(-1, 0.9, true) and d.request_dx(0.01)>0.0, "extra input cannot reverse an active dash")
	d.cancel()
	ck(not d.active() and d.request_dx(0.05)==0.0 and d.cooldown_left(1.0)>0.0, "stun/stage cancel preserves cooldown")
	ck(not d.press(-1, 4.82, true) and not d.press(-1, 4.83, true) and d.press(-1, 4.88, true), "no taps queued during recharge")
	d.reset()
	ck(not d.active() and d.cooldown_left(0.0)==0.0, "new run clears all state")
	d.press(1,0.0,true)
	d.clear_taps()
	ck(not d.press(1,0.05,true), "menu/focus boundary clears pre-armed touch")
	d.press(1,0.06,false)
	ck(not d.press(1,0.07,true) and not d.press(1,0.03,true), "eligibility change or reversed clock does not consume stale input")
	d.clear_taps()
	ck(not d.press(0,0.04,true) and not d.press(2,0.05,true), "reject neutral and malformed directions")

func free_travel() -> void:
	for dir in [-1,1]:
		for dt in [1.0/30,1.0/60,1.0/120,0.5]:
			var d = started(dir)
			var moved := 0.0
			var frames := 0
			while d.active() and frames < 64:
				var dx:float=d.request_dx(dt)
				ck(dx*dir>0.0 and is_equal_approx(dx,d.request_dx(dt)), "reading distance is idempotent")
				moved += dx
				d.finish_step(dx,dx)
				frames += 1
			ck(not d.active() and absf(moved-dir*140.0)<0.00001,"identical endpoint at 30/60/120 Hz and on a long tick")
			ck(frames==ceili(Dash.DURATION/float(dt)) and d.cooldown_left(1.3)>0.0,"duration and cooldown independent of frame rate")
		for actual in [7.0,0.0,-0.5]:
			var d=started(dir)
			d.finish_step(d.request_dx(0.02),dir*actual)
			ck(not d.active() and d.request_dx(0.1)==0.0 and d.cooldown_left(1.02)>0.0,"partial, zero or reverse displacement ends dash")

func real_run_step(r, d, dt:float) -> void:
	var requested:float=d.request_dx(dt)
	# Exercise the unchanged collision path with an equivalent input delta, not a direct
	# teleport. Production binds this before horizontal clamping, at the same point in move().
	var speed:float=Run.PLAYER_SPEEDS[r.hero]+r.shop.bonus("speed")
	var x:float=r.p.x
	r.move(dt,requested/(speed*dt),0.0)
	d.finish_step(requested,r.p.x-x)

func geometry_and_damage() -> void:
	for dir in [-1,1]:
		var r = Run.new()
		r.prepare_run(1,27)
		ck(r.begin_prepared_stage(), "menu preparation enters combat")
		var d=started(dir)
		var x := 600.0
		r.p=Vector2(x,r.floor_y_at(x))
		r.rocks().clear()
		var wall := Rect2(x+60.0 if dir==1 else x-62.0,r.p.y-140.0,2.0,400.0)
		r.rocks().append(wall)
		real_run_step(r,d,0.20)
		var expected:float=wall.position.x-Run.PLAYER_HALF if dir==1 else wall.end.x+Run.PLAYER_HALF
		ck(absf(r.p.x-expected)<0.01 and not d.active(), "real world mover clips thin wall from either side on a long frame")
		r.rocks().clear()
		r.p=Vector2(1200.0,r.floor_y_at(1200.0))
		r.v=Vector2.ZERO
		r.grounded=true
		var floor:float=r.p.y
		var from_x:float=r.p.x
		r.jump()
		d=started(dir)
		for _i in range(11):
			if d.active(): real_run_step(r,d,1.0/60)
		ck(absf(r.p.x-from_x-dir*140)<0.003 and not r.grounded and r.p.y<floor-20.0,"full horizontal travel midair; gravity and normal jump continue")
		d=started(dir)
		real_run_step(r,d,0.01)
		var hp:float=r.hp
		ck(d.active() and r.immunity==0.0,"no i-frames during dash")
		r.take_hit(r.foes[0])
		ck(r.hp<hp,"real enemy hit is accepted during the dash")

func _initialize() -> void:
	timings()
	free_travel()
	geometry_and_damage()
	print("GearDash: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
