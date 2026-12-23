extends SceneTree

const Run := preload("res://game/run_model.gd")
const World := Run.World
const Variants := preload("res://game/night_route_variants.gd")
const Ink := preload("res://game/night_route_variants_ink.gd")
const Draft := preload("res://tests/fixtures/passive_draft_fixture.gd")
const DT := 1.0/60.0
const STAGE := 3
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
	for _i in 310:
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

func instantiate_run(hero:int,seed_id:int):
	var r:=Run.new()
	r.start(hero,seed_id)
	r.stage=STAGE
	r.enter_stage()
	return r

func low_and_combat(seed_id:int,room:Dictionary,hero:int,forward:bool)->void:
	var r=instantiate_run(hero,seed_id)
	var entry:=px(room,16.0 if forward else 644.0)
	var exit:=px(room,644.0 if forward else 16.0)
	seat(r,entry,World.FLOOR)
	var dir:=signf(exit-entry)
	var stopped:=0
	var jumps:=0
	var takeoff:=0
	for _i in 390:
		if (r.p.x-exit)*dir>=0.0 or r.state!="combat": break
		# Live ground enemies can block the clear lane. If they stop us at
		# a ladder, back up before jumping so the same button won't climb.
		if takeoff>0:
			r.advance(DT,-dir,false)
			takeoff-=1
			if takeoff==0 and r.grounded and r.ascent_candidate()==null:
				r.jump_or_climb()
				jumps+=1
			continue
		if stopped>=3 and r.grounded:
			stopped=0
			if r.ascent_candidate()==null:
				r.jump_or_climb()
				jumps+=1
			else:
				takeoff=18
				continue
		var previous:float=r.p.x
		r.advance(DT,dir,false)
		stopped=stopped+1 if (r.p.x-previous)*dir<.04 else 0
	for _i in 60:
		if r.grounded or r.state!="combat": break
		r.advance(DT,0.0,false)
	ck((r.p.x-exit)*dir>=0.0 and r.grounded and absf(r.p.y-World.FLOOR)<.06 and r.kills==0 and r.hp>0,
		"lower route traverses with all enemies enabled using movement and dodge jumps only (%s, %d jumps, %s)"%[r.p,jumps,forward])
	# Place the test player at one of the modelled upper landings without
	# altering the enemies. The original attacks must be able to hit here.
	r=instantiate_run(hero,seed_id)
	var which:=4 if forward else 5
	var e:Dictionary=r.foes[which]
	var face_dir:float=-1.0 if room.mirrored else 1.0
	seat(r,float(e.x)-56.0*face_dir,float(e.y))
	var body:=r.foe_center(e) as Vector2
	ck(r.clear_line(r.p-Vector2(0,35),body),"same-deck attack has line of sight")
	var before:float=e.hp
	for i in 45:
		r.advance(DT,face_dir if i==0 else 0.0,true)
		if e.hp<before: break
	ck(e.hp<before,"ordinary melee or projectile damages a naturally spawned upper foe")

func upper_routes(seed_id:int,room:Dictionary)->void:
	var floor_y:=World.FLOOR
	for hero in 3:
		context="seed %d / %s / hero %d / mirrored %s"%[seed_id,room.id,hero,room.mirrored]
		for direction:int in [1,-1]:
			var forward:=direction==1
			low_and_combat(seed_id,room,hero,forward)
			var r=instantiate_run(hero,seed_id)
			r.foes.clear() # isolate upper traversal from collisions with live enemies
			var start:=px(room,16.0 if forward else 644.0)
			var finish:=px(room,644.0 if forward else 16.0)
			seat(r,start,floor_y)
			ck(walk(r,finish,floor_y),"uninterrupted lower ground has no geometry that requires a jump")
			seat(r,start,floor_y)
			if room.id==Variants.BELFRY.id:
				var first:=floor_y-(76.0 if forward else 77.0)
				var far:=floor_y-(77.0 if forward else 76.0)
				var upper:=floor_y-154.0
				ck(climb(r,px(room,118.0 if forward else 535.0),floor_y,first),"side ladder has stable landing")
				ck(climb(r,px(room,223.0 if forward else 443.0),first,upper),"can climb the wide belfry balcony")
				var exit:=px(room,443.0 if forward else 223.0)
				ck(walk(r,exit,upper) and drop(r,far) and drop(r,floor_y) and walk(r,finish,floor_y),"balcony descends at both ends onto the same lower route")
			else:
				var first:=floor_y-(69.0 if forward else 102.0)
				var opposite:=floor_y-(102.0 if forward else 69.0)
				ck(climb(r,px(room,138.0 if forward else 518.0),floor_y,first),"can mount either crypt terrace")
				var ledge:=px(room,264.0 if forward else 342.0)
				var landing:=px(room,374.0 if forward else 236.0)
				ck(walk(r,ledge,first) and leap(r,landing,opposite),"ordinary jump spans the split-level terraces in both directions")
				ck(drop(r,floor_y) and walk(r,finish,floor_y),"landing and exit reconnect to the clear ground below")

