extends SceneTree
# Standard landscape in a real Arena. The no-battles geometry checks omit
# foes only after asserting every real production spawn and mirrored deck.
const World:=preload("res://game/world.gd")
const Run:=preload("res://game/run_model.gd")
const Rooms:=preload("res://game/plains_route_variants.gd")
const Ink:=preload("res://game/plains_route_variants_ink.gd")
const Arena:=preload("res://game/arena.tscn")
const DT:=1.0/60.0
const FLOOR:=World.FLOOR
var checks:=0
var failures:=0
var context:=""
var cases:Dictionary={}

func _initialize()->void: call_deferred("exercise")

func ck(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=22: push_error(context+" — "+what)
	return ok

func local_index(id:String)->int:
	for i in Rooms.ROOMS.size():
		if Rooms.ROOMS[i].id==id: return i
	return -1

func belongs(rect:Rect2,origin:float)->bool:
	return rect.position.x>=origin and rect.end.x<=origin+World.MODULE_WIDTH

func capture_layouts()->void:
	var w:=World.new()
	var counts:=[0,0]
	var seed_modes:Dictionary={}
	for k in 512:
		context="seed %d"%k
		w.generate(k)
		var present:=0
		var chunks:Array=w.chunks(0)
		ck(chunks.size()==4 and w.enemies(0).size()==16 and w.enemies(1).size()==13,"same map length in rooms and enemy counts")
		var species:Array=w.enemies(0).map(func(row:Array):return row[0])
		ck(species==World.SPECIES[0]+World.EARLY_EXTRA_SPECIES[0]+[World.EARLY_MINIBOSSES[0],2,0,1,2],"all original species and ravine tail stay ordered")
		var old:=World.OptionalRoutes.slot(k,0)
		for index in chunks.size():
			var chunk:Dictionary=chunks[index]
			var id:=local_index(str(chunk.id))
			if id<0: continue
			present+=1
			counts[id]+=1
			ck(old<0 and index in [1,2],"never replaces the hollow oak, first or final room")
			var seed_mode:="%d:%d:%s"%[id,index,chunk.mirrored]
			seed_modes[seed_mode]=true
			var key:="%d:%s"%[id,chunk.mirrored]
			if not cases.has(key): cases[key]=[k,index]
			var spec:Dictionary=Rooms.ROOMS[id]
			var origin:float=chunk.origin
			var dx:float=-1.0 if chunk.mirrored else 1.0
			var anchor:=origin+(World.MODULE_WIDTH if chunk.mirrored else 0.0)
			var tables:Array=w.scaffolds(0).filter(func(x:Rect2):return belongs(x,origin))
			var ladders:Array=w.ladders(0).filter(func(x:Rect2):return belongs(x,origin))
			ck(tables.size()==spec.deck.size() and ladders.size()==2,"only the distinct real planks and two full ladders")
			ck(not w.rocks(0).any(func(x:Rect2):return belongs(x,origin)),"art doesn't add an invisible lower obstacle")
			for i in spec.foe.size():
				var ref:Array=spec.foe[i]
				var spawn:Array=w.enemies(0)[index*2+1+i]
				var y:=FLOOR if ref[1]<0 else FLOOR-float(spec.deck[int(ref[1])][2])
				ck(spawn[1]==anchor+dx*float(ref[0]) and spawn[2]==y,"same two neutral slots on real mirrored surfaces")
			for prop:Array in spec.prop:
				if not String(prop[0]).begins_with("route_plains_"): continue
				var x:=anchor+dx*float(prop[1])
				var props:Array=w.props(0).filter(func(p:Dictionary):return p.sprite=="prop_"+str(prop[0]) and absf(float(p.x)-x)<.02)
				ck(props.size()==1 and absf(float(props[0].y)-w.floor_y_at(0,x))<.02,"transparent artwork feet sit on real floor")
		ck(present<=1,"one independent replacement slot at most")
	context="seed coverage"
	ck(cases.size()==4 and seed_modes.size()==8 and counts.min()>32 and counts.max()<88,"both selectable rooms across meaningful seeds, sides and slots")
	print("New plains rooms: %s of 512 seeds; %d combinations of module, slot and mirror."%[counts,seed_modes.size()])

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

func pose(m,x:float)->void:
	m.p=Vector2(x,FLOOR);m.v=Vector2.ZERO;m.grounded=true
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

func motion(a,hero:int,seed_value:int,index:int,id:String)->void:
	a.overlay=""
	a.held.clear()
	var m=a.model
	m.start(hero,seed_value)
	ck(m.foes.size()==16 and m.kills==0 and not m.has_gear_dash(),"ordinary room setup before isolated movement")
	m.foes.clear()
	var room:Dictionary=m.world.chunks(0)[index]
	var origin:float=room.origin
	var rail:Array=m.ladders().filter(func(x:Rect2):return belongs(x,origin))
	var decks:Array=m.scaffolds().filter(func(x:Rect2):return belongs(x,origin))
	rail.sort_custom(func(x,y):return x.position.x<y.position.x)
	decks.sort_custom(func(x,y):return x.position.x<y.position.x)
	if not ck(rail.size()==2 and decks.size()==(1 if id==Rooms.TUNNEL.id else 2),"the matching prefab actually loaded"): return
	for direction in [1,-1]:
		var start:=origin+36.0 if direction>0 else origin+624.0
		var goal:=origin+624.0 if direction>0 else origin+36.0
		context="plains %s hero %d seed %d mirror %s direction %d"%[id,hero,seed_value,room.mirrored,direction]
		pose(m,start)
		ck(walk(a,goal,FLOOR),"lower side stays solid and reachable with no jump, gear or interaction")
		var first:Rect2=rail[0 if direction>0 else 1]
		var second:Rect2=rail[1 if direction>0 else 0]
		# Enter from the same end, climbing the existing touch ladder.
		pose(m,start)
		ck(walk(a,first.get_center().x,FLOOR),"reach ladder foot on normal floor")
		tap(a,"jump")
		idle(a,1.35)
		if not ck(expect_floor(m,first.position.y) and absf(m.p.x-first.get_center().x)<.08,"native ladder reaches its real top"):
			continue
		if decks.size()>1:
			var first_deck:Rect2=decks[0 if direction>0 else 1]
			var next_deck:Rect2=decks[1 if direction>0 else 0]
			var launch:float=first_deck.end.x-7.0 if direction>0 else first_deck.position.x+7.0
			var land:float=next_deck.position.x+32.0 if direction>0 else next_deck.end.x-32.0
			ck(walk(a,launch,first_deck.position.y),"walk to the actual lip of the broken span")
			tap(a,"jump")
			ck(walk(a,land),"ordinary jump clears the real gap")
			idle(a,1.05)
			if not ck(expect_floor(m,next_deck.position.y),"jump lands on the different-height ledge, not empty artwork"):
				continue
		ck(walk(a,second.get_center().x,second.position.y),"upper route reaches the far exit")
		ck(m.can_drop(),"far edge offers the existing drop action")
		tap(a,"drop")
		idle(a,1.25)
		ck(expect_floor(m,FLOOR) and walk(a,goal,FLOOR),"real drop reconnects with lower ground and safe exit")
	# Show this prefab in the actual game canvas, rather than a replacement
	# preview scene. world-selected props go through OptionalRoutesInk.
	a.cam=origin-140.0
	pose(m,origin+333.0)
	a.queue_redraw()

func meshes()->void:
	context="painted bridge lip"
	for id:String in Rooms.SPAN_HEIGHT:
		var size:Vector2=Rooms.PROP_SIZE[id.trim_prefix("prop_")]
		var mesh:=Ink.bridge_mesh(id,size)
		ck(mesh!=null and mesh.get_surface_count()==1,"painted prop uses one textured mesh draw")
		if mesh==null or mesh.get_surface_count()==0: continue
		var geo:Array=mesh.surface_get_arrays(0)
		var v=geo[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=geo[Mesh.ARRAY_TEX_UV]
		ck(v.size()==52 and uv.size()==52 and geo[Mesh.ARRAY_INDEX].size()==216,"exact contiguous atlas mesh")
		if v.size()!=52: continue
		for i in 13:
			ck(absf(float(v[i*4+1].y)-(size.y-float(Rooms.SPAN_HEIGHT[id])))<.06,"visible wood top matches native plank")
			ck(absf(float(v[i*4+2].y)-size.y-1.0)<.06,"original alpha feet seated at ground")
			if i>0:
				ck(float(v[i*4].x)>float(v[(i-1)*4].x),"mirrored UV direction preserves monotonic geometry")

func exercise()->void:
	capture_layouts()
	meshes()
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
		var world:=World.new()
		world.generate(seed_value)
		var id:String=world.chunks(0)[index].id
		for hero in 3:
			var before:int=draws[0]
			motion(a,hero,seed_value,index,id)
			await process_frame
			await process_frame
			ck(draws[0]>before,"production Arena submits the active module artwork")
	a.queue_free()
	await process_frame
	await process_frame
	print("Plains module playability: %d checks, %d failures."%[checks,failures])
	quit(1 if failures>0 else 0)
