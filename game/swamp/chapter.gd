extends RefCounted
const Water=preload("res://game/swamp/swamp_water.gd")
const Spawn=preload("res://game/foe_spawn.gd")
const LENGTH:=4060.0
const BANK:=407.0
const ARENA:=Vector2(2050,2990)
var story
var token:int
var water:=Water.new()
var decks:Array[Rect2]=[]
var age:=0.0
var scene:=0.0
var sink:=0.0
var caption:=""
var until:=0.0
var done:=false

func say(line:String,seconds:float)->void:
	caption=line
	until=age+seconds

func floor_at(x:float)->float:
	for pool in water.pools:
		if x>pool.position.x and x<pool.end.x: return 459
	return BANK

func enter(r)->void:
	story=load("res://game/swamp/swamp_story.gd").new()
	r.foes.clear()
	r.bolts.clear()
	r.arrows.clear()
	r.marks.clear()
	r.effects.clear()
	r.creep_pools.clear()
	r.loot.objects.clear()
	r.encounter=r.Encounter.new()
	r.hall=r.HiddenHall.new()
	r.mana_well.present=false
	r.tools.stop()
	r.tools.offer=""
	r.phases=r.BossPhases.new()
	r.elites=r.EliteCreeps.new()
	r.butcher.reset()
	r.human.room()
	r.cancel_dash()
	r.reset_dive()
	r.climbing=false
	r.ascent_rail=Rect2()
	r.p=Vector2(108,BANK)
	r.v=Vector2.ZERO
	r.grounded=true
	r.hp=minf(r.max_hp,r.hp+r.max_hp*.35)
	r.immunity=1.5
	r.night_stun_left=0
	r.combat_solids=[]
	r.route_edges.clear()
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([r.world.run_seed,"marsh"])
	var pools:Array[Rect2]=[]
	var islands:Array[Rect2]=[]
	for x in [420,1240,3120]:
		pools.append(Rect2(x,418,546,100))
		for j in 3:
			islands.append(Rect2(x+42+174*j,380+rng.randi_range(-12,10),110,15))
		var y:=rng.randi_range(305,325)
		decks.append(Rect2(x+133,y,263,18))
	water.configure(pools,islands)
	var templates:Array[Dictionary]=[]
	Spawn.populate(r.world,0,templates)
	for x in [630,1090,1520,1910,2630,3350,3810]:
		var e:=templates[0].duplicate(true)
		var fish:=floor_at(x)>BANK
		e.x=float(x)
		e.home=e.x
		e.y=floor_at(x)
		e.home_y=e.y
		e.combat_id=r.elites.next_id
		r.elites.next_id+=1
		e.name="Зубастик" if fish else "Терновый вепрь"
		e.sprite="marsh_fish" if fish else "marsh_boar"
		e.style=e.sprite
		e.hover=0
		e.hp=240.0 if fish else 390.0
		e.max_hp=e.hp
		e.damage_min=39.0
		e.damage_max=49.0
		e.cooldown=.5
		e.gold=12
		e.wind=0
		e.alert=true
		e.peaceful=false
		r.foes.append(e)
	token=story.begin(r,.69,1.18)
	say("Ядовитое болото  ·  Найди путь через топь",3)

func locked()->bool:
	return scene>0 or sink>0

func move(r,dt:float,axis:float)->void:
	var rider:=water.support_at(r.p,11) if r.grounded else -1
	r.p.y+=water.advance(dt,rider,[Rect2(r.p-Vector2(12,65),Vector2(24,65))])
	var start:Vector2=r.p
	if axis!=0: r.face=int(signf(axis))
	var dx:float=axis*r.human.speed(r.PLAYER_SPEEDS[r.hero]+r.shop.bonus("speed"))*dt
	if r.difficulty==r.Challenge.HARD: dx*=.85
	var dash:float=r.gear_dash.request_dx(dt)
	if dash!=0: dx=dash
	var arena:bool=story.phase in [story.Phase.SEEKER,story.Phase.DUO_PENDING,story.Phase.DUO]
	var pulling:bool=r.tools.active()
	if pulling:
		r.tools.pull(r,dt)
		dx=r.v.x*dt
	r.p.x=clampf(r.p.x+dx,ARENA.x if arena else 24,ARENA.y if arena else LENGTH-24)
	if dash!=0:
		r.gear_dash.finish_step(dash,r.p.x-start.x)
		r.strike_dash_path(start,r.p,dash)
	r.v.x=(r.p.x-start.x)/maxf(dt,.001)
	if not pulling: r.v.y+=930*dt
	r.p.y+=r.v.y*dt
	var floor_y:=floor_at(r.p.x)
	if start.y> BANK+2 and floor_y==BANK and start.y>=floor_at(start.x)-2:
		r.p.x=start.x
		floor_y=floor_at(start.x)
	if r.v.y>=0:
		for deck in decks:
			if start.y<=deck.position.y and r.p.x>=deck.position.x and r.p.x<=deck.end.x: floor_y=minf(floor_y,deck.position.y)
		floor_y=water.landing(start,r.p,11,floor_y,rider)
	r.grounded=r.p.y>=floor_y
	if r.grounded:
		r.p.y=floor_y
		r.v.y=0
	if start.y<418 and r.p.y>=418: r.effects.append({"kind":"creep_spit_splash","pos":r.p,"life":.30,"amount":0})
	water.apply_to_run(r,dt)

