extends RefCounted
const AllyTargets=preload("res://game/human_ally_enemy.gd")
const Water=preload("res://game/swamp/swamp_water.gd")
const Spawn=preload("res://game/foe_spawn.gd")
const LENGTH:=4060.0
const BANK:=407.0
const ARENA:=Vector2(2050,2990)
const BED:=459.0
const LAYOUT_REVISION:=3
const ARENA_WATER:=Rect2(2030,418,980,100)
const ORIGINAL_POOLS:=[420,1240,3120]
var story
var token:int
var water:=Water.new()
var decks:Array[Rect2]=[]
var age:=0.0
enum Cutscene { NONE, DEAD_END, SEEKER, DUO }
var scene:=0.0
var scene_duration:=0.0
var cutscene:=Cutscene.NONE
var lines:Array=[]
var line_index:=0
const DIALOGUE={
	Cutscene.DEAD_END:[["hero","Дальше прохода нет."],["hero","Вода прибывает. Надо вернуться к мостам."]],
	Cutscene.SEEKER:[["seeker","Ты дошёл до края. Здесь всё возвращается."],["hero","Я уже победил тебя в шахте."],["seeker","В шахте ты оставил моё тело. Болото дало мне другое."]],
	Cutscene.DUO:[["butcher","Хорошо, что ты остался. Я только разогрелся."],["drow","Вытесни его с настила. В воде я его достану."],["hero","Придётся пройти через вас обоих."]],
}

func dialogue_ready()->bool:
	return scene>0 and scene<=.001 and line_index<lines.size()

func advance_dialogue()->void:
	if dialogue_ready(): line_index+=1
var shake:=0.0
var aftermath:Array[Dictionary]=[]
var eruptions:Array[Dictionary]=[]
var sink:=0.0
var caption:=""
var until:=0.0
var done:=false
var _sink_from:=Vector2.ZERO
var _sink_to:=Vector2.ZERO

func say(line:String,seconds:float)->void:
	caption=line
	until=age+seconds

# Canonical layout for both the live chapter and record compatibility. The
# original three pools retain their exact RNG sequence; the arena is additional.
static func geometry(seed:int)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed,"marsh"])
	var pools:Array[Rect2]=[]
	var islands:Array[Rect2]=[]
	var platforms:Array[Rect2]=[]
	for x in ORIGINAL_POOLS:
		pools.append(Rect2(x,418,546,100))
		for j in 3:
			islands.append(Rect2(x+42+174*j,380+rng.randi_range(-12,10),110,15))
		var y:=rng.randi_range(305,325)
		match posmod(seed+pools.size(),3):
			0: platforms.append(Rect2(x+133,y,263,18))
			1:
				platforms.append(Rect2(x+90,326,154,18))
				platforms.append(Rect2(x+310,292,154,18))
			2:
				platforms.append(Rect2(x+24,340,100,18))
				platforms.append(Rect2(x+200,274,144,18))
				platforms.append(Rect2(x+405,340,108,18))
	pools.append(ARENA_WATER)
	pools.sort_custom(func(a:Rect2,b:Rect2)->bool: return a.position.x<b.position.x)
	# The whole fight is over water. Even the slowest form can reach the
	# next island, and the bed is shallow enough to jump out without gear.
	for j in 6:
		islands.append(Rect2(2044+160*j,381+rng.randi_range(-3,4),112,15))
	# Two small fixed refuges, not a continuous bridge across the arena.
	platforms.append(Rect2(2302,353,102,18))
	platforms.append(Rect2(2622,353,102,18))
	return {"revision":LAYOUT_REVISION,"width":LENGTH,"bank":BANK,"bed":BED,"arena":ARENA,
		"pools":pools,"islands":islands,"decks":platforms}

func floor_at(x:float)->float:
	for pool in water.pools:
		if x>pool.position.x and x<pool.end.x: return BED
	return BANK

func solids()->Array[Rect2]:
	var result:Array[Rect2]=decks.duplicate()
	for i in water.islands.size():
		if water.solid(i): result.append(water.deck(i))
	return result

func surface_at(x:float,target_y:float)->float:
	var best:=floor_at(x)
	for rect in solids():
		if x>=rect.position.x and x<=rect.end.x and absf(rect.position.y-target_y)<absf(best-target_y):
			best=rect.position.y
	return best

