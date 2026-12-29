extends RefCounted

const DROP := 156.0
const EXTRA_WIDTH := 320.0
const PROTECTION := 295.0
const REBIRTH_DIALOGUE_AT := .86
const STRIKE_AT := 1.48
const DROP_START := 1.84
const DROP_END := 3.41
const SCENE_TIME := 3.78
const SEEKER_LINES := [
	["seeker","Ты думал, шахта меня отпустит?"],
	["hero","Зачем тебе приспешники?"],
	["seeker","Чтобы открыть путь вниз."]
]
var cinematic := false
var age := 0.0
var phase_lines: Array = []
var phase_line := 0
var phase_dialogue_at := 0.0
var seeker: Dictionary = {}
var sacrifice: Dictionary = {}
var fallen: Dictionary = {}
var next_wave := 0.0
var hero_start_y := 0.0
var archer: Dictionary = {}
var mirror: Dictionary = {}
var swap_at := 0.0
var rain_at := 0.0
var rain: Dictionary = {}
var interlude_boss: Dictionary = {}
var interlude_start := 0.0
var hunt_boss: Dictionary = {}

func queue_phase_dialogue(lines: Array, start_at: float=.86) -> void:
	phase_lines=lines
	phase_line=0
	phase_dialogue_at=start_at

func dialogue_ready() -> bool:
	return cinematic and phase_line<phase_lines.size() and age>=phase_dialogue_at

func advance_dialogue() -> void:
	if dialogue_ready(): phase_line+=1

func update_phase_age(dt: float) -> bool:
	if dialogue_ready(): return false
	age+=dt
	if phase_line<phase_lines.size(): age=minf(age,phase_dialogue_at)
	return true

func appearance_alpha(foe:Dictionary) -> float:
	if not cinematic: return 1.0
	if foe.get("reborn",false): return smoothstep(.34,.75,age)
	if foe==sacrifice: return smoothstep(.53,REBIRTH_DIALOGUE_AT,age)
	if foe.get("mirror",false): return smoothstep(.15,.70,age)
	return 1.0

func seeker_active() -> bool:
	return not seeker.is_empty() and seeker.hp>0

func seeker_frame(r) -> Vector2:
	var path=r.world.crossing(1)
	var left:float=path.left+path.span()
	var center:float=(left+r.width())*.5
	var pair:float=lerpf(r.p.x,float(seeker.x),.4)
	var focus:=lerpf(center,pair,.44)
	# Tilt down with the descending floor. Keep the fight above the touch bar.
	var lift:float=-path.descent-68.0*smoothstep(DROP_START,DROP_END,age)
	return Vector2(focus-480.0,lift)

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
	age=0.0
	queue_phase_dialogue(SEEKER_LINES,REBIRTH_DIALOGUE_AT)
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
	r.p.x=clampf(r.p.x,edge+74,r.width()-90)
	hero_start_y=minf(r.p.y,float(r.FLOOR))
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
	var previous_age:=age
	if not update_phase_age(dt): return
	if not interlude_boss.is_empty():
		advance_interlude(r,dt)
		return
	var path = r.world.crossing(1)
	if age<STRIKE_AT:
		seeker.windup=.52
		seeker.wind=clampf(STRIKE_AT-age,0.0,.52) if age>=REBIRTH_DIALOGUE_AT and not dialogue_ready() else 0.0
		seeker.boss_mode="slash"
	elif not sacrifice.is_empty():
		r.audio_cue.emit("swing")
		r.foes.erase(sacrifice)
		sacrifice={}
		seeker.wind=0.0
		seeker.boss_cast_timer=.31
	seeker.boss_cast_timer=maxf(0,seeker.boss_cast_timer-dt)
	if previous_age<DROP_START and age>=DROP_START: r.audio_cue.emit("drop")
	if previous_age<DROP_END and age>=DROP_END: r.audio_cue.emit("night_slam")
	path.descent=DROP*smoothstep(DROP_START,DROP_END,age)
	r.p.y=lerpf(hero_start_y,float(r.FLOOR),smoothstep(0,.38,age))+path.descent
	seeker.y=r.FLOOR+path.descent
	seeker.home_y=seeker.y
	if age<SCENE_TIME: return
	cinematic=false
	seeker.aggro_time=8.0
	path.next_rock=1.6
	wave(r)

