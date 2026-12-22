extends SceneTree
# Drive the actual mobile scene from main menu through the existing first
# portal and inter-level shop. First-stage combat is removed for the test,
# but that stage's terrain, controls and normal portal remain in place.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Run:=preload("res://game/run_model.gd")
const Route:=preload("res://game/cave_slice.gd")
const Ink:=preload("res://game/cave_slice_ink.gd")
const Wood:=preload("res://game/regional_wood.gd")
const STEP:=1.0/60
var fails:=0
var ticks:=0
var draws:=0

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,what:String) -> void:
	if not ok:
		fails+=1
		if fails<12: push_error(what)

func input(view,rect:Rect2,on:bool,finger:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=finger
	ev.position=view.get_global_transform_with_canvas()*rect.get_center()
	ev.pressed=on
	view._input(ev)

func tap(view,rect:Rect2) -> void:
	input(view,rect,true)
	input(view,rect,false)

func btn(view,key:String,on:bool,finger:int=1) -> void:
	input(view,view.layout.rect_for(key),on,finger)

func step(view,n:int=1) -> void:
	for i in range(n):
		view._physics_process(STEP)
		ticks+=1

func travel(view,x:float,direction:int,mode:String) -> void:
	var run=view.model
	var button:="right" if direction>0 else "left"
	btn(view,button,true)
	var floor_hits:=0
	var work_hits:=0
	var from:float=run.p.x
	for i in range(2400):
		if (run.p.x-x)*direction>=0.0: break
		var prev:float=run.p.x
		step(view)
		match mode:
			"first_level":
				if absf(run.p.x-prev)<.025 and run.grounded: tap(view,view.layout.rect_for("jump"))
			"floor":
				ck(run.grounded and absf(run.p.y-run.floor_y_at(run.p.x))<.04,"cave walker lost the slope or crossed above it")
				if absf(run.p.y-Route.BOTTOM)<.04: floor_hits+=1
				if absf(run.p.y-Route.TERRACE)<.04: work_hits+=1
			"lower_bridge":
				ck(run.grounded and absf(run.p.y-Route.LOWER_DECK.position.y)<.04,"lower ledge has a gap")
			"upper_bridge":
				ck(run.grounded and absf(run.p.y-Route.UPPER_DECK.position.y)<.04,"upper ledge has a gap")
	btn(view,button,false)
	ck((run.p.x-x)*direction>=0.0,"path timed out: "+mode)
	if mode=="floor" and ((from<Route.DOWN_TO and x>Route.UP_FROM) or (from>Route.UP_FROM and x<Route.DOWN_TO)):
		ck(floor_hits>=20 and work_hits>=20,"differently elevated flat levels must both be playable")

func climb(view,y:float) -> void:
	tap(view,view.layout.rect_for("jump"))
	step(view,72)
	ck(view.model.grounded and absf(view.model.p.y-y)<.04,"same Jump button has not reached cave rung's deck")

func drop(view,y:float) -> void:
	var rect:Rect2=view.layout.rect_for("drop")
	ck(view.at(rect.get_center())=="drop","show contextual down on the cave deck")
	tap(view,rect)
	step(view,68)
	ck(view.model.grounded and absf(view.model.p.y-y)<.04,"contextual drop must settle on next surface only")

func foot(label:String, art: Texture2D,r:Rect2,cut:int,anchor:float) -> void:
	var img:=art.get_image()
	var images: Dictionary={}
	var extra:=Ink.foot_extension(art,r,cut,anchor)
	var max_gap:=-INF
	var samples:=0
	for col in range(img.get_width()):
		var end:=Ink.last_foot_pixel(img,col,cut)
		if end<0: continue
		var x:=r.position.x+(float(col)+.5)/img.get_width()*r.size.x
		var y:=anchor if is_equal_approx(anchor,Route.LOWER_DECK.position.y) else Route.height(x)
		var prev:=r.position.y+(float(end)+.5)/img.get_height()*r.size.y
		var achieved:=prev+extra*(float(end)+.5-cut)/(img.get_height()-cut)
		max_gap=maxf(max_gap,Ink.opaque_top(x,y,images)-achieved)
		samples+=1
	ck(samples>=26 and max_gap<=.20 and extra<=12.0,"opaque base is not seated: %s (%s)"%[label,max_gap])
	print(label,": ",samples," columns; visible gap ",snappedf(max_gap,.01)," px")

func art_and_topology(run) -> void:
	var images:Dictionary={}
	for i in range(120):
		var x:=Route.DOWN_FROM+i*(Route.UP_TO-Route.DOWN_FROM)/119.0
		ck(absf(Ink.opaque_top(x,Route.height(x),images)-Route.height(x))<=1.55,"cave crest is away from exact foot plane")
	ck(Route.DOWN_TO<Route.CUT_FROM and Route.CUT_TO<Route.UP_FROM and Route.TERRACE>Route.FLOOR and Route.TERRACE<Route.BOTTOM,
		"working terrace must separate the two downhill ramps")
	ck(Route.LOWER_DECK.position.x<Route.UPPER_DECK.position.x and Route.LOWER_DECK.end.x<Route.UPPER_DECK.end.x,
		"mine decks are staggered, not vertically stacked duplicates")
	ck(Run.World.Cave.height(Ink.CART_RECT.get_center().x)==Route.TERRACE and absf(Ink.CART_RECT.end.y-Route.TERRACE)<3.0,
		"cart has to sit on the first terrace")
	ck(is_equal_approx(Ink.coverage(Route.ROOMS_FROM),.5) and Ink.coverage(Ink.BLEND_FROM)==1.0 and Ink.coverage(Ink.BLEND_TO)==0.0,"smooth flat seam extends into legacy cave")
	for p in run.world.chunks(1):
		ck(p.origin>=Route.ROOMS_FROM,"generated rooms should start after pilot")
	for rail in Route.LADDERS:
		var n:=maxi(1,roundi(rail.size.y/46.0))
		var r:=Wood.ladder_rect(rail,n-1,n)
		foot("ladder x %.0f"%rail.get_center().x,Ink.RUNGS.ladder_bottom,r,Ink.LADDER_CUT,rail.end.y)
	for brace in Route.BRACES:
		foot("brace x %.0f"%float(brace[0]),Ink.FOOT,Route.support_rect(brace[0],brace[1]),
			Ink.BRACE_CUT,Route.support_base(brace[0],brace[1]))
	var fixtures:=0
	for p in run.props():
		if p.sprite!="prop_lantern" or p.x<420.0 or p.x>=Route.ROOMS_FROM: continue
		var paired:=false
		for source in run.world.lights(1):
			if source.x==p.x+1.0 and source.y==p.y-16.0: paired=true
		ck(paired,"decor fixture missing the production light source")
		fixtures+=1
	ck(fixtures==6,"light reaches the cave floor, both decks and both slopes")
	ck(run.foes.size()==13 and run.foes.back().style=="seeker_boss" and run.world.chunks(1).size()==4,"authored terrace preserves the original nine encounters, three optional extras, and one separate boss")

func combat_clearance(view) -> void:
	var run=view.model
	var e:Dictionary=run.foes[0]
	run.foes.assign([e])
	e.x=755.0
	e.y=Route.BOTTOM
	e.home=e.x
	e.home_y=e.y
	e.hover=0.0
	e.cooldown=30.0
	e.speed=0.0
	e.rooted=10.0
	e.alert=false
	run.face=-1
	var before:float=e.hp
	ck(run.clear_line(Vector2(777,443),Vector2(843,443)),"clear bow corridor below old floor")
	ck(not run.clear_line(Vector2(775,462),Vector2(1045,462)),"raised exit bank blocks low projectiles")
	btn(view,"attack",true)
	step(view,46)
	btn(view,"attack",false)
	ck(e.hp<before,"ordinary shot hits inside the lower section")
	e.x=Route.DOWN_FROM-14.0
	e.y=Route.height(e.x)
	e.home=760.0
	e.rooted=0.0
	e.speed=240.0
	e.falling=false
	# This checks terrain traversal, not phasing through a stationary hero.
	run.p=Vector2(130,run.floor_y_at(130.0))
	for goal in [1113.0,430.0]:
		for i in range(195):
			run.foe_walk(e,goal,STEP)
			ck(absf(e.y-run.floor_y_at(e.x))<.04 and not e.falling,"ground enemy does not float on the mine slopes")
		ck(absf(e.x-goal)<2.0,"ground enemy can leave the basin")

func exercise() -> void:
	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_physics_process(false)
	view.set_process(false)
	view.soundscape.set_muted(true)
	view.hero_unlocks.archer_unlocked=true
	view.draw.connect(func(): draws+=1)
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[1])
	tap(view,view.SHOP_START)
	var run=view.model
	ck(run.stage==0 and run.state=="combat" and run.hero==1,"main menu and first shop route")
	run.foes.clear()
	travel(view,run.gate_x()-40.0,1,"first_level")
	tap(view,view.GATE)
	ck(PassiveFixture.on_arena(view),"Choose real passive before preparation")
	ck(run.pending_stage==1 and run.state=="preparing","real portal opens existing inter-level shop")
	tap(view,view.SHOP_START)
	ck(run.stage==1 and run.state=="combat" and run.p==Vector2(130,421),"real shop enters cave")
	run.immunity=300
	art_and_topology(run)
	travel(view,1114.0,1,"floor")
	travel(view,852.0,-1,"floor")
	climb(view,Route.UPPER_DECK.position.y)
	travel(view,730.0,-1,"upper_bridge")
	drop(view,Route.LOWER_DECK.position.y)
	drop(view,run.floor_y_at(run.p.x))
	travel(view,628.0,-1,"floor")
	climb(view,Route.LOWER_DECK.position.y)
	travel(view,730.0,1,"lower_bridge")
	climb(view,Route.UPPER_DECK.position.y)
	travel(view,852.0,1,"upper_bridge")
	drop(view,Route.BOTTOM)
	combat_clearance(view)
	var after:=draws
	for cam in [30.0,419.0,910.375,1172.0]:
		view.cam=cam
		view.queue_redraw()
		await process_frame
		await process_frame
	ck(draws>=after+4,"actual cave scene draw: entrance, both bridge levels, seam, and legacy rooms")
	view.queue_free()
	await process_frame
	print("Cave slice: ",ticks," touch steps, ",draws," live draws, both routes, portal + shopping + low shot; ",fails," failures.")
	quit(0 if fails==0 else 1)
