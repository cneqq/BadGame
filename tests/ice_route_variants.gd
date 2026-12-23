extends SceneTree
# Actual touch, attacks and draw paths in Arena. No changes to the complete
# campaign tests; fixtures seat the hero at an ordinary room boundary.
const W:=preload("res://game/world.gd")
const Run:=preload("res://game/run_model.gd")
const Rooms:=preload("res://game/ice_route_variants.gd")
const Ink:=preload("res://game/ice_route_variants_ink.gd")
const Bounds:=preload("res://game/expansion_bounds.gd")
const Arena:=preload("res://game/arena.tscn")
const DT:=1.0/60.0
const FLOOR:=W.FLOOR
var cases:Dictionary={}
var checks:=0
var failures:=0
var context:=""
var hero_hits:=[0,0,0]

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=24: push_error(context+" — "+what)
	return ok

func local_index(id:String)->int:
	for i in Rooms.ROOMS.size():
		if Rooms.ROOMS[i].id==id: return i
	return -1

func belongs(rect:Rect2,origin:float)->bool:
	return rect.position.x>=origin and rect.end.x<=origin+W.MODULE_WIDTH

func layouts()->void:
	var w:=W.new()
	var counts:=[0,0]
	var seed_modes:Dictionary={}
	var event_counts:=[0,0]
	for k in 512:
		context="seed %d"%k
		w.generate(k)
		var present:=0
		var expected_sel:=posmod(hash([k,2,"extra-route-v2"]),3)==0
		var chunks:Array=w.chunks(2)
		var cave_boss:Array=w.enemies(2).back()
		ck(chunks.size()==4 and w.enemies(2).size()==9 and cave_boss[0]==W.ICE_BOSS_SPECIES,"four ordinary rooms and the unchanged single boss")
		ck(w.enemies(2).map(func(row:Array):return row[0])==W.SPECIES[2]+[W.ICE_BOSS_SPECIES],"eight initial species remain in exactly the original order")
		ck(chunks.filter(func(r:Dictionary):return r.id in ["ice_terrace","blue_mine"]).size()==2,"never replace either existing ice event's source room")
		var terrace_selected:bool=chunks[1].id=="ice_terrace" or chunks[2].id=="ice_terrace"
		var icicle_selected:bool=chunks[1].id=="blue_mine" or chunks[2].id=="blue_mine"
		var has_bridge:=not w.ice_bridge_layout(2).is_empty()
		var has_icicle:=not Run.IceIcicle.layout_for(w).is_empty()
		ck(has_bridge==terrace_selected and has_icicle==icicle_selected,"both earlier optional ice hazards keep their original eligibility")
		event_counts[0]+=int(has_bridge);event_counts[1]+=int(has_icicle)
		# Recover the legacy permutation/room positions without applying any
		# integration helper, then compare every retained room and mirror.
		var old:=RandomNumberGenerator.new()
		old.seed=hash([k,2,"badgame-map-v3"])
		var order:Array=w._room_order(W.ICE_ROOMS.size(),old)
		var legacy_x:float=W.Ice.ROOMS_FROM
		var legacy_index:=1+posmod(hash([k,2,"extra-route-base-v2"]),2)
		var index_new:=posmod(hash([k,2,"extra-route-index-v2"]),2)
		for index in chunks.size():
			var chunk:Dictionary=chunks[index]
			var id:=local_index(str(chunk.id))
			var mirrored:=old.randi_range(0,1)!=0
			ck(chunk.origin==legacy_x and chunk.mirrored==mirrored,"room order, rolling gap and mirror stream")
			var slope:Dictionary=w.rolling(2).sections[index]
			ck(slope.start==ceilf((legacy_x+W.MODULE_WIDTH+90)/64)*64,"level approach to slope")
			legacy_x=maxf(legacy_x+W.MODULE_WIDTH+old.randi_range(46,102),slope.finish+64)
			if id<0:
				ck(chunk.id==W.ICE_ROOMS[order[index]].id,"every untouched room keeps its original catalog index")
				continue
			present+=1
			counts[id]+=1
			ck(expected_sel and order[index]==legacy_index and id==index_new,"exact optional choice can replace frozen fault/bridge only")
			var key:="%d:%s"%[id,chunk.mirrored]
			seed_modes["%d:%d:%s"%[id,order[index],chunk.mirrored]]=true
			if not cases.has(key): cases[key]=[k,index]
			var spec:Dictionary=Rooms.ROOMS[id]
			var origin:float=chunk.origin
			var dx:float=-1.0 if chunk.mirrored else 1.0
			var anchor:=origin+(W.MODULE_WIDTH if chunk.mirrored else 0.0)
			var tables:Array=w.scaffolds(2).filter(func(x:Rect2):return belongs(x,origin))
			var ladders:Array=w.ladders(2).filter(func(x:Rect2):return belongs(x,origin))
			ck(tables.size()==spec.deck.size() and ladders.size()==spec.rung.size(),"only listed native decks and true rungs")
			ck(not w.rocks(2).any(func(x:Rect2):return belongs(x,origin)),"art doesn't add an obstacle below")
			for i in spec.foe.size():
				var ref:Array=spec.foe[i]
				var spawn:Array=w.enemies(2)[index*2+i]
				var y:=FLOOR if ref[1]<0 else FLOOR-float(spec.deck[int(ref[1])][2])
				ck(spawn[1]==anchor+dx*float(ref[0]) and spawn[2]==y,"same two ordinary spawn slots seated on the mirrored surfaces")
			for prop:Array in spec.prop:
				if not String(prop[0]).begins_with("route_ice_"): continue
				var x:=anchor+dx*float(prop[1])
				var props:Array=w.props(2).filter(func(p:Dictionary):return p.sprite=="prop_"+str(prop[0]) and absf(float(p.x)-x)<.02)
				ck(props.size()==1 and absf(float(props[0].y)-w.floor_y_at(2,x))<.02,"transparent artwork seats on the actual room floor")
		ck(present==int(expected_sel),"one independent replacement or none")
		var path=w.crossing(2)
		ck(path.left==legacy_x+60.0 and absf(cave_boss[1]-(path.left+path.span()*.66))<.01 and cave_boss[2]==FLOOR+path.depth() and w.gate_x(2)==path.left+path.span()-92.0,"sealed boss court and exit below collapsing ice")
	context="seed coverage"
	ck(cases.size()==4 and seed_modes.size()==8 and counts.min()>55 and counts.max()<120,"both prefabs selected in both generations/orientations")
	print("New ice rooms: %s of 512, %d base/orientation choices; original bridge/icicle %s."%[counts,seed_modes.size(),event_counts])

