extends RefCounted

const DROP := 156.0
const EXTRA_WIDTH := 320.0
const PROTECTION := 295.0
var cinematic := false
var age := 0.0
var seeker: Dictionary = {}
var sacrifice: Dictionary = {}
var fallen: Dictionary = {}
var next_wave := 0.0
var archer: Dictionary = {}
var mirror: Dictionary = {}
var swap_at := 0.0
var rain_at := 0.0
var rain: Dictionary = {}

func protected(r, foe: Dictionary) -> bool:
	if foe.get("mirror",false): return true
	if not foe.get("reborn",false): return false
	if cinematic: return true
	for add in r.foes:
		if add.hp>0 and add.get("elite_owner",-1)==foe.combat_id and absf(add.x-foe.x)<=PROTECTION:
			return true
	return false

func summon(r, x: float) -> Dictionary:
	var path = r.world.crossing(1)
	var at := Vector2(clampf(x,path.left+path.span()+35,r.width()-35),r.FLOOR+path.descent)
	r.elites._spawn(r,seeker,at)
	var add: Dictionary = r.foes.back()
	add.elite_expire = INF
	return add

func begin(r, foe: Dictionary) -> void:
	cinematic = true
	fallen=foe.duplicate(true)
	seeker = foe
	r._interrupt_for_night_stun()
	r.tools.stop()
	r.butcher.reset()
	r.v = Vector2.ZERO
	r.rupture_left = 0.0
	r.effects.clear()
	r.bolts.clear()
	r.arrows.clear()
	r.marks.clear()
	r.elites.summons.erase(foe.combat_id)
	for add in r.foes:
		if add.get("elite_owner",-1)==foe.combat_id: add.hp=0
	var path = r.world.crossing(1)
	path.rock_at = -1
	var edge: float = path.left+path.span()
	r.p.x=clampf(r.p.x,edge+45,r.width()-45)
	r.p.y=r.FLOOR
	r.grounded=true
	var side := 1 if r.p.x<edge+290 else -1
	r.face=side
	foe.x=r.p.x+side*198
	foe.y=r.FLOOR
	foe.home=foe.x
	foe.facing=-side
	foe.aim=-side
	foe.reborn=true
	foe.motion_vx=0.0
	foe.motion_vy=0.0
	foe.chill=0.0
	foe.turn_lock=0.0
	foe.h*=.73
	foe.body_scale=.73
	foe.speed*=1.6
	foe.max_hp=ceilf(foe.max_hp*.65)
	foe.hp=foe.max_hp
	foe.wind=0.0
	foe.cooldown=.5
	foe.returning=false
	foe.falling=false
	foe.boss_cast_timer=0.0
	foe.rooted=0.0
	foe.marked=0.0
	foe.stun=0.0
	foe.flash=0.0
	for key in ["mine_cast","blood_ticks_left","pending_mark_burst","slain_by_hero","rune_ready","dash_ready"]:
		foe.erase(key)
	sacrifice=summon(r,foe.x-side*58)

func scene(r, dt: float) -> void:
	age+=dt
	var path = r.world.crossing(1)
	if age<1.12:
		seeker.windup=.52
		seeker.wind=clampf(1.12-age,0.0,.52)
		seeker.boss_mode="slash"
	elif not sacrifice.is_empty():
		r.audio_cue.emit("swing")
		r.foes.erase(sacrifice)
		sacrifice={}
		seeker.wind=0.0
		seeker.boss_cast_timer=.31
	seeker.boss_cast_timer=maxf(0,seeker.boss_cast_timer-dt)
	path.descent=DROP*smoothstep(1.48,3.05,age)
	r.p.y=r.FLOOR+path.descent
	seeker.y=r.p.y
	seeker.home_y=r.p.y
	if age<3.25: return
	cinematic=false
	seeker.aggro_time=8.0
	path.next_rock=1.6
	wave(r)

func wave(r) -> void:
	var path=r.world.crossing(1)
	var left: float = path.left+path.span()+35
	var right: float = r.width()-35
	var direction := 1 if seeker.x-left<right-seeker.x else -1
	summon(r,seeker.x+direction*78)
	summon(r,seeker.x+direction*174)
	next_wave=r.elapsed+9.0

func split(r, foe: Dictionary) -> void:
	archer=foe
	archer.range=650.0
	mirror=foe.duplicate(true)
	mirror.mirror=true
	mirror.combat_id=r.elites.next_id
	r.elites.next_id+=1
	mirror.gold=0
	mirror.xp=0
	mirror.erase("blood_ticks_left")
	r.foes.append(mirror)
	swap_at=r.elapsed+r.rng.randf_range(3.2,5.6)
	rain_at=r.elapsed+2.2
	sync(r)