func tick(r,dt:float)->void:
	age+=dt
	if scene>0:
		scene=maxf(0,scene-dt)
		if scene<=0: story.finish_dialogue(token)
		return
	match story.phase:
		story.Phase.OUTBOUND:
			if r.p.x>LENGTH-120:
				story.reach_dead_end(token)
				scene=2.2
				say(story.DEAD_END_TEXT,scene)
		story.Phase.TURNAROUND:
			if r.v.x<0:
				story.start_return(token,water)
				say("Вода прибывает  ·  Возвращайся",2.5)
		story.Phase.BACKTRACK:
			if r.p.x<ARENA.y-40:
				r.foes.clear()
				r.bolts.clear()
				r.butcher.reset()
				if story.meet_seeker(token,Vector2(2200,BANK),ARENA):
					mutant(r.foes.back())
					say("Мутант-Сикер",1.5)
		story.Phase.DUO_PENDING:
			if story.spawn_duo(token,Vector2(2510,BANK),360,Vector2(2840,BANK),ARENA):
				for e in r.foes: mutant(e)
				say("Мутанты  ·  Мясник и Дровка",1.6)
		story.Phase.SINKING:
			r.bolts.clear()
			sink+=dt
			if sink>=2.4: done=story.finish_sink(token)

func mutant(e:Dictionary)->void:
	e.style=String(e.swamp_mutant)
	e.wind=0
	e.cooldown=1
	e.hover=0
	e.alert=true
	e.peaceful=false
	if e.style!="seeker":
		e.hp=roundf(e.hp*.65)
		e.max_hp=e.hp

func enemy(r,e:Dictionary,dt:float)->void:
	e.flash=maxf(0,e.flash-dt)
	if e.falling:
		e.motion_vy+=1050*dt
		e.y=minf(BANK,e.y+e.motion_vy*dt)
		if e.y>=BANK: e.falling=false
		return
	if e.get("stun",0)>0:
		e.stun-=dt
		e.wind=0
		return
	var dx:float=r.p.x-e.x
	var fish:bool=e.style=="marsh_fish"
	var archer:bool=e.style=="drow"
	var reach:=495.0 if archer else (145.0 if fish else (285.0 if e.is_boss else 145.0))
	if e.get("surge",0)>0:
		e.surge=maxf(0,e.surge-dt)
		var t:float=1-e.surge/.43
		e.x=lerpf(e.from_x,e.to_x,t)
		if fish: e.y=459-172*sin(PI*t)
		if not e.spent and r.foe_center(e).distance_to(r.p-Vector2(0,30))<58:
			e.spent=true
			r.take_hit(e)
		if fish and e.surge<=0: e.y=459
		return
	e.cooldown-=r.attack_clock(dt)
	if e.wind>0:
		e.wind=maxf(0,e.wind-r.attack_clock(dt))
		if e.wind>0: return
		e.cooldown=1.45 if e.is_boss else 1.8
		if archer or e.style=="butcher":
			var origin:Vector2=r.foe_center(e)
			for angle in ([-.16,0,.16] if archer else [0]):
				r.bolts.append({"pos":origin,"vel":origin.direction_to(e.aim_point).rotated(angle)*415,"life":1.55,"source":e,"kind":"toxic"})
		else:
			e.surge=.43
			e.from_x=e.x
			if fish: r.effects.append({"kind":"creep_spit_splash","pos":Vector2(e.x,418),"life":.30,"amount":0})
			e.spent=false
		return
	if e.rooted>0: return
	e.facing=1 if dx>0 else -1
	if absf(dx)<=reach and e.cooldown<=0:
		e.windup=.78
		e.wind=e.windup
		e.aim=e.facing
		e.aim_point=r.p-Vector2(0,32)
		e.to_x=clampf(r.p.x+e.aim*24,e.home-110,e.home+110) if fish else clampf(r.p.x,e.home-125,e.home+125)
		if e.is_boss: e.to_x=clampf(r.p.x,ARENA.x,ARENA.y)
	elif not fish and absf(dx)>reach*.75 and (e.is_boss or absf(dx)<310):
		var next:float=e.x+e.facing*dt*(150 if e.is_boss else 84)
		if floor_at(next)==BANK: e.x=next