# Preserve actual line-of-sight in the chapter's shallow pools; the former
# Night terrain must never invisibly block arrows/melee here.
func terrain_segment_limit(a:Vector2,b:Vector2)->float:
	if a.y>floor_at(a.x)+.06: return 0.0
	var length:=a.distance_to(b)
	if length<.001: return 1.0
	var cursor:=0.0
	var edges:Array[Vector2]=[]
	edges.append(Vector2(cursor,BANK))
	for pool in water.pools:
		edges.append(Vector2(pool.position.x,BANK))
		edges.append(Vector2(pool.position.x,BED))
		edges.append(Vector2(pool.end.x,BED))
		edges.append(Vector2(pool.end.x,BANK))
	edges.append(Vector2(LENGTH,BANK))
	var result:=1.0
	for i in range(1,edges.size()):
		var point=Geometry2D.segment_intersects_segment(a,b,edges[i-1],edges[i])
		if point!=null: result=minf(result,a.distance_to(point)/length)
	return result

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
	# The Night boss can die while his chain is still latched. That
	# latch/projectile belongs to the old arena and must not lock this one.
	r._interrupt_for_night_stun()
	r.night_hook_latched=false
	r.climbing=false
	r.dropping_through=false
	r.ascent_rail=Rect2()
	r.p=Vector2(108,BANK)
	r.v=Vector2.ZERO
	r.grounded=true
	r.hp=minf(r.max_hp,r.hp+r.max_hp*.35)
	r.immunity=1.5
	r.night_stun_left=0
	r.combat_solids=[]
	r.route_edges.clear()
	var layout:=geometry(r.world.run_seed)
	decks.assign(layout.decks)
	water.configure(layout.pools,layout.islands)
	r.hall.enter(r)
	var sites:=[Vector2(1164,BANK),Vector2(1856,BANK)]
	var side:=hash([r.world.run_seed,"marsh-bank"])%2
	r.hall.door=sites[side]
	r.encounter.foot=sites[1-side]
	var events:=[r.Encounter.Kind.CHESTS,r.Encounter.Kind.FORGE,r.Encounter.Kind.VAULT]
	if r.tools.held=="": events.pop_back()
	r.encounter.kind=events[hash([r.world.run_seed,"marsh-event"])%events.size()]
	r.encounter.marsh=true
	r.combat_solids=solids()
	var templates:Array[Dictionary]=[]
	Spawn.populate(r.world,0,templates)
	# Keep the original three fish/four boars and rewards. The boar that
	# used to stand in the dry arena now patrols the bank immediately beyond.
	for x in [630,1090,1520,1910,3052,3350,3810]:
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

func camera_target(r) -> float:
	var hero_x:float=r.p.x
	if scene>0:
		# Frame the entire entrance while the controls are hidden.
		var left:=hero_x
		var right:=hero_x
		for e in r.foes:
			if not e.is_boss or e.hp<=0: continue
			left=minf(left,e.x)
			right=maxf(right,e.x)
		return (left+right)*.5-480.0
	if story.phase in [story.Phase.SEEKER,story.Phase.DUO]:
		var nearest:=INF
		var focus:=hero_x
		for e in r.foes:
			if not e.is_boss or e.hp<=0: continue
			var distance:=absf(e.x-hero_x)
			if distance<nearest:
				nearest=distance
				focus=e.x
		# Favour the player if the bosses spread out during the fight.
		return hero_x+clampf((focus-hero_x)*.40,-125.0,125.0)-480.0
	return hero_x-410.0