func touch(a,point:Vector2,pressed:bool,index:int)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
	e.pressed=pressed
	root.push_input(e,false)

func tap(a,key:String)->void:
	var point:Vector2=a.hud_control_rect(key).get_center()
	touch(a,point,true,4)
	touch(a,point,false,4)

func pose(m,x:float,y:=FLOOR)->void:
	m.p=Vector2(x,y);m.v=Vector2.ZERO;m.grounded=true
	m.climbing=false;m.dropping_through=false

func expect_floor(m,y:float)->bool:
	return m.grounded and absf(float(m.p.y)-y)<.06

func walk(a,target:float,y:=INF)->bool:
	var m=a.model
	var direction:=signf(target-m.p.x)
	if direction==0.0: return true
	var point:Vector2=a.hud_control_rect("right" if direction>0 else "left").get_center()
	touch(a,point,true,3)
	var on_deck:=true
	for _i in 420:
		a._physics_process(DT)
		if y!=INF and not expect_floor(m,y): on_deck=false
		if direction*(target-float(m.p.x))<=0.0: break
	touch(a,point,false,3)
	return on_deck and direction*(target-float(m.p.x))<=.02

func idle(a,time:float)->void:
	for _i in ceili(time/DT): a._physics_process(DT)

func climb(a,rail:Rect2)->bool:
	if not walk(a,rail.get_center().x,rail.end.y): return false
	tap(a,"jump")
	idle(a,1.3)
	return expect_floor(a.model,rail.position.y)

