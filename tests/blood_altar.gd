extends SceneTree
const Altar=preload("res://game/blood_altar.gd")
const Run=preload("res://game/run_model.gd")
const World=preload("res://game/world.gd")
const Arena=preload("res://game/arena.tscn")
var checks:=0
var failures:=0
var context:=""
var mirrors:Array[int]=[-1,-1]
var absent_seed:=-1

func _initialize()->void: call_deferred("probe")
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=22: push_error("%s — %s"%[context,what])

func layouts()->void:
	var w:=World.new()
	var count:=0
	var fallen:=0
	for seed in 512:
		context="seed %d"%seed
		w.generate(seed)
		var stage_before:=w._stages.duplicate(true)
		var placement:=Altar.layout_for(w)
		var stage:Dictionary=w._stages[3]
		ck(w._stages==stage_before,"layout read must not change any original stage, loot, geometry or encounter")
		ck(Altar.layout_for(w)==placement,"seed is reproducible")
		var room:Dictionary=stage.chunks[2]
		if room.id==Altar.ROOM: fallen+=1
		if placement.is_empty():
			if room.id!=Altar.ROOM and absent_seed<0: absent_seed=seed
			continue
		count+=1
		ck(room.id==Altar.ROOM,"only the original fallen gate site")
		if mirrors[int(room.mirrored)]<0: mirrors[int(room.mirrored)]=seed
		var p:Vector2=placement.foot
		var local_x:float=room.origin+World.MODULE_WIDTH-p.x if room.mirrored else p.x-room.origin
		ck(local_x in Altar.LOCATIONS,"original room mirror preserves site cursor")
		ck(p.y==w.floor_y_at(3,p.x),"foot on real terrain")
		var bounds:=Rect2(p-Vector2(39.0,76.0),Vector2(78.0,76.0))
		var lane:=Rect2(p-Vector2(52.0,Run.PLAYER_HEIGHT),Vector2(104.0,Run.PLAYER_HEIGHT))
		for solid:Rect2 in w.rocks(3)+w.scaffolds(3)+w.ladders(3):
			ck(not solid.intersects(bounds) and not solid.intersects(lane),"no visual, walk, or ladder obstruction")
		for prop:Dictionary in w.props(3):
			ck(not bounds.intersects(Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)),"separate from original art")
		for spawn:Array in w.enemies(3):
			ck(absf(float(spawn[1])-p.x)>=55.0,"not on an enemy spawn")
			if int(spawn[0])==World.NIGHT_BOSS_SPECIES: ck(absf(float(spawn[1])-p.x)>=512,"not in boss yard")
		for obj:Dictionary in w.loot_props(3):
			ck(absf(float(obj.foot.x)-p.x)>Altar.REACH+World.LootProps.OPEN_REACH or absf(float(obj.foot.y)-p.y)>World.LootProps.OPEN_HEIGHT+Altar.LEVEL,"existing action and loot keep independent reach")
		ck(w.gate_x(3)-p.x>=512,"no portal interaction overlap")
	context="seed coverage"
	ck(mirrors.min()>=0 and count>=48 and count<=fallen and absent_seed>=0,"enough seeds and both mirrors")
	print("Night altar: %d/512 seeds (%d fallen gates), examples %s."%[count,fallen,mirrors])

func tap(a,button:String)->void:
	var point:Vector2=a.hud_action_rect(button).get_center()
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=12
		event.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
		event.pressed=down
		root.push_input(event,false)

func key_f(a)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_F
	event.keycode=KEY_F
	event.pressed=true
	a._input(event)

func pos(m,p:Vector2)->void:
	m.p=p;m.grounded=true;m.climbing=false;m.dropping_through=false;m.v=Vector2.ZERO

func walk(m,x:float)->bool:
	var direction:=signf(x-m.p.x)
	for _k in 150:
		if direction*(x-m.p.x)<=0.01: return true
		m.advance(1.0/60.0,direction,false)
	return false