func move(r,dt:float,axis:float)->void:
	var rider:=water.support_at(r.p,11) if r.grounded else -1
	var bodies:Array[Rect2]=[Rect2(r.p-Vector2(12,65),Vector2(24,65))]
	for foe in r.foes:
		if foe.hp>0: bodies.append(Rect2(Vector2(foe.x-16,foe.y-45),Vector2(32,45)))
	r.p.y+=water.advance(dt,rider,bodies)
	r.combat_solids=solids()
	var start:Vector2=r.p
	if absf(axis)>.05 and not r.gear_dash.active(): r.face=int(signf(axis))
	var dx:float=axis*r.player_run_speed()*dt
	var arena:bool=story.phase in [story.Phase.SEEKER,story.Phase.DUO_PENDING,story.Phase.DUO]
	var was_pulling:bool=r.tools.active()
	if was_pulling:
		r.tools.pull(r,dt)
		dx=r.v.x*dt
	var dash:float=r.gear_dash.request_dx(dt)
	if dash!=0:
		r.dash_contact_frame=true
		dx=dash
	r.p.x=clampf(r.p.x+dx,ARENA.x if arena else 24,ARENA.y if arena else LENGTH-24)
	if not was_pulling: r.v.y+=930*dt
	r.p.y+=r.v.y*dt
	var floor_y:=floor_at(r.p.x)
	if start.y> BANK+2 and floor_y==BANK and start.y>=floor_at(start.x)-2:
		r.p.x=start.x
		floor_y=floor_at(start.x)
	r.v.x=(r.p.x-start.x)/maxf(dt,.001)
	if r.v.y>=0:
		for deck in decks:
			if start.y<=deck.position.y and r.p.x>=deck.position.x and r.p.x<=deck.end.x: floor_y=minf(floor_y,deck.position.y)
		floor_y=water.landing(start,r.p,11,floor_y,rider)
	r.grounded=r.p.y>=floor_y
	if r.grounded:
		r.p.y=floor_y
		r.v.y=0
		r.dropping_through=false
	if was_pulling and not r.tools.active(): r.v.y=0.0
	if dash!=0: r.finish_gear_dash_step(start,dash)
	if start.y<418 and r.p.y>=418: r.effects.append({"kind":"creep_spit_splash","pos":r.p,"life":.30,"amount":0})
	water.apply_to_run(r,dt)

func begin_scene(r,kind:Cutscene,duration:float,line:String)->void:
	cutscene=kind
	scene_duration=duration
	scene=duration
	lines=DIALOGUE.get(kind,[])
	line_index=0
	r.v=Vector2.ZERO
	r._interrupt_for_night_stun()
	r.tools.stop()
	r.bolts.clear()
	r.arrows.clear()
	r.effects.clear()
	say(line,duration+.25)

func impact(at:Vector2,radius:float)->void:
	aftermath.append({"at":at,"radius":radius,"life":.58})
	shake=.19

static func arrow_angles(e:Dictionary)->Array:
	return [0.0] if e.get("precise",false) else [-.21,0.0,.21]

func tick(r,dt:float)->void:
	age+=dt
	shake=maxf(0,shake-dt)
	for i in range(aftermath.size()-1,-1,-1):
		aftermath[i].life-=dt
		if aftermath[i].life<=0: aftermath.remove_at(i)
	if scene>0:
		if dialogue_ready(): return
		var limit:=.001 if line_index<lines.size() else 0.0
		scene=maxf(limit,scene-dt)
		if cutscene==Cutscene.DUO:
			for e in r.foes:
				if not e.falling: continue
				r.foe_air(e,e.x,dt,false)
				if not e.falling: impact(Vector2(e.x,e.y),122.0)
		if scene<=0:
			if cutscene==Cutscene.DEAD_END: story.finish_dialogue(token)
			if cutscene==Cutscene.DUO:
				for e in r.foes:
					if e.style=="drow": e.aim_point=r.p-Vector2(0,32)
			cutscene=Cutscene.NONE
		return
	match story.phase:
		story.Phase.OUTBOUND:
			if r.p.x>LENGTH-120:
				story.reach_dead_end(token)
				begin_scene(r,Cutscene.DEAD_END,2.2,story.DEAD_END_TEXT)
		story.Phase.TURNAROUND:
			if r.v.x<0:
				story.start_return(token,water)
				say("Вода прибывает  ·  Возвращайся",2.5)
		story.Phase.BACKTRACK:
			if r.p.x<ARENA.y-40:
				r.foes.clear()
				r.bolts.clear()
				r.butcher.reset()
				if story.meet_seeker(token,Vector2(2256,surface_at(2256,BANK-35)),ARENA):
					mutant(r.foes.back())
					begin_scene(r,Cutscene.SEEKER,1.18,"Мутант-Сикер выбирается из воды")
					impact(Vector2(2256,ARENA_WATER.position.y),86.0)
		story.Phase.DUO_PENDING:
			var b_x:=clampf(r.p.x,ARENA.x+20,ARENA.y-20)
			var d_x:=clampf(b_x+(320 if b_x<ARENA.x+(ARENA.y-ARENA.x)*.5 else -320),ARENA.x+35,ARENA.y-35)
			if story.spawn_duo(token,Vector2(b_x,surface_at(b_x,r.p.y)),360,Vector2(d_x,surface_at(d_x,r.p.y)),ARENA):
				for e in r.foes: mutant(e)
				begin_scene(r,Cutscene.DUO,1.10,"Мутанты  ·  Мясник и Дровка")
		story.Phase.SINKING:
			r.bolts.clear()
			if sink<=0:
				r.arrows.clear()
				r.effects.clear()
				_sink_from=r.p
				_sink_to=Vector2(_open_water_lane(r.p.x),maxf(r.p.y+16,ARENA_WATER.position.y+52))
				r._interrupt_for_night_stun()
				r.tools.stop()
				r.butcher.reset()
				r.v=Vector2.ZERO
				r.grounded=false
			sink+=dt
			if sink-dt<.42 and sink>=.42: impact(_sink_to-Vector2(0,52),96)
			# Drag the actual world-space actor into an open stretch of the
			# pool, then below its surface. No further combat or water damage
			# is applied during the cliffhanger.
			r.p.x=lerpf(_sink_from.x,_sink_to.x,smoothstep(0,.52,sink))
			r.p.y=lerpf(_sink_from.y,_sink_to.y,smoothstep(.35,1.30,sink))
			if sink>=2.4: done=story.finish_sink(token)

