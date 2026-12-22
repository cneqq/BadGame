extends SceneTree
# Move at 60 Hz through the normal arena entry/input paths, no synthetic collision calls.
const Run=preload("res://game/run_model.gd")
const Layout=preload("res://game/control_layout.gd")
const DT=1.0/60
var errors:Array[String]=[]
var contacts:=0
var multi_tier:=0
func _initialize(): call_deferred("exercise")
func check(ok:bool,msg:String):
	if not ok:
		errors.append(msg)
		push_error(msg)
func touch(a,id:int,where:Vector2,pressed:bool):
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=a.get_global_transform_with_canvas()*(where)
	event.pressed=pressed
	a._input(event)
func tap(a,id:int,where:Vector2):
	touch(a,id,where,true)
	touch(a,id,where,false)
func key(a,code:int,echo:bool=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	e.echo=echo
	a._input(e)
func tick(a,count:int):
	for i in range(count): a._physics_process(DT)
func stand(m,x:float,y:float):
	m.p=Vector2(x,y)
	m.v=Vector2.ZERO
	m.grounded=true
	m.climbing=false
	m.ascent_rail=Rect2()
	m.dropping_through=false
func landed_under(m,pt:Vector2)->float:
	var target:float=m.floor_y_at(pt.x)
	for support in m.rocks()+m.scaffolds():
		if support.position.y>pt.y+0.5 and pt.x+Run.PLAYER_HALF>support.position.x+.02 and pt.x-Run.PLAYER_HALF<support.end.x-.02:
			target=minf(target,support.position.y)
	return target
func old_layout(a):
	var path:="user://v10-ladder-layout-regression.cfg"
	var cfg:=ConfigFile.new()
	cfg.set_value("layout","version",1)
	cfg.set_value("positions","climb_up",Vector2(30,300))
	cfg.set_value("positions","climb_down",Vector2(210,361))
	cfg.set_value("positions","jump",Vector2(580,352))
	check(cfg.save(path)==OK,"control migration fixture saved")
	var test=Layout.new()
	test.setup(a.CONTROLS,path)
	check(test.rect_for("drop").position==Vector2(210,361) and test.rect_for("climb_up")==Rect2() and test.rect_for("climb_down")==Rect2() and test.rect_for("jump").position==Vector2(580,352),"old layout: reuse lower button, retire upper, preserve jump")
	check(test.save_layout()==OK,"save migrated custom layout")
	var restored:=ConfigFile.new()
	check(restored.load(path)==OK and restored.has_section_key("positions","drop") and not restored.has_section_key("positions","climb_up") and not restored.has_section_key("positions","climb_down"),"save only new actions")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func exercise():
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.soundscape.set_muted(true)
	a.hero_unlocks.archer_unlocked=true
	a.set_physics_process(false)
	a.set_process(false)
	old_layout(a)
	var m=a.model
	var down:Vector2=a.layout.rect_for("drop").get_center()
	var jump:Vector2=a.layout.rect_for("jump").get_center()
	var right:Vector2=a.layout.rect_for("right").get_center()
	for hero in [0,1]:
		a.menu()
		tap(a,0,a.home_art.action_rect(0).get_center())
		tap(a,0,a.HERO_PICK[hero].get_center())
		tap(a,0,a.GUIDEBACK.get_center())
		check(m.state=="combat" and m.hero==hero,"real menu enters chosen hero")
		m.world.generate(27)
		for st in [0,1,2]:
			m.stage=st
			m.enter_stage()
			m.foes.clear()
			check(a.at(down)=="" and a.layout.rect_for("climb_up")==Rect2() and a.layout.rect_for("climb_down")==Rect2(),"no climb pad or ground drop")
			var rail:Rect2=m.ladders()[0]
			for l in m.ladders():
				if absf(l.end.y-Run.FLOOR)<.01:
					rail=l
					break
			var x:float=rail.get_center().x
			stand(m,x-30,Run.FLOOR)
			touch(a,7,right,true)
			tick(a,16)
			touch(a,7,right,false)
			check(m.p.x>x+25 and m.grounded and m.p.y==Run.FLOOR and not m.climbing,"walk past rail on ground")
			stand(m,x,rail.end.y)
			tap(a,0,jump)
			tick(a,8)
			check(m.climbing and m.p.y<rail.end.y-15 and m.p.y>rail.position.y and a.at(down)=="drop","mid-rail contextual down enabled")
			key(a,KEY_S)
			tick(a,1)
			check(m.dropping_through and not m.climbing and m.v.y>0 and a.at(down)=="","keyboard lets go of rail; no airborne button")
			tick(a,60)
			check(m.grounded and absf(m.p.y-Run.FLOOR)<.01 and not m.dropping_through,"no sticky regrab")
			for rung in m.ladders():
				x=rung.get_center().x
				stand(m,x,rung.end.y)
				if hero==0: tap(a,0,jump)
				else: key(a,KEY_SPACE)
				tick(a,90)
				check(absf(m.p.y-rung.position.y)<.02 and m.grounded and not m.climbing,"reaches exactly first target deck st=%s rail=%s" % [st,rung])
				check(a.at(down)=="drop","context button on wooden deck")
				var next:=landed_under(m,m.p)
				if next<Run.FLOOR: multi_tier+=1
				touch(a,2,down,true)
				tick(a,105)
				# Repeating a held key cannot re-trigger a drop either.
				key(a,KEY_DOWN,true)
				tick(a,15)
				check(absf(m.p.y-next)<.05 and m.grounded,"held down stopped at next surface st=%s current=%s next=%s got=%s" % [st,rung,next,m.p])
				touch(a,2,down,false)
				contacts+=1
			for r in m.rocks():
				stand(m,r.get_center().x,r.position.y)
				check(a.at(down)=="" and not m.drop_one_level(),"rocks are solid")
				tap(a,2,down)
				tick(a,2)
				check(absf(m.p.y-r.position.y)<.01 and m.grounded,"no accidental drop on rock")
	check(contacts>25 and multi_tier>=4,"traversed real overlapping tiers")
	print("BADGAME v10 LADDER/DROP: ",contacts," ladders and ",multi_tier," intermediate landings; ",errors)
	quit(0 if errors.is_empty() else 1)
