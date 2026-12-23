extends SceneTree

const R := preload("res://game/run_model.gd")
const W := R.World
const Routes := preload("res://game/optional_routes.gd")
const Ink := preload("res://game/optional_routes_ink.gd")
const DT := 1.0/60.0
var checks:=0
var issues: Array[String]=[]

func _initialize() -> void: call_deferred("verify")

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		if issues.size()<15: push_error(what)
		issues.append(what)

func seat(r,x:float,y:float) -> void:
	r.p=Vector2(x,y);r.v=Vector2.ZERO;r.climbing=false;r.grounded=true;r.dropping_through=false

func track(r,x:float) -> float:
	return clampf((x-float(r.p.x))/(R.PLAYER_SPEEDS[r.hero]*DT),-1,1)

func walk(r,x:float) -> bool:
	for t in range(430):
		if absf(r.p.x-x)<.035: return true
		r.move(DT,track(r,x),0)
	return false

func climb(r,ladder:Rect2) -> bool:
	if not walk(r,ladder.get_center().x) or absf(r.p.y-ladder.end.y)>.05: return false
	# The same action as the touchscreen's jump/climb button; no gear or teleport upward.
	r.jump_or_climb()
	for t in range(150):
		r.move(DT,0.0,0.0)
		if r.grounded: return absf(r.p.y-ladder.position.y)<.06
	return false

func leap(r,x:float,y:float) -> bool:
	r.jump_or_climb()
	for t in range(90):
		r.move(DT,track(r,x),0)
		if r.grounded: return absf(r.p.y-y)<.05 and absf(r.p.x-x)<28.0
	return false

func belongs(room:Dictionary,r:Rect2) -> bool:
	return r.position.x>room.origin and r.end.x<room.origin+W.MODULE_WIDTH

func traverse(region:int,seed_value:int,room:Dictionary) -> void:
	for hero in range(3):
		var r:=R.new();r.start(hero,seed_value);r.stage=region;r.enter_stage()
		var label:=" stage %d seed %d hero %d mirror %s"%[region,seed_value,hero,room.mirrored]
		# Separate room geometry from combat bodies and neighboring solid rooms.
		r.foes.clear()
		var start:float=room.origin+18.0
		var finish:float=room.origin+W.MODULE_WIDTH-18.0
		var ladders: Array[Rect2]=[]
		var decks: Array[Rect2]=[]
		for ladder: Rect2 in r.ladders():
			if belongs(room,ladder): ladders.append(ladder)
		for deck: Rect2 in r.scaffolds():
			if belongs(room,deck): decks.append(deck)
		ck(ladders.size()==(2 if region==0 else 4) and decks.size()==(2 if region==0 else 3),"expected authored geometry"+label)
		seat(r,start,W.FLOOR)
		ck(walk(r,finish) and absf(r.p.y-W.FLOOR)<.03,"ground route east, no jumps"+label)
		ck(walk(r,start) and absf(r.p.y-W.FLOOR)<.03,"ground route west, no jumps"+label)
		if ladders.size()<2 or decks.size()<2: continue
		ladders.sort_custom(func(a,b): return a.position.x<b.position.x)
		decks.sort_custom(func(a,b): return a.position.x<b.position.x)
		for direction in [1,-1]:
			seat(r,start if direction==1 else finish,W.FLOOR)
			if direction==-1: ladders.reverse(); decks.reverse()
			ck(climb(r,ladders[0]),"entrance ladder reachable hero"+label)
			if region==0:
				var left_edge:float=decks[0].end.x-5.0 if direction==1 else decks[0].position.x+5.0
				var x:float=decks[1].position.x+40.0 if direction==1 else decks[1].end.x-40.0
				ck(walk(r,left_edge) and leap(r,x,decks[1].position.y),"short jump bridges decks in basic jump and speed limits"+label)
			else:
				ck(climb(r,ladders[1]),"upper gallery accessible by connecting ladder"+label)
				ck(walk(r,ladders[2].get_center().x) and is_equal_approx(r.p.y,ladders[2].position.y),"cross high gallery to the opposite ladder"+label)
				ck(r.drop_one_level(),"upper gallery is one-way/optional"+label)
				for t in range(65): r.move(DT,0.0,0.0)
				ck(is_equal_approx(r.p.y,ladders[2].end.y),"drop safely lands on the lower side"+label)
			var reached:=walk(r,finish if direction==1 else start)
			# The scene exit can be reached in X before the hero lands from a fall.
			for t in range(60):
				if r.grounded: break
				r.move(DT,0.0,0.0)
			ck(reached and is_equal_approx(r.p.y,W.FLOOR),"upper bypass reconnects to ground without gear"+label)