func sync(r) -> void:
	if mirror.is_empty(): return
	var path=r.world.crossing(2)
	var axis: float = path.left*2+path.span()
	var center := axis*.5
	if absf(archer.x-center)<128:
		archer.x=center+(128.0 if archer.x>=center else -128.0)
	mirror.x=axis-archer.x
	mirror.y=archer.y
	mirror.hp=archer.hp
	mirror.aim=-archer.aim
	mirror.facing=-archer.facing
	mirror.aim_point=Vector2(axis-archer.aim_point.x,archer.aim_point.y)
	for key in ["wind","windup","boss_mode","boss_cast","boss_cast_timer","boss_cast_count","motion_vy","rain_floor"]:
		if archer.has(key): mirror[key]=archer[key]
	mirror.motion_vx=-archer.motion_vx
	if archer.has("rain_xs"):
		mirror.rain_xs=PackedFloat32Array()
		for x in archer.rain_xs: mirror.rain_xs.append(axis-x)

func reflect(r, first: int) -> void:
	if mirror.is_empty(): return
	var path=r.world.crossing(2)
	for i in range(first,r.bolts.size()):
		var bolt: Dictionary = r.bolts[i].duplicate()
		bolt.pos.x=2*path.left+path.span()-bolt.pos.x
		bolt.vel.x=-bolt.vel.x
		r.bolts.append(bolt)

func step(r,dt: float) -> void:
	if not seeker.is_empty() and seeker.hp>0 and r.elapsed>=next_wave:
		var alive := 0
		for add in r.foes:
			if add.get("elite_owner",-1)==seeker.combat_id and add.hp>0: alive+=1
		if alive<2:
			if alive==0: wave(r)
			else:
				summon(r,seeker.x+90*signf(r.p.x-seeker.x))
				next_wave=r.elapsed+9.0
	if archer.is_empty() or archer.hp<=0: return
	var path=r.world.crossing(2)
	path.widening=move_toward(path.widening,EXTRA_WIDTH,dt*320)
	archer.high=path.left+path.span()-65
	archer.aggro_time=4.0
	archer.returning=false
	sync(r)
	if r.elapsed>=swap_at and archer.wind<=0 and archer.rooted<=0:
		archer.x=mirror.x
		archer.aim=-archer.aim
		archer.facing=mirror.facing
		swap_at=r.elapsed+r.rng.randf_range(3.2,5.6)
		sync(r)
	if r.elapsed>=rain_at and rain.is_empty():
		rain={"rain_floor":path.FLOOR+path.depth(),"wind":.85,"windup":.85,"rain_xs":PackedFloat32Array()}
		for offset in [-90,0,90]:
			var x: float = r.p.x+offset
			if x>path.left+20 and x<path.left+path.span()-20: rain.rain_xs.append(x)
	if not rain.is_empty():
		rain.wind-=dt
		if rain.wind<=0:
			var first: int = r.bolts.size()
			r.DrowBoss.release(r,rain)
			for i in range(first,r.bolts.size()): r.bolts[i].source=archer
			rain={}
			rain_at=r.elapsed+3.0

func draw(v) -> void:
	var r=v.model
	if not rain.is_empty(): r.DrowBoss.warning(v,rain)
	if seeker.is_empty(): return
	var bounds: Rect2 = v.gutter.area
	bounds.position.y-=v.camera_lift
	v.draw_rect(bounds,Color("#060615",.26*smoothstep(1.1,1.8,age)))
	if seeker.hp<=0: return
	var at := Vector2(seeker.x-v.cam,seeker.y-34)
	if cinematic and age<.60:
		var fade := smoothstep(0,.52,age)
		v.enemy_actor(fallen,Vector2(fallen.x-v.cam,fallen.y-26*fade),Color(1.55,.65,.5,1.0-fade))
		v.Venom.bloom(v,at,64*(1-fade),Color(1,.3,.2,.5))
	if cinematic and age>=1.12 and age<1.5:
		var cut := at+Vector2(seeker.aim*58,7)
		var progress := (age-1.12)/.38
		v.draw_line(cut-Vector2(24,28),cut+Vector2(24,28),Color(1,.26,.18,1.0-progress),5,true)
		for i in 12:
			var dir := Vector2.from_angle(i*2.4)
			var point := cut+dir*(14+38*progress)+Vector2(0,20*progress*progress)
			v.draw_line(point,point+dir*6,Color(1,.55,.31,1.0-progress),2,true)
	if not protected(r,seeker) or cinematic: return
	for add in r.foes:
		if add.get("elite_owner",-1)==seeker.combat_id and add.hp>0 and absf(add.x-seeker.x)<=PROTECTION:
			v.draw_line(at,Vector2(add.x-v.cam,add.y-22),Color(1,.36,.25,.72),2,true)
	v.draw_circle(at,46,Color(.94,.24,.14,.12))
	v.draw_arc(at,46,0,TAU,48,Color("#ffb37b"),2,true)