func baseline(w,seed_id:int)->Dictionary:
	# Replay the old selection only; independent variants must not consume
	# any of the procedural order, mirror or gap draws.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed_id,STAGE,"badgame-map-v3"])
	var order:Array=w._room_order(w.NIGHT_ROOMS.size(),rng)
	var origin:=390.0
	var final_room:={}
	for slot in 3:
		var mirror:=rng.randi_range(0,1)!=0
		if slot==2:
			final_room={"id":w.NIGHT_ROOMS[order[slot]].id,"origin":origin,"mirrored":mirror}
		var room_end:=origin+World.MODULE_WIDTH
		origin=room_end+rng.randi_range(90,145)
		if slot>0:
			var slope:Dictionary=w.rolling(STAGE).sections[slot-1]
			ck(slope.start==ceilf((room_end+90)/64)*64,"level approach to slope")
			origin=maxf(origin,slope.finish+64)
	final_room["crossing"]=origin+60.0
	final_room["boss"]=origin+60.0+w.Crossing.SPAN+72.0+345.0
	return final_room

func generation()->Dictionary:
	var w:=World.new()
	var cases:={}
	for seed_id in range(256):
		w.generate(seed_id)
		context="seed "+str(seed_id)
		var prev:=baseline(w,seed_id)
		var eligible:bool=prev.id in ["watchfire","ash_bridge"] and posmod(hash([seed_id,STAGE,"extra-route-v2"]),2)==0
		var expected:String=Variants.ROOMS[posmod(hash([seed_id,STAGE,"extra-route-index-v2"]),2)].id if eligible else prev.id
		var rooms:=w.chunks(STAGE)
		var room:Dictionary=rooms[2]
		ck(rooms.size()==3 and rooms[0].id=="ruined_aqueduct" and rooms[1].id=="abandoned_camp","protected landmarks remain untouched")
		ck(room.id==expected and room.origin==prev.origin and room.mirrored==prev.mirrored,"third room obeys independent selection and mirror and rolling spacing")
		ck(w.crossing(STAGE).left==prev.crossing and w.gate_x(STAGE)==prev.boss+480.0 and w.width(STAGE)==prev.boss+600.0,"crossing, gate and width are invariant")
		var foes:=w.enemies(STAGE)
		ck(foes.size()==7 and foes.back()[0]==World.NIGHT_BOSS_SPECIES and foes.back()[1]==prev.boss,"six regular encounters and the original Butcher arena")
		var loot:=w.loot_props(STAGE)
		var kinds:=loot.map(func(item):return str(item.kind))
		var normal_loot:bool=kinds.slice(0,3)==["chest","crate","barrel"] and loot[0].tier==2 and loot[0].gold>=13 and loot[0].gold<=17
		var valid_pair:bool=loot.size()==4 and room.id=="last_caravan" and kinds[3]=="barrel" and loot[2].get("site","")==World.CaravanLoft.ID and loot[3].get("site","")==World.CaravanLoft.ID
		ck(normal_loot and (loot.size()==3 or valid_pair),"existing loot kinds and epic reward, with a second barrel only in the proven loft")
		if not eligible: continue
		var key:="%s/%s"%[room.id,room.mirrored]
		if not cases.has(key): cases[key]=[seed_id,room.duplicate()]
		for i in [4,5]:
			var enemy:Array=foes[i]
			ck(enemy[0]==World.SPECIES[STAGE][i] and enemy[1]>room.origin and enemy[1]<room.origin+World.MODULE_WIDTH and enemy[2]<World.FLOOR and enemy[3]<=enemy[1] and enemy[1]<=enemy[4],"same two species and playable upper patrols")
		var decor_count:=0
		for prop:Dictionary in w.props(STAGE):
			if not prop.sprite.begins_with("prop_route_night_"): continue
			decor_count+=1
			var support:=is_equal_approx(prop.y,w.floor_y_at(STAGE,prop.x))
			for plank:Rect2 in w.scaffolds(STAGE):
				if is_equal_approx(prop.y,plank.position.y) and prop.x-prop.w*.5>=plank.position.x and prop.x+prop.w*.5<=plank.end.x: support=true
			ck(support and prop.x-prop.w*.5>room.origin and prop.x+prop.w*.5<room.origin+World.MODULE_WIDTH,"decoration fully seated on a real floor or deck of this room")
		ck(decor_count==3,"module uses its own original decorations")
	ck(cases.size()==4,"both third-room templates appear in both orientations")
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
		for stage in range(STAGE):
			# Earlier battles are outside the geometry test. Process the normal
			# death, gate, passive choice and shop rather than setting flags.
			if stage>0:
				if stage==2:
					r.world.crossing(2).broken=0
					r._refresh_combat_geometry()
				for enemy:Dictionary in r.foes:
					if enemy.is_boss and not enemy.mini_boss:
						r.harm(enemy,enemy.hp+12000.0)
						break
				a._physics_process(DT)
			seat(r,r.gate_x(),r.floor_y_at(r.gate_x()))
			tap(a,a.hud_action_rect("gate"))
			ck(Draft.on_arena(a),"enter through real portal and select the draft")
			tap(a,a.SHOP_START)
		ck(r.state=="combat" and r.stage==STAGE and not r.final_boss_defeated,"normal campaign enters the new room's fourth zone")
		seat(r,px(room,330),World.FLOOR)
		a.cam=r.p.x-410.0
		var before:int=draw_count[0]
		a.queue_redraw()
		await process_frame
		await process_frame
		ck(draw_count[0]>before and Ink._atlas!=null,"real Arena draws the added Night Plains artwork")
		drawn_ids[room.id]=true
	ck(drawn_ids.size()==2,"both new room types were exercised in Arena")
	a.queue_free()
	await process_frame

func verify()->void:
	var cases:=generation()
	for entry:Array in cases.values(): upper_routes(entry[0],entry[1])
	await scenes(cases)
	atlas()
	print("Night route variants: ",checks," checks, ",failures," failures, ",cases.size()," mirrored room combinations.")
	quit(0 if failures==0 else 1)
