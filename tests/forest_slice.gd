extends SceneTree
# Drive the actual mobile scene/menu/input. Test-only HP protection keeps the
# geometry fixtures independent of the random room fights.
const Run:=preload("res://game/run_model.gd")
const Route:=preload("res://game/forest_slice.gd")
const STEP:=1.0/60.0
var failures:=PackedStringArray()
var frames:=0
var draws:=0

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,what:String) -> void:
	if not ok:
		failures.append(what)
		if failures.size()<12: push_error(what)

func input(view,point:Vector2,down:bool,number:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=number
	ev.position=view.get_global_transform_with_canvas()*point
	ev.pressed=down
	view._input(ev)

func button(view,key:String,down:bool=true,number:int=0) -> void:
	input(view,view.layout.rect_for(key).get_center(),down,number)

func click(view,target:Rect2) -> void:
	input(view,target.get_center(),true)
	input(view,target.get_center(),false)

func step(view,count:int) -> void:
	for i in range(count):
		view._physics_process(STEP)
		frames+=1

func enter(view,hero:int) -> void:
	view.menu()
	click(view,view.home_art.action_rect(0))
	click(view,view.HERO_PICK[hero])
	var run=view.model
	ck(run.state=="preparing","normal store opens before the level")
	click(view,view.SHOP_START)
	ck(run.state=="combat" and run.stage==0 and run.hero==hero and run.p==Vector2(130,421),"menu/hero/shop opens actual plains")
	run.immunity=300.0

func travel(view,x:float,direction:int,mode:String) -> void:
	var run=view.model
	var key:="right" if direction==1 else "left"
	button(view,key,true,1)
	var visited:=false
	for _i in range(330):
		if (run.p.x-x)*direction>=0.0: break
		step(view,1)
		if mode=="ground":
			ck(run.grounded and absf(run.p.y-run.floor_y_at(run.p.x))<.035,"player's feet lost contact on walkable slope")
		if mode=="deck":
			ck(run.grounded and absf(run.p.y-Route.DECK.position.y)<.035,"split upper route")
		if absf(run.p.y-Route.BOTTOM)<.04: visited=true
	button(view,key,false,1)
	ck((run.p.x-x)*direction>=0.0,"failed to cross route")
	if mode=="ground" and ((direction==1 and x>Route.UP_TO) or direction==-1):
		ck(visited,"lower crossing skipped ravine floor")

func climb(view) -> void:
	button(view,"jump")
	button(view,"jump",false)
	step(view,46)
	ck(view.model.grounded and is_equal_approx(view.model.p.y,Route.DECK.position.y),"jump should climb from the near sloped foothold")

func lower_fight(view) -> void:
	var run=view.model
	# This fixture measures ground occlusion, not intercepted shots from random loot.
	run.loot.objects.clear()
	var foe: Dictionary=run.foes[0]
	run.foes.assign([foe])
	foe.x=785.0
	foe.y=Route.BOTTOM
	foe.home=foe.x
	foe.home_y=foe.y
	foe.hover=0.0
	foe.speed=0.0
	foe.cooldown=30.0
	foe.rooted=10.0
	var hp:float=foe.hp
	# Button-launched projectiles are below old y=421 here.
	ck(run.p.y==Route.BOTTOM and run.p.x>645.0 and run.p.x<710.0,"archer fixture not in lower corridor")
	ck(run.clear_line(Vector2(650,433),Vector2(790,433)),"old flat floor still blocks valid line")
	ck(not run.clear_line(Vector2(650,452),Vector2(960,452)),"uphill dirt must still block shots")
	button(view,"attack")
	step(view,45)
	button(view,"attack",false)
	ck(foe.hp<hp,"archer arrow below old floor disappears before hitting a creep")

func creep_ground(run) -> void:
	var e:Dictionary=run.foes[0]
	e.x=452.0
	e.y=Route.FLOOR
	e.home=705.0
	e.speed=260.0
	e.rooted=0.0
	e.falling=false
	for goal in [999.0,454.0]:
		for i in range(145):
			run.foe_walk(e,goal,STEP)
			ck(absf(e.y-run.floor_y_at(e.x))<.035 and not e.falling,"walking enemy floated, snagged, or fell on a slope")
		ck(absf(e.x-goal)<2.0,"creep walker cannot cross the full depression")

func exercise() -> void:
	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_physics_process(false)
	view.set_process(false)
	view.soundscape.set_muted(true)
	view.hero_unlocks.archer_unlocked=true
	view.hero_unlocks.butcher_unlocked=true
	view.draw.connect(func(): draws+=1)
	for hero in [0,1,2]:
		enter(view,hero)
		var run=view.model
		travel(view,1008.0,1,"ground")
		travel(view,400.0,-1,"ground")
		if hero==0:
			run.shop.add_gold(100)
			ck(run.shop.buy("boots"),"fast hunter fixture has boots")
		travel(view,574.0,1,"ground") # Several pixels off centre on the slope.
		ck(absf(run.p.y-Route.LEFT_LADDER.end.y)>1.0,"did not exercise off-centre ascent")
		climb(view)
		travel(view,887.0,1,"deck")
		var signal_draw:=draws
		view.queue_redraw()
		await process_frame
		await process_frame
		ck(draws>signal_draw,"actual watchtower scene did not render")
		button(view,"drop")
		button(view,"drop",false)
		step(view,70)
		ck(run.grounded and absf(run.p.y-run.floor_y_at(run.p.x))<.035,"down lands exactly on visible exit slope")
		travel(view,721.0,-1,"local")
		climb(view)
		button(view,"drop")
		button(view,"drop",false)
		step(view,70)
		ck(run.p.y==Route.BOTTOM,"watchtower quick exit to ravine floor")
		if hero==1:
			travel(view,660.0,-1,"local")
			travel(view,680.0,1,"local")
			lower_fight(view)
		if hero==2: creep_ground(run)
	view.queue_free()
	await process_frame
	print("Forest slice: ",frames," normal touch physics steps, ",draws," real draws, three heroes, climb/drop and low archer shot; ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