func in_night(a,hero:int,seed:int):
	a.model.start(hero,seed)
	a.overlay=""
	var m=a.model
	ck(m.optional_blood_altar().is_empty(),"absent outside Night Plain")
	m.stage=3;m.enter_stage()
	ck(m.foes.back().style=="night_butcher","the existing night boss remains sole stage requirement")
	return m

func room_target(m,result:Dictionary,direction:=1)->Dictionary:
	# Use production foe metadata, then keep one stationary huge-health
	# target in melee/projectile range for actual attack and ability inputs.
	var e:Dictionary=result.duplicate(true)
	e.x=m.p.x+58.0*direction
	e.y=m.p.y
	e.low=e.x-1.0;e.high=e.x+1.0
	e.hp=100000.0;e.max_hp=e.hp
	e.hover=0.0;e.is_boss=false;e.style="idle"
	e.elite="";e.elite_add=false;e.dormant=true
	e.speed=0.0;e.nominal_speed=0.0;e.base_speed=0.0
	e.attack_cd=999.0
	e.cooldown=999.0
	m.foes.assign([e])
	return e

func attack_damage(m,result:Dictionary,skill:bool,direction:int)->float:
	var e:=room_target(m,result,direction)
	var original:float=e.hp
	m.face=direction
	m.hit_cd=0.0
	m.cooldowns.fill(0.0)
	m.mana=m.max_mana
	m.butcher.reset()
	m.arrows.clear()
	m.bolts.clear()
	m.marks.clear()
	m.archer_plant=0.0
	m.archer_release=0.0
	if skill: m.ability(1)
	else: m.attack()
	for i in 45: m.advance(1.0/60.0,0.0,false)
	return original-float(e.hp)

