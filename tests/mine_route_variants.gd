extends SceneTree

const Run := preload("res://game/run_model.gd")
const World := Run.World
const Variants := preload("res://game/mine_route_variants.gd")
const Ink := preload("res://game/mine_route_variants_ink.gd")
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
const DT := 1.0/60.0
const STAGE := 1
var checks := 0
var failures := 0
var context := ""

func _initialize()->void: call_deferred("verify")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=15: push_error(context+" "+what)

func px(room:Dictionary,x:float)->float:
	return room.origin+(World.MODULE_WIDTH-x if room.mirrored else x)

func seat(r,x:float,y:float)->void:
	r.p=Vector2(x,y)
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.dropping_through=false

func axis(r,x:float)->float:
	return clampf((x-r.p.x)/(r.PLAYER_SPEEDS[r.hero]*DT),-1.0,1.0)

func walk(r,x:float,y:float)->bool:
	for _i in 300:
		if absf(x-r.p.x)<.035 and r.grounded: return absf(y-r.p.y)<.06
		r.move(DT,axis(r,x),0.0)
	return false

func climb(r,x:float,bottom:float,top:float)->bool:
	if not walk(r,x,bottom): return false
	r.jump_or_climb()
	if not r.climbing: return false
	for _i in 140:
		r.move(DT,0.0,0.0)
		if r.grounded: return absf(r.p.y-top)<.06
	return false

func leap(r,x:float,y:float)->bool:
	r.jump_or_climb()
	if r.climbing: return false
	for _i in 110:
		r.move(DT,axis(r,x),0.0)
		if r.grounded: return absf(x-r.p.x)<.07 and absf(y-r.p.y)<.06
	return false

func drop(r,y:float)->bool:
	if not r.drop_one_level(): return false
	for _i in 110:
		r.move(DT,0.0,0.0)
		if r.grounded: return absf(y-r.p.y)<.06
	return false

func routes(seed_id:int,room:Dictionary)->void:
	var floor_y:=World.FLOOR
	for hero in 3:
		var r:=Run.new()
		r.start(hero,seed_id)
		r.stage=STAGE
		r.enter_stage()
		r.foes.clear() # isolate traversal from combat bodies and charge timing
		context="seed %d / %s / hero %d / mirrored %s"%[seed_id,room.id,hero,room.mirrored]
		for direction:int in [1,-1]:
			var forward:=direction==1
			var start:=px(room,16.0 if forward else 644.0)
			var finish:=px(room,644.0 if forward else 16.0)
			seat(r,start,floor_y)
			ck(walk(r,finish,floor_y),"uninterrupted lower route in either direction")
			seat(r,start,floor_y)
			if room.id==Variants.DEPOT.id:
				var entry:=px(room,130.0 if forward else 530.0)
				var ledge:=px(room,286.0 if forward else 359.0)
				var landing:=px(room,381.0 if forward else 263.0)
				var upper:=floor_y-91.0
				ck(climb(r,entry,floor_y,upper),"depot side ladder seats on catwalk")
				ck(walk(r,ledge,upper) and leap(r,landing,upper),"normal jump spans the split catwalk")
				ck(drop(r,floor_y) and walk(r,finish,floor_y),"one-way catwalk reconnects to ground")
			else:
				var first:=floor_y-(78.0 if forward else 79.0)
				var far:=floor_y-(79.0 if forward else 78.0)
				var gallery:=floor_y-159.0
				var high:=floor_y-245.0
				ck(climb(r,px(room,133.0 if forward else 527.0),floor_y,first),"adit side ladder has a stable landing")
				ck(climb(r,px(room,263.0 if forward else 415.0),first,gallery),"can cross to the middle gallery on the second ladder")
				ck(climb(r,px(room,351.0),gallery,high) and drop(r,gallery),"separate third tier has a safe descent, no dead end")
				var exit:=px(room,415.0 if forward else 263.0)
				ck(walk(r,exit,gallery) and drop(r,far) and drop(r,floor_y) and walk(r,finish,floor_y),"opposite exits reconnect to ordinary ground")

