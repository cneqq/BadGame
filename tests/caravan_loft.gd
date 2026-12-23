extends SceneTree
const Run:=preload("res://game/run_model.gd")
const World:=Run.World
const Loft:=World.CaravanLoft
const Loot:=World.LootProps
const DT:=1.0/60
var checks:=0
var failures:=0
func ck(passwd:bool,what:String) -> void:
	checks+=1
	if not passwd:
		failures+=1
		if failures<=14: push_error(what)
func _initialize() -> void: call_deferred("go")

func layout_checks(w,seed_value:int,mirrors:Dictionary) -> bool:
	# Reference the ordinary room and loot rolls, independent of the loft add-on.
	var n:=RandomNumberGenerator.new()
	n.seed=hash([seed_value,3,"badgame-map-v3"])
	var base:Dictionary=w._make_night_stage(n)
	var plan:=Loot.plan(w,3,base)
	var s:Dictionary=w._stages[3]
	var room:Dictionary=s.chunks[2]
	var present:bool=s.loot.size()==4
	for field in ["rocks","enemies","chunks","width","gate_x"]:
		ck(s[field]==base[field],"unchanged main route, enemies and boss court: "+field)
	for field in ["scaffolds","ladders","props","lights"]:
		var size:int=base[field].size()
		ck(s[field].slice(0,size)==base[field],"all prior geometry and decorations survive: "+field)
		var extra:int={"scaffolds":1,"ladders":1,"props":3,"lights":1}[field]
		ck(s[field].size()==size+(extra if present else 0),"only the authored optional layer is added: "+field)
	ck(plan.size()==3 and plan[0]==s.loot[0] and plan[1]==s.loot[1],"unchanged epic chest and ordinary crate with their exact rolled positions and payouts")
	if not present:
		ck(s.loot==plan,"untouched barrels for all other cases")
		return false
	ck(room.id=="last_caravan","only the late night caravan gets a loft")
	mirrors.get_or_add(room.mirrored,seed_value)
	var a:Dictionary=s.loot[2]
	var b:Dictionary=s.loot[3]
	var deck:Rect2=s.scaffolds[-1]
	var rung:Rect2=s.ladders[-1]
	var old:Dictionary=plan[2].duplicate(true)
	old.foot=a.foot;old.site=Loft.ID
	ck(a==old and b.id==3 and b.site==Loft.ID and b.gold==0 and b.state=="ready","move the rolled ordinary barrel and add exactly one valueless partner")
	var dist:float=a.foot.distance_to(b.foot)
	ck(dist>Loot.SIZES[Loot.BARREL].x and dist<=Loot.BLAST,"sprites do not touch and chain is in gameplay range")
	ck(is_equal_approx(a.foot.y,deck.position.y) and is_equal_approx(b.foot.y,deck.position.y),"same visible upper footing")
	ck(is_equal_approx(rung.end.y,World.FLOOR) and is_equal_approx(rung.position.y,deck.position.y),"ladder spans exactly floor to deck")
	ck(deck.end.x<s.enemies[-1][1]-510.0,"loft never encroaches on the boss yard")
	for obj in [a,b]:
		var rect:=Rect2(Vector2(obj.foot)-Vector2(18.5,46),Loot.SIZES[Loot.BARREL])
		ck(deck.grow(-1.0).has_point(Vector2(obj.foot)+Vector2(0,2)) and absf(rung.get_center().x-obj.foot.x)>=70,"proper deck and unobstructed dismount")
		for solid in s.rocks+s.scaffolds+s.ladders:
			ck(not rect.intersects(solid),"barrel is not buried in geometry")
		for o in [s.loot[0],s.loot[1]]:
			ck(absf(o.foot.x-obj.foot.x)>=Loot.GEOMETRY_REACH,"unchanged reward spacing except for barrel partner")
	return true

func walk(r,x:float) -> bool:
	for i in range(160):
		if absf(r.p.x-x)<.05: return true
		var axis:=clampf((x-float(r.p.x))/(Run.PLAYER_SPEEDS[r.hero]*DT),-1,1)
		r.move(DT,axis,0)
	return false

func tap(v,rect:Rect2) -> void:
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down;e.index=0;e.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(e)