func drop(a,landing_y:float)->bool:
	if not a.model.can_drop(): return false
	tap(a,"drop")
	idle(a,1.35)
	return expect_floor(a.model,landing_y)

func attack_real(a,foe:Dictionary)->bool:
	var m=a.model
	var spawn_x:float=foe.x
	var spawn_y:float=foe.y
	# Fight one actual generated neutral on its real top. Don't alter its
	# type, HP, defenses or AI; isolate a collision from companion bodies.
	m.foes.assign([foe])
	var origin:float=m.p.x
	var dir:=1 if origin<spawn_x else -1
	var before:float=foe.hp
	# Testing the same directional input also gets the correct facing.
	var point:Vector2=a.hud_control_rect("right" if dir>0 else "left").get_center()
	touch(a,point,true,3)
	a._physics_process(DT)
	touch(a,point,false,3)
	for _i in 75:
		if foe.hp<before-.01: break
		if absf(float(foe.x)-m.p.x)>105.0 and not walk(a,float(foe.x)-48.0*dir,spawn_y): break
		tap(a,"attack")
		a._physics_process(DT)
	return foe.hp<before-.01

func movement(a,hero:int,seed_value:int,index:int,id:String)->void:
	a.overlay=""
	a.held.clear()
	var m=a.model
	m.start(hero,seed_value)
	m.stage=2
	m.enter_stage()
	ck(m.foes.size()==9 and m.kills==0 and not m.gear_dash_active(),"ordinary setup before isolated movement")
	var room:Dictionary=m.world.chunks(2)[index]
	var origin:float=room.origin
	var initial_pair:Array=m.foes.slice(2*index,2*index+2)
	var rail:Array=m.ladders().filter(func(x:Rect2):return belongs(x,origin))
	var decks:Array=m.scaffolds().filter(func(x:Rect2):return belongs(x,origin))
	var tower:bool=id==Rooms.SIGNAL_TOWER.id
	if not ck(rail.size()==(3 if tower else 2) and decks.size()==2,"room with actual valid native geometry"): return
	rail.sort_custom(func(x,y):return x.position.x<y.position.x)
	decks.sort_custom(func(x,y):return x.position.x<y.position.x)
	m.foes.clear()
	for direction in [1,-1]:
		var start:=origin+35.0 if direction>0 else origin+625.0
		var goal:=origin+625.0 if direction>0 else origin+35.0
		context="ice %s hero %d seed %d mirror %s direction %d"%[id,hero,seed_value,room.mirrored,direction]
		pose(m,start)
		ck(walk(a,goal,FLOOR),"lower route works without jumps, floor gaps or slippery physics")
		pose(m,start)
		var first:Rect2=rail[0 if direction>0 else rail.size()-1]
		var second:Rect2=rail[rail.size()-1 if direction>0 else 0]
		var first_deck:Rect2=decks[0 if direction>0 else 1]
		var second_deck:Rect2=decks[1 if direction>0 else 0]
		if not ck(climb(a,first),"standard touch ladder reaches the first native landing"): continue
		if tower:
			var connector:Rect2=rail[1]
			if first.position.y>second.position.y:
				ck(climb(a,connector),"the tower has an actual inter-floor ladder")
			else:
				ck(walk(a,connector.get_center().x,first.position.y) and drop(a,second.position.y),"native drop correctly lands on the lower overlapping floor")
		else:
			var edge:float=first_deck.end.x-7.0 if direction>0 else first_deck.position.x+7.0
			var landing:float=second_deck.position.x+34.0 if direction>0 else second_deck.end.x-34.0
			ck(walk(a,edge,first_deck.position.y),"the first edge is visibly solid")
			tap(a,"jump")
			ck(walk(a,landing),"ordinary jump can cross the actual gap")
			idle(a,1.05)
			if not ck(expect_floor(m,second_deck.position.y),"landed on the other real icy tier"): continue
		ck(walk(a,second.get_center().x,second.position.y),"take the far ladder footing")
		ck(drop(a,FLOOR) and walk(a,goal,FLOOR),"real drop/touch reconnects with the lower exit")
	# Prefer a grounded non-hovering neutral so each hero's normal attack
	# can be compared on the unchanged model, without artificial projectiles.
	var target:Dictionary={}
	for foe:Dictionary in initial_pair:
		if foe.hover<=0.0 and foe.y==FLOOR: target=foe
	if target.is_empty():
		for foe:Dictionary in initial_pair:
			if foe.hover<=0.0: target=foe
	if not target.is_empty():
		# Pose on legal support to the inside of a grounded roam, or
		# beside the body on the upper route rather than over empty space.
		var x:float=target.x-49.0 if target.x>origin+330.0 else target.x+49.0
		pose(m,x,target.y)
		if ck(attack_real(a,target),"real hero attack damages an ordinary spawned neutral"): hero_hits[hero]+=1
	m.foes.clear()
	a.cam=origin-130.0
	pose(m,origin+328.0)
	a.queue_redraw()

