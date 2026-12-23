extends SceneTree

const Run:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Ink:=preload("res://game/loot_ink.gd")
const DT:=1.0/60.0
var checks:=0
var issues: Array[String]=[]

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		if issues.size()<12: push_error(label)
		issues.append(label)

func _initialize() -> void: call_deferred("verify")

func find(r,kind:String) -> Dictionary:
	for o: Dictionary in r.loot.objects:
		if o.kind==kind: return o
	return {}

func seat(r,p:Vector2) -> void:
	r.p=p;r.v=Vector2.ZERO;r.grounded=true;r.climbing=false;r.face=1

func model(hero:int=0) -> RefCounted:
	var r:=Run.new();r.start(hero,73);r.foes.clear()
	return r

func placement() -> void:
	var w:=Run.World.new()
	var varied:Dictionary={}
	for seed_value in range(128):
		w.generate(seed_value)
		var all:Array=[]
		for stage in range(4):
			var types:=[]
			var existing:Array[Dictionary]=[]
			var ops:=w.loot_props(stage)
			for obj in ops:
				var p:Vector2=obj.foot
				types.append(obj.kind)
				check(obj.state=="ready" and p.x>320 and p.x < w.gate_x(stage)-170.0,"objective paths get only ready, bounded scenery")
				if stage==3 and obj.kind==Loot.CHEST:
					var box: Rect2=Run.World.NightRoute.PIERS[1]
					check(p==Vector2(box.get_center().x,box.position.y) and obj.tier==2,"epic chest is seated on upper route")
				elif obj.get("site","")==Run.World.CaravanLoft.ID:
					var atop:=false
					for d:Rect2 in w.scaffolds(stage):
						if d.has_point(p+Vector2.DOWN): atop=true;break
					check(stage==3 and obj.kind==Loot.BARREL and obj.gold==0 and atop,"the caravan loft reuses a zero-gold barrel and seats the pair on a real deck")
				elif obj.has("cache"):
					var supported:=false
					for deck:Rect2 in w.scaffolds(stage):
						if deck.has_point(p+Vector2.DOWN): supported=true;break
					check(stage==1 and obj.tier==0 and supported and Loot.locked(obj),"mine cache reuses the ordinary chest, seated on its platform")
				else:
					check(is_equal_approx(p.y,w.floor_y_at(stage,p.x)),"object rests on actual floor")
					if obj.kind==Loot.CHEST: check(obj.tier==(1 if stage==2 else 0),"chest tier tied to region")
					var size:Vector2=Loot.SIZES[obj.kind]
					var body:=Rect2(p-Vector2(size.x/2,size.y),size)
					for bounds: Rect2 in w.rocks(stage)+w.scaffolds(stage)+w.ladders(stage):
						check(not body.intersects(bounds),"loot cannot intersect platform or climb route")
				for other in existing:
					var before:Vector2=other.foot
					if obj.get("site","")==Run.World.CaravanLoft.ID and other.get("site","")==Run.World.CaravanLoft.ID:
						check(before.distance_to(p)>Loot.SIZES[Loot.BARREL].x and before.distance_to(p)<=Loot.BLAST,"only the two authored barrels can be closer than standard spacing")
					else: check(absf(before.x-p.x)>=Loot.GEOMETRY_REACH or absf(before.y-p.y)>65.0,"placed items do not overlap one another")
				existing.append(obj)
			var pair:bool=stage==3 and ops.size()==4 and ops[-1].get("site","")==Run.World.CaravanLoft.ID
			check(types.size()==(4 if pair else 3) and types.count(Loot.CHEST)==1 and types.count(Loot.CRATE)==1 and types.count(Loot.BARREL)==(2 if pair else 1),"all three types in each stage, seed %d stage %d"%[seed_value,stage])
			all.append(ops.duplicate(true))
		varied[var_to_str(all)]=true
		w.generate(seed_value)
		for stage in range(4): check(w.loot_props(stage)==all[stage],"loot seed repeatable")
	check(varied.size()>110,"position/reward choices actually vary by seed")