func _open_water_lane(x:float)->float:
	var lane:=ARENA.x
	var closest:=INF
	for column in range(ceili(ARENA.x),floori(ARENA.y)+1,4):
		var blocked:=false
		for rect in decks+water.islands:
			if column+19>rect.position.x and column-19<rect.end.x:
				blocked=true
				break
		if not blocked and absf(x-column)<closest:
			lane=float(column)
			closest=absf(x-column)
	return lane

func mutant(e:Dictionary)->void:
	e.style=String(e.swamp_mutant)
	# The opening shot has a visible tell from the moment the duo
	# appears. Cap that first windup so even Easy's longer preparation
	# releases it before the falling Butcher lands on a high platform.
	if e.style=="drow":
		e.windup=minf(float(e.windup),.48)
		e.wind=e.windup
	else:
		e.wind=0
		e.cooldown=1
	e.hover=0
	e.alert=true
	e.peaceful=false
	if e.style!="seeker":
		e.hp=roundf(e.hp*.65)
		e.max_hp=e.hp

func tick_eruptions(r,dt:float)->void:
	for i in range(eruptions.size()-1,-1,-1):
		var burst:=eruptions[i]
		var source:Dictionary=burst.source
		if source.hp<=0 or locked():
			eruptions.remove_at(i)
			continue
		burst.left-=dt
		if burst.left>0: continue
		eruptions.remove_at(i)
		var area:Rect2=burst.area
		impact(Vector2(area.get_center().x,area.end.y-10),area.size.x*.5)
		if area.has_point(r.p): r.take_hit(source)

