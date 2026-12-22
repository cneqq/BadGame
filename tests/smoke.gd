extends SceneTree
var errors: Array[String] = []
const RUN = preload("res://game/run_model.gd")

func check(yes: bool,msg: String) -> void:
	if not yes: errors.append(msg); push_error(msg)

func _initialize() -> void:
	call_deferred("test_all")

func finger(view, id: int, pos: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = id; ev.position = pos; ev.pressed = down
	view._input(ev)

func tap(view, pos: Vector2) -> void:
	finger(view,1,pos,true)
	finger(view,1,pos,false)

func drive(r, max_frames: int) -> int:
	for frame in range(max_frames):
		if r.state != "combat": return frame
		var nearest = null
		for e in r.foes:
			if nearest == null or absf(e.x-r.p.x)<absf(nearest.x-r.p.x): nearest = e
		if nearest == null: return frame
		var d: float = nearest.x-r.p.x
		var axis := 0.0
		if absf(d)>78 or signf(d)!=r.face: axis=signf(d)
		if r.grounded:
			for rock in RUN.ROCKS:
				var entry: float = rock.position.x if d > 0 else rock.end.x
				var distance: float = (entry-r.p.x)*signf(d)
				if axis!=0 and distance>0 and distance<45 and r.p.y>rock.position.y+2:
					r.jump()
		if absf(d)<145:
			r.ability(0)
			r.ability(1)
		if r.points > 0: r.upgrade(1)
		r.advance(1.0/60,axis,true)
	return max_frames

func test_all() -> void:
	var g = load("res://game/arena.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var r = g.model
	check(r.state=="menu", "fresh start is the blank menu")
	tap(g,Vector2(490,309))
	check(g.overlay=="settings", "settings opens directly")
	tap(g,Vector2(490,218))
	check(g.opaque_controls, "settings changes control style")
	tap(g,Vector2(490,309))
	tap(g,Vector2(490,218))
	check(r.state=="combat" and r.foes.size()==5, "play goes straight to exactly 5 enemies")
	check(r.max_hp==680 and r.max_mana==279, "exact hero baseline")
	for i in range(5):
		check(r.foes[i].max_hp==RUN.STATS.NEUTRALS[i].hp and r.foes[i].max_mana==RUN.STATS.NEUTRALS[i].mana, "neutral reference %d" % i)
	var rock: Rect2=RUN.ROCKS[0]
	finger(g,3,Vector2(153,482),true)
	for t in range(75): g._physics_process(1.0/60)
	check(absf(r.p.x-(rock.position.x-RUN.PLAYER_HALF))<0.03 and r.p.y==RUN.FLOOR,"rock blocks horizontal movement")
	finger(g,4,Vector2(620,479),true)
	for t in range(20): g._physics_process(1.0/60)
	check(r.p.x>rock.position.x+23 and r.p.y<rock.position.y,"second finger jumps while holding move")
	finger(g,4,Vector2(620,479),false)
	finger(g,3,Vector2(153,482),false)
	for t in range(85): g._physics_process(1.0/60)
	check(r.grounded and absf(r.p.y-rock.position.y)<0.02,"land on and stay atop the physical rock")
	var mana: float = r.mana
	tap(g,Vector2(716,480))
	check(absf(r.mana-(mana-30.0))<0.02 and r.fury>0,"Азарт consumes mana and buffs hero")
	tap(g,Vector2(798,480))
	check(absf(r.mana-(mana-95.0))<0.02 and r.marks.size()==1,"Метка consumes mana and telegraphs")
	var now: float = r.elapsed
	tap(g,Vector2(921,35))
	for t in range(12): g._physics_process(1.0/60)
	check(g.overlay=="pause" and r.elapsed==now,"pause freezes simulation")
	tap(g,Vector2(490,218))
	check(g.overlay=="","manual resume")
	r.mana = 0.0; r.cooldowns[0] = 0.0; r.fury = 0.0
	r.ability(0)
	check(r.fury==0 and r.mana_flash>0,"not enough mana means no cast")
	for seed_number in range(3):
		r.start()
		r.rng.seed = seed_number+57
		var frames:=drive(r,15000)
		print("clear seed ",seed_number,": ",r.state,", frames=",frames,", kills=",r.kills,", health=",r.hp)
		check(r.state=="won" and r.kills==5 and r.level>=3 and r.skill_ranks[1]>1, "full playable field with upgrades, seed %d" % seed_number)
	r.start()
	r.hp = 5.0
	r.p.x=500.0
	for tick in range(400): r.advance(1.0/60,0.0,false)
	check(r.state=="lost","neutral can kill the hero")
	tap(g,Vector2(490,309))
	check(r.state=="menu","return to blank menu")
	tap(g,Vector2(490,218))
	check(r.state=="combat" and r.kills==0 and r.foes.size()==5 and r.level==1,"clean restarted run")
	print("BADGAME ALPHA ACCEPTANCE: ",errors)
	quit(1 if not errors.is_empty() else 0)