func verify() -> void:
	var world:=W.new()
	var cases: Dictionary={}
	var count: Array[int]=[0,0]
	for stage in range(2):
		for k in range(128):
			world.generate(k)
			var rooms:Array=world.chunks(stage)
			var slot:=Routes.slot(k,stage)
			var id:String=Routes.ROOMS[stage].id
			ck(rooms.size()==4 and rooms[0].id!=id and rooms[3].id!=id,"variant can't replace authored arrival or final room")
			var hits:=0
			for i in range(rooms.size()):
				if rooms[i].id!=id: continue
				hits+=1
				ck(i==slot and i in [1,2],"seed reproduces its replacement slot")
				var key: String="%d/%d/%s"%[stage,i,rooms[i].mirrored]
				if not cases.has(key): cases[key]=[stage,k,rooms[i].duplicate()]
				for p in world.props(stage):
					if not p.sprite.begins_with("prop_route_"): continue
					ck(p.x>rooms[i].origin and p.x<rooms[i].origin+W.MODULE_WIDTH and is_equal_approx(p.y,world.floor_y_at(stage,p.x)),"decoration seated on grounds in the correct module")
			count[stage]+=hits
			ck(hits==(1 if slot>=0 else 0),"at most one replacement per biome")
			ck(world.enemies(stage).size()==(16 if stage==0 else 13),"retain ordinary enemies, optional miniboss and main boss")
	ck(cases.size()==8 and count[0]>24 and count[1]>24 and count[0]<65 and count[1]<65,"both room slots and both orientations have useful variety")
	for test: Array in cases.values(): traverse(test[0],test[1],test[2])
	for name: String in Ink.ART:
		var art: Texture2D=Ink.ART[name]
		ck(art!=null and art.get_size().x>=200,"authored expansion artwork loads")
	# Screen entry goes through the actual Arena menu and shop; inspect a real draw.
	var area=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(area);area.set_process(false);area.set_physics_process(false);area.soundscape.set_muted(true)
	tap(area,area.home_art.action_rect(0));tap(area,area.HERO_PICK[0]);tap(area,area.SHOP_START)
	ck(area.model.state=="combat" and area.model.stage==0,"release scene starts through actual touch actions")
	var drawn: Array[int]=[0]
	area.draw.connect(func(): drawn[0]+=1)
	for key in ["0/1/false","1/1/false"]:
		if not cases.has(key): continue
		var test: Array=cases[key]
		var r=area.model
		r.start(0,test[1]);r.stage=test[0];r.enter_stage()
		area.cam=float(test[2].origin)-140.0
		seat(r,float(test[2].origin)+220.0,W.FLOOR)
		var before:=drawn[0]
		area.queue_redraw();await process_frame;await process_frame
		ck(drawn[0]>before,"actual Arena paints authored room without an alternate scene")
	area.queue_free();await process_frame
	print("Optional route modules: %d checks, %d failures; %s of 128 seeds per region; %d route/slot/orientation fixtures."%[checks,issues.size(),count,cases.size()])
	quit(0 if issues.is_empty() else 1)

func tap(v,rect:Rect2) -> void:
	for active in [true,false]:
		var e:=InputEventScreenTouch.new(); e.pressed=active;e.index=0
		e.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(e)