func wave(r) -> void:
	var path=r.world.crossing(1)
	var left: float = path.left+path.span()+35
	var right: float = r.width()-35
	var direction := 1 if seeker.x-left<right-seeker.x else -1
	var sites:Array[float]=[]
	# Keep the arrival readable: do not spawn on the hero or pile up at a wall.
	for offset in [88,168,-88,-168,246,-246]:
		var x:float=seeker.x+direction*offset
		if x<left or x>right or absf(x-r.p.x)<64.0: continue
		if not sites.is_empty() and absf(x-sites[0])<64.0: continue
		sites.append(x)
		if sites.size()==2: break
	for x in sites: summon(r,x)
	next_wave=r.elapsed+9.0

func archer_active() -> bool:
	return not archer.is_empty() and archer.hp>0

func archer_frame(r) -> Vector2:
	var path=r.world.crossing(2)
	# Follow the closer figure so the hero and the next attack stay in view.
	var close:Dictionary=archer if absf(r.p.x-archer.x)<=absf(r.p.x-mirror.x) else mirror
	var offset:=clampf(float(close.x)-r.p.x,-370.0,370.0)
	var focus:float=r.p.x+offset*.35
	if cinematic:
		var outer_left:=minf(r.p.x,minf(archer.x,mirror.x))
		var outer_right:=maxf(r.p.x,maxf(archer.x,mirror.x))
		focus=(outer_left+outer_right)*.5
	var left:float=path.left-240.0
	var right:float=path.left+path.span()+240.0
	var camera:=clampf(focus-480.0,left,maxf(left,right-960.0))
	return Vector2(camera,351.0-r.floor_y_at(r.p.x))

func hunt_near(r) -> bool:
	return not hunt_boss.is_empty() and hunt_boss.hp>0 \
		and absf(r.p.x-hunt_boss.x)<=540.0 and absf(r.p.y-hunt_boss.y)<=185.0

func hunt_frame(r) -> Vector2:
	var focus:=lerpf(r.p.x,float(hunt_boss.x),.38)
	return Vector2(clampf(focus-480.0,0.0,r.width()-660.0),351.0-r.floor_y_at(r.p.x))

func interlude_title() -> String:
	if interlude_boss.is_empty(): return ""
	return "Ледяная лучница · Отражение" if interlude_boss.style=="archer_boss" else "Ночной мясник · Охота"

func begin_interlude(r, foe: Dictionary) -> void:
	cinematic=true
	age=0.0
	interlude_boss=foe
	interlude_start=r.elapsed
	r._interrupt_for_night_stun()
	r.tools.stop()
	r.butcher.reset()
	r.bolts.clear()
	r.arrows.clear()
	r.marks.clear()
	r.effects.clear()
	foe.flash=0.0
	foe.wind=0.0
	foe.boss_cast=""
	foe.boss_cast_timer=0.0
	foe.motion_vx=0.0
	foe.aim=1 if r.p.x>=foe.x else -1
	foe.facing=foe.aim
	if foe.style=="archer_boss":
		split(r,foe)
		r.audio_cue.emit("frost")
		queue_phase_dialogue([
			["drow","Видишь трещины? Лёд уже выбрал, что отразить."],
			["hero","Тогда посмотрим, кто из вас настоящий."],
		],.72)
	else:
		hunt_boss=foe
		r.Night.Leap.cancel(foe)
		foe.hook_phase=""
		foe.mist_life=0.0
		foe.erase("rapid_started_at")
		if r.night_hook_latched: r.end_night_reel(false)
		r.audio_cue.emit("night_slam")
		queue_phase_dialogue([
			["butcher","Убегай. Я всё равно тебя догоню."],
			["hero","Придётся подойти поближе."],
		],.72)

