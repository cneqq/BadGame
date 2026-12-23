extends SceneTree
# Cover the physical touch route into the real Ice Cave arena plus alpha
# registration and reference parity for layouts that pre-date the ridge.
const PassiveFixture = preload("res://tests/fixtures/passive_draft_fixture.gd")
const Arena=preload("res://game/arena.tscn")
const World=preload("res://game/world.gd")
const Route=preload("res://game/ice_slice.gd")
const Ink=preload("res://game/ice_slice_ink.gd")
const BASELINE_ICE_ORIGIN:=435.0
const WIDTHS:=[Vector2i(1280,720),Vector2i(1600,720),Vector2i(1800,720)]
var checks:=0
var bad:=0
var redraws:=0
var context:=""

func _initialize()->void:
	call_deferred("probe")

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		if bad<=16: push_error(context+" "+what)

func saved_ice_layout(w,seed:int)->Dictionary:
	# Reference pre-basin room origin, seed draw order and old entry pad.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed,2,"badgame-map-v3"])
	var s:Dictionary=w._empty_stage()
	s.rocks.append(Rect2(268,383,100,38))
	w._add_prop(s,"ice_arch",144.0,421.0)
	w._add_prop(s,"lantern",95.0,421.0)
	w._add_prop(s,"ice_crystal",323.0,383.0)
	var x:=BASELINE_ICE_ORIGIN
	# The old terrain-reference test follows the separately selected room
	# variant but still uses the original seed/mirror/gap stream and origin.
	var replacement:=1+posmod(hash([seed,2,"extra-route-base-v2"]),2) if posmod(hash([seed,2,"extra-route-v2"]),3)==0 else -1
	var extra_index:=posmod(hash([seed,2,"extra-route-index-v2"]),2)
	for i in w._room_order(w.ICE_ROOMS.size(),rng):
		var mirrored:=rng.randi_range(0,1)!=0
		var room:Dictionary=w.ExtraRoutes.ROOMS[2][extra_index] if i==replacement else w.ICE_ROOMS[i]
		w._emit(s,room,x,mirrored,2)
		var shift:=Route.ROOMS_FROM-BASELINE_ICE_ORIGIN
		var end:float=x+w.MODULE_WIDTH
		x=maxf(end+rng.randi_range(46,102),s.terrain.insert_after(end+shift,seed,2)-shift)
	var boss_x:=x+430.0
	s.enemies.append([5,boss_x,421.0,0.0,0.0])
	w._add_prop(s,"ice_formation",x+115.0,421.0)
	w._add_prop(s,"ice_arch",boss_x,421.0)
	w._add_prop(s,"ice_crystal",boss_x-180.0,421.0)
	w._add_prop(s,"ice_crystal",boss_x+198.0,421.0)
	s.gate_x=x+760.0
	s.width=s.gate_x+120.0
	return s

func verify_reference()->void:
	var w=World.new()
	var offset:=Route.ROOMS_FROM-BASELINE_ICE_ORIGIN
	for seed in 36:
		context="seed %d"%seed
		w.generate(seed)
		var fresh:Dictionary=w._stages[2]
		var old:=saved_ice_layout(w,seed)
		var old_rooms_end:float=old.gate_x-760.0
		var path=fresh.crossing
		ck(absf(fresh.width-(path.left+path.span()+80.0))<.01 and absf(fresh.gate_x-(path.left+path.span()-92.0))<.01,"gate and map boundary match the sealed court")
		ck(absf(fresh.crossing.left-(old_rooms_end+offset+60))<.01 and fresh.crossing.broken<0.0,"hidden crossing extends instead of replacing existing rooms")
		ck(fresh.enemies.size()==old.enemies.size() and fresh.chunks.size()==old.chunks.size(),"not adding spawns or RNG calls")
		ck(fresh.rocks[0]==old.rocks[0] and fresh.props.slice(0,3)==old.props.slice(0,3),"protected entry arch, rock, crystal and lantern are unchanged")
		for data in ["rocks","scaffolds","ladders"]:
			var n:=0 if data!="rocks" else 1
			for i in range(n,old[data].size()):
				var dst:Rect2=old[data][i]
				dst.position.x+=offset
				ck(fresh[data][i]==dst,"legacy "+data+" retain indices and relative positions")
		for i:int in old.chunks.size():
			var chunk:Dictionary=fresh.chunks[i].duplicate()
			chunk.origin-=offset
			ck(chunk==old.chunks[i],"same selected rooms and mirrors")
		for i:int in old.enemies.size():
			var enemy:Array=fresh.enemies[i].duplicate()
			if old.enemies[i][1]>=old_rooms_end:
				ck(enemy[0]==World.ICE_BOSS_SPECIES and absf(enemy[1]-(path.left+path.span()*.66))<.01 and enemy[2]==Route.FLOOR+path.depth() and enemy[3]==path.left+65 and enemy[4]==path.left+path.span()-65,"boss spawns on deep floor within the two walls")
				continue
			enemy[1]-=offset
			for k in [3,4]:
				if enemy[k]>0.0: enemy[k]-=offset
			ck(enemy==old.enemies[i],"stable species, patrol bounds and Drow boss")
		for i:int in range(3,old.props.size()):
			var prop:Dictionary=fresh.props[i].duplicate()
			if old.props[i].x>=old_rooms_end:
				ck(prop.x>path.left and prop.x<path.left+path.span() and absf(prop.y-Route.FLOOR-path.depth())<.01,"arena decoration seated at bottom")
				continue
			var fixture_shift:=offset
			var x_error:=absf(float(prop.x)-fixture_shift-float(old.props[i].x))
			prop.x=old.props[i].x
			ck(x_error<=.001 and prop==old.props[i],"legacy prop art untouched")
		for i:int in range(2,old.lights.size()):
			var light:Dictionary=fresh.lights[i].duplicate()
			if old.lights[i].x>=old_rooms_end:
				ck(light.x>path.left and light.x<path.left+path.span() and light.y>Route.FLOOR+100,"arena light follows bottom decor")
				continue
			light.x-=offset
			ck(light==old.lights[i],"legacy lights follow their unchanged props")
		ck(fresh.ladders[old.ladders.size()]==Route.LOOKOUT_LADDER and fresh.scaffolds[old.scaffolds.size()]==Route.LOOKOUT,"fixed lookout deck and rail append, never replace later rooms")