func room_scene(seed_value:int) -> void:
	var v=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(v)
	v.set_process(false);v.set_physics_process(false);v.soundscape.set_muted(true)
	tap(v,v.home_art.action_rect(0));tap(v,v.HERO_PICK[0]);tap(v,v.SHOP_START)
	ck(v.model.state=="combat","actual title menu and shop enter combat")
	var draws:Array[int]=[0]
	v.draw.connect(func():draws[0]+=1)
	for hero in range(3):
		# Fixture chooses the biome + seed and seats our unarmed hero at the
		# near end of the optional room; traversal and touch actions are real.
		var r=v.model
		r.start(hero,seed_value);r.stage=3;r.enter_stage()
		var boss:Dictionary=r.foes[-1]
		ck(boss.is_boss and not r.near_gate(),"night boss still present")
		r.foes.clear()
		var deck:Rect2=r.scaffolds()[-1]
		var rung:Rect2=r.ladders()[-1]
		var room:Dictionary=r.world.chunks(3)[2]
		var base:float=r.world._at(room.origin,177.0,room.mirrored)
		var far:float=r.world._at(room.origin,487.0,room.mirrored)
		r.p=Vector2(base,World.FLOOR);r.v=Vector2.ZERO;r.grounded=true
		ck(walk(r,far) and walk(r,base) and r.p.y==World.FLOOR,"ground bypass in both directions without climbing or buying gear")
		ck(walk(r,rung.get_center().x),"ground approach reaches ladder")
		tap(v,v.hud_control_rect("jump"))
		for i in range(160): r.move(DT,0.0,0.0)
		ck(r.grounded and is_equal_approx(r.p.y,deck.position.y),"real touch climb reaches loft")
		var a:Dictionary=r.loot.objects[-2]
		var b:Dictionary=r.loot.objects[-1]
		ck(walk(r,a.foot.x) and walk(r,b.foot.x) and r.p.y==deck.position.y,"both barrels approachable by each hero without gear")
		ck(r.clear_line(Loot.middle(a),Loot.middle(b)) and r.clear_line(Loot.middle(b),Loot.middle(a)),"chain unobstructed both directions in actual combat scene")
		v.cam=deck.get_center().x-480
		var before:=draws[0]
		v.queue_redraw();await process_frame;await process_frame
		ck(draws[0]>before,"real battlefield draws the optional platform")
		tap(v,v.hud_control_rect("drop"))
		for i in range(120): r.move(DT,0.0,0.0)
		ck(r.grounded and r.p.y==World.FLOOR and walk(r,base),"touch drop can rejoin ground, no jump items or trapped player")
		# Isolate placement from how an attack arrives. Arm only the first
		# upper barrel via its normal contact handler, then walk underneath.
		r.loot.melee(r,Loot.middle(a)-Vector2(12,0),1,0,15,12)
		ck(a.state=="live" and b.state=="ready","a real warning can start on the loft without blocking the lower route")
		var hp:float=r.hp
		var gold:int=r.shop.gold
		for i in range(185):
			var axis:=clampf((far-float(r.p.x))/(Run.PLAYER_SPEEDS[r.hero]*DT),-1,1)
			r.advance(DT,axis,false)
		ck(r.grounded and r.p.y==World.FLOOR and absf(r.p.x-far)<.06 and r.state=="combat","lower bypass remains fully open while the loft is active")
		ck(a.state=="spent" and r.hp==hp and r.shop.gold==gold,"upper effect neither hits the lower route nor awards gold")
	v.queue_free();await process_frame

func go() -> void:
	var w=World.new()
	var mirrors:Dictionary={}
	var used:=0
	for sd in 256:
		w.generate(sd)
		if layout_checks(w,sd,mirrors): used+=1
		var first:Array=w.loot_props(3).duplicate(true)
		w.generate(sd)
		ck(w.loot_props(3)==first,"same seed fully reproduces loft and existing loot")
	ck(used>=10 and used<=95 and mirrors.size()==2,"loft is optional and appears in both orientations")
	for sd:int in mirrors.values(): await room_scene(sd)
	print("Caravan loft: ",checks," checks, ",failures," failures; ",used,"/256 seeds (example mirrors: ",mirrors,").")
	quit(0 if failures==0 else 1)