func art_checks()->void:
	context="source atlas contact"
	var bitmap:Image=(load(Ink.ATLAS_PATH) as Texture2D).get_image()
	for id:String in Ink.ART:
		var s:Vector2=Rooms.PROP_SIZE[id.trim_prefix("prop_")]
		var info:Array=Ink.ART[id]
		var src:Rect2=Bounds.RECTS.ice[int(info[0])]
		var rect:=Ink.destination(id,Rect2(Vector2(50,FLOOR-s.y),s))
		var row_y:=rect.position.y+float(info[1])*s.y/src.size.y
		ck(absf(row_y-FLOOR-1.0)<.05,"dense contact touches, not the transparent margins")
		ck(bitmap.get_pixel(int(src.position.x),int(src.position.y)).a<.2,"original transparent atlas corner retained")
		if float(info[2])>=0.0:
			var native:float=172.0 if id=="prop_route_ice_archive_gate" else 166.0
			ck(absf(rect.position.y+float(info[2])*s.y/src.size.y-(FLOOR-native))<2.0,"visible upper edge seats into its real native deck")
	# Gate arch stays clear below the bars. Stone is behind the lower
	# ground route, and the opening must not turn into a fake wall.
	var gate_src:Rect2=Bounds.RECTS.ice[1]
	ck(bitmap.get_pixel(int(gate_src.position.x+158),int(gate_src.position.y+192)).a<.05,"original lower passage is visibly transparent")

func exercise()->void:
	layouts()
	art_checks()
	var a=Arena.instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.set_physics_process(false)
	a.set_process(false)
	var draws:=[0]
	a.draw.connect(func():draws[0]+=1)
	for data:Array in cases.values():
		var seed_value:int=data[0]
		var index:int=data[1]
		var world:=W.new()
		world.generate(seed_value)
		var id:String=world.chunks(2)[index].id
		for hero in 3:
			var before:int=draws[0]
			movement(a,hero,seed_value,index,id)
			await process_frame
			await process_frame
			ck(draws[0]>before,"normal Arena submits the active module artwork")
	context="true attacks"
	ck(hero_hits.min()>=2,"each hero attacked live spawned targets on the new geometry")
	a.queue_free()
	await process_frame
	await process_frame
	print("Ice module playability: %d checks, %d failures; tests that struck real spawns %s."%[checks,failures,hero_hits])
	quit(1 if failures>0 else 0)