func image_row(im:Image,y:int,x:int,samples:int)->int:
	var count:=0
	for k in range(x,x+samples):
		if im.get_pixel(k,y).a>=.82: count+=1
	return count

func verify_ink()->void:
	context="alpha/geometry"
	var platform:Image=Ink.BAY.get_image()
	var body:Rect2=Ink.BAY_RECT
	var ledge_y:float=Route.LOOKOUT.position.y
	var projected_row:=roundi((ledge_y-body.position.y)*platform.get_height()/body.size.y)
	ck(image_row(platform,projected_row,9,494)>475,"main deck's visible snow beam is on its collision plane")
	for toe_x in [108,228,284,404]:
		ck(image_row(platform,295,toe_x-3,6)>=5,"selected ladder/column positions are opaque above feet")
		var base_y:=body.position.y+296.0*body.size.y/300.0
		var world_x:=body.position.x+float(toe_x)*body.size.x/512.0
		ck(absf(base_y-Route.height(world_x))<=3.0,"both posts and both baked rails seat into ice")
	for t:Texture2D in [Ink.UP,Ink.DOWN,Ink.LOWER,Ink.FLAT]:
		ck(t is Texture2D and t.get_width()==512 and not t.get_image().is_empty(),"approved terrain atlas loaded")
	ck(Route.height(580.)<421.0 and Route.height(845.)<Route.height(580.) and Route.height(1120.)==421.0,"profile is a true elevated two-shoulder ridge, not a dip")
	ck(absf(Route.segment_limit(Vector2(650,370),Vector2(1010,370))-(715.0667-650.0)/360.0)<.0001,"shot crossing second rise stops at full continuous contact")
	ck(Route.segment_limit(Vector2(430,331),Vector2(1140,331))==1.0,"clear flight above both shelves")
	ck(absf(Route.segment_limit(Vector2(840,320),Vector2(840,395))-28.0/75.0)<.0001,"vertical ray hits the high ledge")

func touch(a,point:Vector2,pressed:bool,index:int=0)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=root.get_final_transform()*a.get_global_transform_with_canvas()*point
	e.pressed=pressed
	root.push_input(e,false)

func tap(a,point:Vector2,index:int=0)->void:
	touch(a,point,true,index)
	touch(a,point,false,index)

func paint(a)->void:
	a.queue_redraw()
	await process_frame
	await process_frame

func run_to(a,x:float,dt:float,grounded_only:bool=false,time:float=5.0)->bool:
	var m=a.model
	var sign_x:=signf(x-m.p.x)
	if is_zero_approx(sign_x): return true
	var control:Vector2=a.hud_control_rect("right" if sign_x>0 else "left").get_center()
	touch(a,control,true,8)
	var worst:=0.0
	var air:=0
	for i in ceili(time/dt):
		a._physics_process(dt)
		if grounded_only:
			worst=maxf(worst,absf(float(m.p.y)-Route.height(m.p.x)))
			if not m.grounded: air+=1
		if sign_x*(x-m.p.x)<=0.0: break
	touch(a,control,false,8)
	if grounded_only: ck(worst<.06 and air==0,"natural slope traversal, no slipping/falling/hidden ground")
	return sign_x*(x-m.p.x)<=0.02

func jump(a)->void:
	tap(a,a.hud_control_rect("jump").get_center(),9)

func pulse(a,sec:float,dt:float)->void:
	for i in ceili(sec/dt): a._physics_process(dt)