func live(a,hero:int,mirror:int)->void:
	context="hero %d mirror %d"%[hero,mirror]
	var m=in_night(a,hero,mirrors[mirror])
	var original_foe:Dictionary=m.foes[0].duplicate(true)
	m.foes.clear()
	var s:Dictionary=m.optional_blood_altar()
	var foot:Vector2=s.foot
	ck(s.phase=="idle" and s.age==-1.0 and s.left==0.0 and not s.near and not s.can_use,"unused altar snapshot")
	ck(s.duration==25.0 and s.bonus==.15 and s.cost==ceili(float(m.max_hp)*.10),"UI numbers agree with runtime")
	s.foot=Vector2.ZERO
	ck(m.optional_blood_altar().foot==foot,"snapshot reassignment doesn't mutate altar")
	pos(m,foot-Vector2(89,0))
	ck(m.world_action()!="blood_altar" and not m.interact_world(),"cannot activate from out of reach")
	ck(walk(m,foot.x+5.0) and m.optional_blood_altar().can_use,"actual movement reaches the site on land")
	var full:float=m.max_hp
	m.max_hp=full+1.0
	var cost:int=ceili((full+1.0)*.10)
	pos(m,foot)
	m.hp=cost
	ck(m.optional_blood_altar().cost==cost and m.optional_blood_altar().near and not m.optional_blood_altar().can_use,"current max HP rounds up, unpayable at exact boundary")
	key_f(a);tap(a,"loot")
	ck(m.hp==cost and m.optional_blood_altar().phase=="idle","cannot pay with exact HP even through controls")
	m.hp=cost+1.0
	m.grounded=false
	ck(not m.interact_world(),"airborne hero cannot pay")
	pos(m,foot)
	m.night_stun_left=.3
	ck(not m.interact_world(),"stunned hero cannot pay")
	m.night_stun_left=0.0
	# Compare the real normal/ability paths to the same hero/stat/RNG while
	# inactive. Reset pose and RNG between applications, not damage logic.
	var seed_state:int=m.rng.state
	m.hp=m.max_hp
	var fight:=Vector2(m.gate_x()-250.0,World.FLOOR)
	pos(m,fight)
	var plain:=attack_damage(m,original_foe,false,1)
	pos(m,fight);m.rng.state=seed_state
	var special:=attack_damage(m,original_foe,true,1)
	m.foes.clear()
	pos(m,foot);m.rng.state=seed_state
	m.hp=cost+1.0
	m.immunity=.12;m.slow=.24;m.guard_left=1.0;m.guard_scale=.4
	var before:Array=[m.shop.gold,m.xp,m.mana,m.rng.state,m.elapsed]
	ck(m.world_action()=="blood_altar","existing context action available")
	if mirror==0: key_f(a)
	else: tap(a,"loot")
	var active:Dictionary=m.optional_blood_altar()
	ck(m.hp==1.0 and active.phase=="active" and active.left==25.0 and active.age==0.0,"one activation spends cost, can leave one HP")
	ck(m.immunity==.12 and m.slow==.24 and m.guard_left==1.0,"no temporary effects applied or cleared by the price")
	ck([m.shop.gold,m.xp,m.mana,m.rng.state,m.elapsed]==before,"no economy, RNG or clock mutation")
	m.hp=m.max_hp
	ck(not m.interact_world() and m.world_action()!="blood_altar" and m.hp==m.max_hp,"repeated attempt never charges")
	a.open_overlay("pause")
	for k in 70: a._physics_process(1.0/60.0)
	ck(m.optional_blood_altar()==active,"the actual pause freezes the buff")
	a.overlay=""
	# No active slow/damage protection can influence outgoing damage; life
	# modifiers and passive bonus sources are independently excluded below.
	m.slow=0.0
	pos(m,fight);m.rng.state=seed_state
	ck(plain>0 and absf(attack_damage(m,original_foe,false,1)-plain*1.15)<.02,"real basic damage gets exactly +15%")
	pos(m,fight);m.rng.state=seed_state
	ck(special>0 and absf(attack_damage(m,original_foe,true,1)-special*1.15)<.02,"real skill damage gets exactly +15%")
	for source in ["","attack","blood_mark","frost","volley","butcher_hook","butcher_cleave","loot_blast","passive_bleed","passive_mark_burst","future_hazard"]:
		var e:=room_target(m,original_foe)
		var old_hp:float=e.hp
		m.harm(e,100.0,true,source)
		ck(absf((old_hp-e.hp)-(115.0 if source in Altar.DIRECT else 100.0))<.01,"precise source allowlist: "+source)
	var left:float=m.optional_blood_altar().left
	m.stage=2;m.enter_stage()
	ck(m.optional_blood_altar().is_empty() and m._blood_altar.damage_scale(2,m.elapsed,"attack")==1.0,"never buffs another level")
	m.stage=3;m.enter_stage();m.foes.clear()
	pos(m,foot)
	ck(m.optional_blood_altar().left==left and not m.interact_world(),"technical reentry neither resets nor repays altar")
	m.advance(left-.01,0,false)
	ck(m.optional_blood_altar().phase=="active" and m._blood_altar.damage_scale(3,m.elapsed,"attack")==1.15,"stays active just before expiry")
	m.advance(.02,0,false)
	ck(m.optional_blood_altar().phase=="spent" and m._blood_altar.damage_scale(3,m.elapsed,"attack")==1.0,"expires on combat clock")
	ck(not m.interact_world(),"spent altar can't be topped up")
	in_night(a,hero,mirrors[mirror])
	pos(m,foot)
	ck(m.optional_blood_altar().phase=="idle" and m.optional_blood_altar().can_use,"fresh run permits trade again")

func probe()->void:
	layouts()
	if mirrors.min()<0: quit(1);return
	var a=Arena.instantiate();root.add_child(a)
	a.set_physics_process(false);a.set_process(false)
	a.soundscape.set_muted(true) # Audio playback is tested separately; avoid pending dummy mixer voices.
	var absent=in_night(a,0,absent_seed)
	ck(absent.optional_blood_altar().is_empty(),"different room has no event")
	for mirror in 2:
		for hero in 3: live(a,hero,mirror)
	a.queue_free()
	await process_frame
	await process_frame
	print("Optional altar: %d checks, %d failures."%[checks,failures])
	quit(1 if failures else 0)