func generation()->Dictionary:
	var w:=World.new()
	var cases:={}
	for seed_id in range(256):
		w.generate(seed_id)
		context="seed "+str(seed_id)
		var rooms:=w.chunks(STAGE)
		var slot:=World.OptionalRoutes.slot(seed_id,STAGE)
		var expects_extra:=slot<0 and posmod(hash([seed_id,STAGE,"extra-route-v1"]),3)==0
		var extra_slot:=1+posmod(hash([seed_id,STAGE,"extra-route-slot-v1"]),2) if expects_extra else -1
		var selected:Dictionary=Variants.ROOMS[posmod(hash([seed_id,STAGE,"extra-route-index-v1"]),2)]
		var count:=0
		var seen_lift:=0
		for i in rooms.size():
			var room:Dictionary=rooms[i]
			if room.id==World.OptionalRoutes.MINE.id:
				seen_lift+=1
				ck(i==slot,"legacy lift retains its independently generated slot")
			if room.id not in [Variants.DEPOT.id,Variants.ADIT.id]: continue
			count+=1
			ck(i==extra_slot and room.id==selected.id,"one of two distinct templates, only in its independent middle slot")
			var key:="%s/%d/%s"%[room.id,i,room.mirrored]
			if not cases.has(key): cases[key]=[seed_id,room.duplicate()]
			var own_foes:=0
			for e:Array in w.enemies(STAGE).slice(1,9):
				if e[1]<=room.origin or e[1]>=room.origin+World.MODULE_WIDTH: continue
				own_foes+=1
				ck(e[2]<World.FLOOR and e[3]<=e[1] and e[1]<=e[4],"both native encounters spawn on a walkable catwalk")
			ck(own_foes==2,"no extra or removed original encounter in module")
			var decor_count:=0
			for prop:Dictionary in w.props(STAGE):
				if not prop.sprite.begins_with("prop_route_mine_"): continue
				decor_count+=1
				var support:=is_equal_approx(prop.y,w.floor_y_at(STAGE,prop.x))
				for plank:Rect2 in w.scaffolds(STAGE):
					if is_equal_approx(prop.y,plank.position.y) and prop.x-prop.w*.5>=plank.position.x and prop.x+prop.w*.5<=plank.end.x: support=true
				ck(support and prop.x-prop.w*.5>room.origin and prop.x+prop.w*.5<room.origin+World.MODULE_WIDTH,"decoration is wholly seated on a real floor or deck of this room")
			ck(decor_count==(3 if room.id==Variants.DEPOT.id else 2),"module uses its own distinct decorations")
		ck(count==(1 if expects_extra else 0) and seen_lift==(1 if slot>=0 else 0),"new variants never displace lift_gallery or replace an outer room")
		ck(w.enemies(STAGE).size()==13 and w.enemies(STAGE).back()[0]==World.CAVE_BOSS_SPECIES,"12 pre-guardian enemies and the original Seeker")
		var loot:=w.loot_props(STAGE)
		var summary:=loot.map(func(item):return str(item.kind))
		ck(summary==["chest","crate","barrel"] and loot[0].gold>=7 and loot[0].gold<=11 and loot[1].gold>=2 and loot[1].gold<=4 and loot[0].has("cache")== (slot>=0),"ordinary payouts and original lift cache remain")
	ck(cases.size()==8,"all two modules × two slots × both orientations")
	return cases

func atlas()->void:
	context="atlas"
	var t:Texture2D=load(Ink.ATLAS_PATH)
	var im:=t.get_image()
	for name:String in Ink.SOURCES:
		var src:Rect2i=Ink.SOURCES[name]
		ck(Rect2i(Vector2i.ZERO,im.get_size()).encloses(src),"proper native atlas cell: "+name)
		var floor_pixels:=0
		for x in range(src.position.x,src.end.x):
			if im.get_pixel(x,src.end.y-1).a>=.46: floor_pixels+=1
		ck(floor_pixels>0,"visible alpha meets character-world footing: "+name)

func tap(a,r:Rect2)->void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=a.get_global_transform_with_canvas()*r.get_center()
	e.pressed=true;a._input(e)
	e.pressed=false;a._input(e)

func scenes(cases:Dictionary)->void:
	var drawn_ids:={}
	var draw_count:=[0]
	var a=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func():draw_count[0]+=1)
	await process_frame
	for entry:Array in cases.values():
		var room:Dictionary=entry[1]
		if drawn_ids.has(room.id): continue
		context="actual Arena: "+room.id
		a.menu()
		tap(a,a.home_art.action_rect(0))
		tap(a,a.HERO_PICK[0])
		ck(a.model.state=="combat" and a.model.stage==0 and a.overlay=="","start a normal Hero run")
		var r=a.model
		r.prepare_run(0,entry[0]);r.begin_prepared_stage() # select a procedural seed only
		seat(r,r.gate_x(),r.floor_y_at(r.gate_x()))
		tap(a,a.hud_action_rect("gate"))
		ck(Draft.on_arena(a),"enter through real portal and select the draft")
		tap(a,a.SHOP_START)
		ck(r.state=="combat" and r.stage==STAGE and not r.gate_open(),"interlevel shop leads to the ordinary cave with the same guard")
		seat(r,px(room,330),World.FLOOR)
		a.cam=r.p.x-410.0
		var before:int=draw_count[0]
		a.queue_redraw()
		await process_frame
		await process_frame
		ck(draw_count[0]>before and Ink._atlas!=null,"real Arena draws the added mine artwork")
		drawn_ids[room.id]=true
	ck(drawn_ids.size()==2,"both new room types were exercised in Arena")
	a.queue_free()
	await process_frame

func verify()->void:
	var cases:=generation()
	for entry:Array in cases.values(): routes(entry[0],entry[1])
	await scenes(cases)
	atlas()
	print("Mine route variants: ",checks," checks, ",failures," failures, ",cases.size()," mirrored slot/room combinations.")
	quit(0 if failures==0 else 1)