func attacks() -> void:
	for hero in range(3):
		var r:=model(hero)
		var box:=find(r,Loot.CRATE)
		var gold: int=r.shop.gold
		check(not box.is_empty(),"breakable box exists")
		if box.is_empty(): continue
		seat(r,box.foot-Vector2(62,0))
		r.attack()
		for _i in range(34): r.advance(DT,0.0,false)
		check(box.state=="spent" and r.shop.gold==gold+box.gold,"hero %d breaks crate and pays once through its own real attack"%hero)
		for _i in range(75): r.advance(DT,0.0,true)
		check(r.shop.gold==gold+box.gold and r.kills==0 and r.xp==0,"once only; scenery is not a character kill")
		var blast:=find(r,Loot.BARREL)
		seat(r,blast.foot-Vector2(62,0))
		for _i in range(100):
			r.advance(DT,0.0,true)
			if blast.state=="live": break
		check(blast.state=="live" and blast.fuse>.75,"hero %d can arm barrel but not skip warning"%hero)
		for _i in range(20): r.advance(DT,0.0,false)
		check(blast.state=="live" and is_equal_approx(r.hp,r.max_hp),"no damage while fuse remains")
		if hero==0: seat(r,blast.foot-Vector2(155,0))
		for _i in range(38): r.advance(DT,0.0,false)
		check(blast.state=="spent" and (r.hp==r.max_hp if hero==0 else r.hp<r.max_hp-35.0),"fuse ends and blast can be avoided")
		var after:float=r.hp
		for _i in range(60): r.advance(DT,0.0,true)
		check(r.hp>=after and r.shop.gold==gold+box.gold,"spent barrel neither repeats nor gives an implicit second reward")

func occlusion_and_boss() -> void:
	var r:=model()
	var crate:=find(r,Loot.CRATE)
	var barrel:=find(r,Loot.BARREL)
	# Model's current solid snapshot handles projectile/line checks, just
	# like a normal platform between the attacker and the destructible.
	var p:=Loot.middle(crate)
	var start:=p-Vector2(90,0)
	var finish:=p+Vector2(30,0)
	r.combat_solids.append(Rect2(p-Vector2(51,26),Vector2(12,53)))
	check(not r.loot.arrow(r,start,finish,r.segment_limit(start,finish)),"regular arrow does not go through a wall to a crate")
	r.loot.melee(r,start,1,25,108,76)
	check(crate.state=="ready","melee does not go through a wall to a crate")
	r=Run.new();r.start(0,73)
	var foe:Dictionary=r.foes.front()
	barrel=find(r,Loot.BARREL)
	foe.x=barrel.foot.x+27;foe.y=barrel.foot.y
	r.foes.assign([foe])
	var center:=Loot.middle(barrel)
	seat(r,barrel.foot-Vector2(60,0));r.attack()
	check(barrel.state=="live","arm test barrel")
	var hp:float=foe.hp
	foe.is_boss=true
	r.loot.tick(r,1.0)
	check(foe.hp==hp,"blast cannot damage a boss")
	foe.is_boss=false
	barrel.state="live";barrel.fuse=.01
	r.loot.tick(r,1.0)
	check(foe.hp<hp,"ordinary foes can be hit by blast")
	check(r.segment_limit(center,Loot.middle(barrel))==1.0,"barrel debris adds no blocking solid")

func finger(v,rect:Rect2,on:bool) -> void:
	var ev:=InputEventScreenTouch.new();ev.index=0;ev.pressed=on
	ev.position=v.get_global_transform_with_canvas()*rect.get_center()
	v._input(ev)

func tap(v,rect:Rect2) -> void:
	finger(v,rect,true);finger(v,rect,false)

func verify() -> void:
	placement();attacks();occlusion_and_boss()
	var area=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(area);area.set_process(false);area.set_physics_process(false);area.soundscape.set_muted(true)
	tap(area,area.home_art.action_rect(0));tap(area,area.HERO_PICK[0]);tap(area,area.SHOP_START)
	var r=area.model
	check(r.state=="combat" and r.stage==0,"real menu starts regular game")
	var chest:=find(r,Loot.CHEST)
	if not chest.is_empty():
		var initial:int=r.shop.gold
		var hr:Rect2=area.hud_action_rect("loot")
		seat(r,chest.foot-Vector2(145,0));tap(area,hr)
		check(r.shop.gold==initial and chest.state=="ready","out-of-range tap cannot open chest")
		seat(r,chest.foot-Vector2(25,0))
		area.cam=clampf(float(r.p.x)-370.0,0,r.width()-960.0); area.queue_redraw()
		await process_frame;await process_frame
		check(area.at(hr.get_center())=="loot","real HUD button shown by available chest")
		tap(area,hr);tap(area,hr)
		check(r.shop.gold==initial+chest.gold and chest.state=="open" and area.at(hr.get_center())!="loot","real taps open once and remove button")
		r.enter_stage()
		check(find(r,Loot.CHEST).state=="open" and r.shop.gold==initial+chest.gold,"re-entering same stage cannot reissue loot")
		area.queue_redraw();await process_frame;await process_frame
		r.start(0,r.world.run_seed)
		check(find(r,Loot.CHEST).state=="ready","new run starts with unused loot")
	area.queue_free();await process_frame
	print("Optional chests, crates and barrels: %d checks, %d failures"%[checks,issues.size()])
	quit(0 if issues.is_empty() else 1)