func advance_interlude(r,dt: float) -> void:
	if interlude_boss.style=="archer_boss":
		expand_archer_floor(r,dt)
		if age>=1.15:
			# Preserve the regular delays for the first swap and arrow rain.
			swap_at+=r.elapsed-interlude_start
			rain_at+=r.elapsed-interlude_start
	if age<1.15: return
	cinematic=false
	interlude_boss={}

func expand_archer_floor(r,dt: float) -> void:
	var path=r.world.crossing(2)
	path.widening=move_toward(path.widening,EXTRA_WIDTH,dt*320)
	archer.high=path.left+path.span()-65
	archer.aggro_time=4.0
	archer.returning=false
	sync(r)

func draw_interlude(v) -> void:
	if interlude_boss.is_empty(): return
	var ice:bool=interlude_boss.style=="archer_boss"
	var actor:Dictionary=mirror if ice else interlude_boss
	var foot:=Vector2(actor.x-v.cam,actor.y)
	var hue:=Color("#80d3fc") if ice else Color("#e08c67")
	var strength:=sin(PI*smoothstep(0.0,1.15,age))
	v.Venom.glow(v,foot-Vector2(0,40),144.0,150.0,hue,.37*strength)
	for i in 12:
		var offset:=Vector2((i-5.5)*(5.0+age*7.0),-12.0-(i*27)%75-20.0*age)
		var point:=foot+offset
		v.draw_line(point,point+Vector2(2.0,-7.0),Color(hue,.65*strength),2.0,true)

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
	expand_archer_floor(r,dt)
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

func draw_chamber_wall(v,bounds:Rect2) -> void:
	var wall_x:float=v.model.width()-v.cam
	if wall_x>=bounds.end.x: return
	var top:float=bounds.position.y-v.camera_lift-2
	var bottom:float=bounds.end.y-v.camera_lift+2
	var outline:=PackedVector2Array()
	for i in range(floori(top/46.0),ceili(bottom/46.0)+1):
		outline.append(Vector2(wall_x-13+9*sin(i*2.7),i*46.0))
	var wall:=outline.duplicate()
	wall.append(Vector2(bounds.end.x+2,outline[-1].y))
	wall.append(Vector2(bounds.end.x+2,outline[0].y))
	var art:Texture2D=v.TerrainInk.MATERIALS[v.model.stage]
	var uv:=PackedVector2Array()
	for p in wall:
		uv.append(Vector2(p.x-wall_x+24.0,95.0+(p.y-outline[0].y)*.14)/Vector2(art.get_size()))
	v.draw_polygon(wall,PackedColorArray([Color("#526477")]),uv,art)
	v.draw_polyline(outline,Color("#263341"),6.0,true)

func draw(v) -> void:
	var r=v.model
	if not rain.is_empty(): r.DrowBoss.warning(v,rain)
	draw_interlude(v)
	if not seeker_active(): return
	var bounds: Rect2 = v.gutter.area
	bounds.position.y-=v.camera_lift
	v.draw_rect(bounds,Color("#060615",.13*smoothstep(1.1,1.8,age)))
	var at := Vector2(seeker.x-v.cam,seeker.y-34)
	if cinematic and age<.60:
		var fade := smoothstep(0,.52,age)
		v.enemy_actor(fallen,Vector2(fallen.x-v.cam,fallen.y-26*fade),Color(1.55,.65,.5,1.0-fade))
		v.Venom.bloom(v,at,64*(1-fade),Color(1,.3,.2,.5))
	if cinematic and age>=STRIKE_AT and age<STRIKE_AT+.38:
		var cut := at+Vector2(seeker.aim*58,7)
		var progress := (age-STRIKE_AT)/.38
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