func enemy(r,e:Dictionary,dt:float)->void:
	e.flash=maxf(0,e.flash-dt)
	if e.falling:
		r.foe_air(e,e.x,dt,false)
		return
	if e.get("stun",0)>0:
		e.stun-=dt
		e.wind=0
		return
	if not AllyTargets.choose(r,e):
		e.wind=0.0
		e.surge=0.0
		e.cooldown=maxf(e.cooldown,e.recovery)
		if e.style=="marsh_fish" and e.y<floor_at(e.x):
			e.falling=true
			e.motion_vy=0.0
			e.drop_y=NAN
		e.erase(AllyTargets.KEY)
		return
	var focus:=AllyTargets.feet(r,e)
	var target:=AllyTargets.point(r,e)
	var dx:float=focus.x-e.x
	var fish:bool=e.style=="marsh_fish"
	var archer:bool=e.style=="drow"
	if e.is_boss:
		# Mutants can emerge onto a nearby island or dive into the shallow
		# bed; their feet never hang on the old arena's nonexistent bank.
		# Use their committed aim height during the cast/surge.
		var desired:float=r.p.y if e.wind<=0 and e.get("surge",0)<=0 else float(e.aim_point.y)+32
		e.y=move_toward(float(e.y),surface_at(e.x,desired),220.0*dt)
		e.y=minf(float(e.y),floor_at(e.x))
	var reach:=495.0 if archer else (145.0 if fish else (285.0 if e.is_boss else 145.0))
	if e.get("surge",0)>0:
		var old_center:Vector2=r.foe_center(e)
		var old_feet:=Vector2(e.x,e.y)
		e.surge=maxf(0,e.surge-dt)
		var t:float=1-e.surge/.43
		e.x=lerpf(e.from_x,e.to_x,t)
		if fish: e.y=459-172*sin(PI*t)
		if e.is_boss: e.y=minf(float(e.y),floor_at(e.x))
		var contact:Vector2=r.foe_center(e)
		if AllyTargets.id(e)>0:
			if not r.clear_line(old_center,contact):
				e.x=old_feet.x
				e.y=old_feet.y
				e.surge=0.0
				if fish and e.y<floor_at(e.x):
					e.falling=true
					e.motion_vy=0.0
					e.drop_y=NAN
				return
		if old_center.distance_squared_to(contact)>.00001:
			contact=Geometry2D.get_closest_point_to_segment(target,old_center,contact)
		if not e.spent and contact.distance_to(target)<58 and r.clear_line(contact,target):
			e.spent=true
			AllyTargets.hit(r,e,e)
		if fish and e.surge<=0: e.y=459
		if e.style=="seeker" and e.surge<=0 and e.get("return_strike",false):
			e.return_strike=false
			e.to_x=e.from_x
			e.aim_point=Vector2(e.to_x,e.y-32)
			e.facing=1 if e.to_x>e.x else -1
			e.windup=.68
			e.wind=e.windup
		return
	e.cooldown-=r.attack_clock(dt)
	if e.wind>0:
		e.wind=maxf(0,e.wind-r.attack_clock(dt))
		if e.wind>0: return
		e.cooldown=1.45 if e.is_boss else 1.8
		if e.get("slam",false):
			var point:Vector2=e.impact_at
			impact(point,112.0)
			var zone:=Rect2(point-Vector2(112,66),Vector2(224,90))
			if zone.has_point(focus) and r.clear_line(point-Vector2(0,20),target):
				AllyTargets.hit(r,e,e)
			e.slam=false
			for side in [-1,1]:
				var x:float=point.x+side*136
				if x<ARENA.x or x>ARENA.y: continue
				var y:=surface_at(x,point.y)
				eruptions.append({"area":Rect2(x-42,y-52,84,62),"left":.9,"source":e})
		elif archer or e.style=="butcher":
			var origin:Vector2=r.foe_center(e)
			for angle in (arrow_angles(e) if archer else [0.0]):
				r.bolts.append({"pos":origin,"vel":origin.direction_to(e.aim_point).rotated(angle)*(545 if e.get("precise",false) else 415),"life":1.55,"source":e,"kind":"toxic"})
		else:
			e.surge=.43
			e.from_x=e.x
			if fish: r.effects.append({"kind":"creep_spit_splash","pos":Vector2(e.x,418),"life":.30,"amount":0})
			e.spent=false
		return
	if e.rooted>0: return
	e.facing=1 if dx>0 else -1
	if absf(dx)<=reach and e.cooldown<=0:
		if e.style=="seeker":
			e.boss_cast_count+=1
			e.return_strike=int(e.boss_cast_count)%2==0 and absf(dx)>65
		e.precise=archer and not e.get("precise",false)
		e.slam=e.style=="butcher" and absf(dx)<154
		if e.slam: e.impact_at=Vector2(e.x+e.facing*48,e.y)
		e.windup=.60 if e.style=="seeker" else (.94 if e.slam else .78)
		e.wind=e.windup
		e.aim=e.facing
		e.aim_point=r.p-Vector2(0,32) if AllyTargets.id(e)==0 else target
		e.to_x=clampf(focus.x+e.aim*24,e.home-110,e.home+110) if fish else clampf(focus.x,e.home-125,e.home+125)
		if e.is_boss: e.to_x=clampf(focus.x+e.aim*38,ARENA.x,ARENA.y)
	elif not fish and absf(dx)>reach*.75 and (e.is_boss or absf(dx)<310):
		var next:float=e.x+e.facing*dt*(150 if e.is_boss else 84)
		if e.is_boss:
			e.x=clampf(next,ARENA.x,ARENA.y)
			e.y=minf(float(e.y),floor_at(e.x))
		elif floor_at(next)==BANK:
			e.x=next