func purchase_blade(a)->void:
	a.model.shop.add_gold(35)
	for p in a.page_limit()+1:
		var items:Array=a.page_items()
		for i in mini(3,items.size()-a.shop_page*3):
			if items[a.shop_page*3+i].id=="edge":
				tap(a,a.item_rect(i).get_center())
				return
		tap(a,a.PAGE_RIGHT.get_center())

func reach_ice_as_player(a,hero:int,blade:bool)->void:
	a.menu()
	a.hero_unlocks.archer_unlocked=true
	a.hero_unlocks.butcher_unlocked=true
	tap(a,a.home_art.action_rect(0).get_center())
	ck(a.overlay=="heroes","touch Play opens actual hero picker")
	tap(a,a.HERO_PICK[hero].get_center())
	ck(a.model.state=="combat" and a.model.stage==0 and a.overlay=="","touch Hero starts gameplay without a shop")
	a.model.prepare_run(hero,731);a.model.begin_prepared_stage()
	# Save the combat time in earlier two zones; trigger both real gate
	# touch events and shop transitions. No direct begin_stage for the ice.
	for stage in 2:
		var m=a.model
		if stage==1:
			m.harm(m.foes.back(),10000.0)
			m.advance(1.0/60.0,0.0,false)
		m.foes.clear()
		m.p=Vector2(m.gate_x(),421.)
		m.grounded=true
		tap(a,a.hud_action_rect("gate").get_center())
		ck(PassiveFixture.on_arena(a),"Choose real passive before preparation")
		ck(m.state=="preparing" and m.pending_stage==stage+1,"gate starts ordinary next-stage preparation")
		if blade and stage==0:
			purchase_blade(a)
			ck(m.shop.bonus("damage")>0,"real blade purchase is available at the first inter-level shop")
		tap(a,a.SHOP_START.get_center())
		ck(m.state=="combat" and m.stage==stage+1,"keep playable campaign transition")
	ck(a.model.foes.size()==9 and a.model.foes[-1].style=="archer_boss","normal Ice Cave still spawns Drow and eight roamers")

func probe()->void:
	verify_reference()
	verify_ink()
	var a=Arena.instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	a.draw.connect(func(): redraws+=1)
	await process_frame
	for i in WIDTHS.size():
		var physical:Vector2i=WIDTHS[i]
		var dt:=1.0/120.0 if i==1 else 1.0/60.0
		context="UI %d×%d"%[physical.x,physical.y]
		root.size=physical
		await paint(a)
		var visible:=root.get_visible_rect()
		a.layout_view(visible,visible if i==0 else visible.grow_individual(-108,-11,-13,-10))
		reach_ice_as_player(a,[2,1,0][i],i==2)
		var m=a.model
		m.foes.clear() # isolate movement from the first seeded engagement
		ck(run_to(a,224.0,dt,true),"preserved entry walk before first rock")
		jump(a)
		ck(not m.grounded and m.v.y<0.,"can jump at the unchanged first ice rock")
		ck(run_to(a,421.0,dt),"passes real entry rock using the controls")
		pulse(a,.24,dt)
		ck(m.grounded and absf(float(m.p.y)-421.)<.08,"entry landing is unchanged")
		ck(run_to(a,584.0,dt,true) and absf(float(m.p.y)-393.)<.08,"first walkable shelf visibly rises 28 above entry")
		await paint(a)
		ck(run_to(a,840.0,dt,true) and absf(float(m.p.y)-348.)<.08,"the second ramp climbs naturally onto the high shelf")
		await paint(a)
		ck(run_to(a,1137.0,dt,true) and absf(float(m.p.y)-421.)<.08,"long easy descent reaches old-height ice")
		ck(run_to(a,Route.LOOKOUT_LADDER.get_center().x,dt,true),"return up the elongated slope to the optional lookout")
		ck(m.ascent_candidate()==Route.LOOKOUT_LADDER,"baked ladder starts on the high ledge")
		jump(a)
		ck(m.climbing,"touch activates actual climb")
		pulse(a,.82,dt)
		ck(m.grounded and absf(float(m.p.y)-Route.LOOKOUT.position.y)<.06,"land on the visible lookout scaffold over the cliff")
		ck(run_to(a,888.0,dt),"ordinary walk across the lookout")
		await paint(a)
		var down:Rect2=a.hud_control_rect("drop")
		ck(a.at(down.get_center())=="drop","optional lookout exposes down action")
		tap(a,down.get_center())
		ck(m.dropping_through and not m.grounded,"drop starts only through the supported scaffold")
		pulse(a,.75,dt)
		ck(m.grounded and absf(float(m.p.y)-348.)<.06,"drop falls onto real upper glacier shelf, not legacy y421")
		ck(run_to(a,1141.0,dt,true),"optional lookout returns to the ordinary exit")
		await paint(a)
	ck(redraws>=9,"real scene painted all mobile fixtures")
	a.queue_free()
	await process_frame
	print("Ice Ridge: %d checks, %d failures, %d canvas frames." %[checks,bad,redraws])
	quit(0 if bad==0 else 1)
