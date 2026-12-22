extends SceneTree
# Drive the same touch controls and physics method as a phone. Preserve generated
# terrain; park ordinary same-stage combatants on the quiet starting pad.
const Run:=preload("res://game/run_model.gd")
const Contact:=preload("res://game/creep_contact.gd")
const DT:=1.0/60.0
class DashProbe extends Run:
	var dashing:=false
	func gear_dash_active()->bool: return dashing

var failures:=0
var checks:=0
var scene

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func touch(finger:int,pos:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=finger
	e.position=scene.get_global_transform_with_canvas()*pos
	e.pressed=pressed
	scene._input(e)

func tap(pos:Vector2)->void:
	touch(1,pos,true)
	touch(1,pos,false)

func btn(key:String)->Vector2: return scene.layout.rect_for(key).get_center()
func tick(frames:int)->void:
	for i in range(frames): scene._physics_process(DT)

func start(hero:int)->Run:
	scene.menu()
	tap(scene.home_art.action_rect(0).get_center())
	tap(scene.HERO_PICK[hero].get_center())
	tap(scene.GUIDEBACK.get_center())
	var r:Run=scene.model
	ck(r.state=="combat" and r.hero==hero,"normal touch entry hero %d"%hero)
	r.world.generate(27)
	r.stage=0
	r.enter_stage()
	return r

func pick(r:Run,style:String)->Dictionary:
	for e in r.foes:
		if e.sprite==style and not e.is_boss: return e
	push_error("missing species "+style)
	return {}

func put(r:Run,e:Dictionary,x:float)->void:
	e.x=x
	e.y=r.floor_y_at(x)
	e.home=x
	e.home_y=e.y
	e.rooted=600.0 # Combat still runs, but isolate body movement from authored impacts.
	e.cooldown=600.0
	e.elite=""
	r.p=Vector2(130,r.floor_y_at(130))
	r.v=Vector2.ZERO
	r.grounded=true

func single(hero:int,species:String)->void:
	var r:=start(hero)
	var e:=pick(r,species)
	r.foes.assign([e])
	put(r,e,204)
	var radius:=Contact.clearance(e)
	var hp_before:=r.hp
	touch(0,btn("right"),true)
	tick(100)
	ck(absf(r.p.x-(float(e.x)-radius))<.1,"single rooted %s blocks walk for hero %d"%[species,hero])
	ck(r.hp==hp_before and e.hp==e.max_hp,"standing in contact does not deal either side damage")
	touch(0,btn("right"),false)
	touch(0,btn("left"),true)
	tick(6)
	ck(r.p.x<e.x-radius-15,"can immediately retreat from one enemy")
	touch(0,btn("left"),false)
	touch(0,btn("right"),true)
	tick(10)
	tap(btn("jump"))
	var airborne:=false
	for i in range(65):
		tick(1)
		if r.p.x>e.x and not r.grounded: airborne=true
	touch(0,btn("right"),false)
	ck(airborne and r.p.x>e.x+radius,"can jump across %s, then land on far side, hero %d"%[species,hero])

func exceptions()->void:
	var r:=start(0)
	var bird:=pick(r,"creature_bird")
	var moth:=pick(r,"creature_moth")
	r.foes.assign([bird,moth])
	put(r,bird,185)
	put(r,moth,210)
	touch(0,btn("right"),true)
	tick(32)
	touch(0,btn("right"),false)
	ck(r.p.x>230,"flying species never form ground barriers")

func traps()->void:
	var r:=start(1)
	var e:=pick(r,"creature_mole")
	var f:=pick(r,"creature_ram")
	r.foes.assign([e,f])
	put(r,e,180)
	put(r,f,180+Contact.clearance(e)+Contact.clearance(f))
	r.p=Vector2(180+Contact.clearance(e),r.floor_y_at(180+Contact.clearance(e)))
	var x:=r.p.x
	touch(0,btn("right"),true)
	tick(15)
	ck(absf(r.p.x-x)<.05,"pin does not instantly turn off contacts")
	tick(40)
	touch(0,btn("right"),false)
	ck(r.p.x>f.x+Contact.clearance(f),"holding one side frees a two-body pin without teleport")
	# Two monsters can occupy the same space. Do not lose the first escape
	# contact when the second also asks to let the hero out of the trap.
	var extra:=f.duplicate(true)
	extra.combat_id=10001
	r.foes.append(extra)
	r.creep_contact.reset()
	r.p=Vector2(x,r.floor_y_at(x))
	touch(0,btn("right"),true)
	tick(100)
	touch(0,btn("right"),false)
	ck(r.p.x>extra.x+Contact.clearance(extra),"can escape overlapping pinning enemies")
	put(r,e,Run.PLAYER_HALF+Contact.clearance(e))
	r.foes.assign([e])
	r.creep_contact.reset()
	r.p=Vector2(Run.PLAYER_HALF,r.floor_y_at(Run.PLAYER_HALF))
	touch(0,btn("right"),true)
	tick(65)
	touch(0,btn("right"),false)
	ck(r.p.x>e.x+Contact.clearance(e),"can escape a creep against the world boundary")
	var wall:=Rect2(100,Run.FLOOR-49,38,49)
	r.rocks().append(wall)
	var edge:=wall.end.x+Run.PLAYER_HALF
	put(r,e,edge+Contact.clearance(e))
	r.creep_contact.reset()
	r.p=Vector2(edge,r.floor_y_at(edge))
	touch(0,btn("left"),true)
	tick(65)
	touch(0,btn("left"),false)
	ck(absf(r.p.x-edge)<.05,"pin cannot slip through rock")
	touch(0,btn("right"),true)
	tick(65)
	touch(0,btn("right"),false)
	ck(r.p.x>e.x+Contact.clearance(e),"can escape against a real rock on same tier")
	r.rocks().erase(wall)

func moving()->void:
	var r:=start(0)
	var e:=pick(r,"creature_mole")
	r.foes.assign([e])
	put(r,e,205)
	e.rooted=0
	e.cooldown=10
	e.range=1.0 # requests walking into the player; never special-casts
	e.speed=400.0
	var old:=r.p
	tick(120)
	ck(absf(float(e.x)-r.p.x-Contact.clearance(e))<.1 and r.p==old,"moving ordinary enemy stops beside a stationary hero")
	ck(not e.falling and e.motion_vy==0.0,"hero is not a rock to hop over")
	r.p.x=e.x # overlap e.g. after an authored emergence/hook
	touch(0,btn("left"),true)
	tick(10)
	touch(0,btn("left"),false)
	ck(r.p.x<e.x,"can move out of an overlap")
	r.p.x=145
	e.x=210
	e.rooted=500
	r.move(0.5,1.0,0.0)
	ck(absf(r.p.x-(e.x-Contact.clearance(e)))<.1,"a long movement step cannot tunnel")

func levels()->void:
	var r:=start(1)
	var e:=pick(r,"creature_mole")
	r.foes.assign([e])
	put(r,e,183)
	e.y-=100 # Different one-way tier, directly over and between the same two x positions.
	e.home_y=e.y
	touch(0,btn("right"),true)
	tick(30)
	touch(0,btn("right"),false)
	ck(r.p.x>e.x+25,"another tier does not block walking below")
	e.y=r.floor_y_at(e.x)
	r.p=Vector2(e.x-Contact.clearance(e),e.y)
	r.night_stun_left=.8
	var old:=r.p
	touch(0,btn("right"),true)
	tap(btn("jump"))
	tick(20)
	touch(0,btn("right"),false)
	ck(r.p==old and r.night_controls_locked(),"contact does not clear a boss stun")

func dash_contract()->void:
	var r:=DashProbe.new()
	r.start(0,27)
	var e:=pick(r,"creature_mole")
	r.foes.assign([e])
	put(r,e,205)
	var wall:=Rect2(240,r.floor_y_at(240)-58.0,18,58)
	r.rocks().append(wall)
	var before:=r.hp
	r.move(0.5,1.0,0.0)
	ck(absf(r.p.x-(e.x-Contact.clearance(e)))<.1,"an inactive dash flag cannot bypass a creep")
	r.dashing=true
	r.move(0.5,1.0,0.0)
	ck(r.p.x>e.x and absf(r.p.x-(wall.position.x-Run.PLAYER_HALF))<.1,"active gear-dash interface passes a body but never a wall")
	r.take_hit(e)
	ck(r.hp<before,"body bypass does not grant invulnerability")

func _initialize()->void: call_deferred("exercise")
func exercise()->void:
	scene=load("res://game/arena.tscn").instantiate()
	root.add_child(scene)
	scene.soundscape.set_muted(true)
	scene.hero_unlocks.archer_unlocked=true
	scene.hero_unlocks.butcher_unlocked=true
	scene.set_physics_process(false)
	scene.set_process(false)
	for hero in [0,1,2]:
		for species in ["creature_ram","creature_mole","creature_toad"]: single(hero,species)
	exceptions()
	traps()
	moving()
	levels()
	dash_contract()
	print("BADGAME ground-creep contact: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
