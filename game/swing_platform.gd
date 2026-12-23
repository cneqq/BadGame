extends RefCounted
## A short pendulum under the existing survey gallery. The old floor, rock,
## stairs, enemy geometry, projectile geometry and the main passage stay
## untouched. Like the mine lift, this one-way support belongs only to the hero.
const STAGE := 1
const ROOM := "survey_post"
const LOCAL_X := 375.0
const WIDTH := 52.0
const THICKNESS := 17.0
const HANG := 92.0
const LENGTH := 72.0
const AMPLITUDE := 18.0
const PERIOD := 3.0
const EPS := .05
var layout:Dictionary={}
var age:=0.0
var riding:=false
var previous:=Rect2()

static func _height_change()->float:
	return LENGTH-sqrt(LENGTH*LENGTH-AMPLITUDE*AMPLITUDE)

static func _footing(world,s:Dictionary,x:float,below:float)->float:
	var y:float=world.floor_y_at(STAGE,x)
	for r:Rect2 in s.rocks+s.scaffolds:
		if x>=r.position.x and x<=r.end.x and r.position.y>below and r.position.y<y: y=r.position.y
	return y

static func install(world,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([world.run_seed,"optional-swing-v1"]),3)==0: return
	for room:Dictionary in s.chunks:
		if room.id!=ROOM: continue
		var x:float=world._at(room.origin,LOCAL_X,room.mirrored)
		var upper:Rect2=Rect2(world._left(room.origin,274.0,230.0,room.mirrored),world.FLOOR-179.0,230,15)
		if not upper in s.scaffolds: continue
		var base:=upper.end.y+HANG
		# Measure the full swept deck AND player volume against all physical
		# obstacles. The decorative support braces are not solid (as before).
		var physical:=Rect2(x-WIDTH*.5-AMPLITUDE-19,base-_height_change()-55,
			WIDTH+2*AMPLITUDE+38,_height_change()+55+THICKNESS)
		var mechanism:=Rect2(x-WIDTH*.5-AMPLITUDE-EPS,upper.end.y+.1,
			WIDTH+2*AMPLITUDE+2*EPS,base+THICKNESS-upper.end.y)
		var safe:=true
		for rect:Rect2 in s.rocks+s.scaffolds+s.ladders:
			if rect.intersects(physical) or rect.intersects(mechanism): safe=false;break
		if not safe: continue
		# The original wooden braces are strictly outside the moving art.
		for prop:Dictionary in s.props:
			var r:=Rect2(prop.x-prop.w*.5,prop.y-prop.h,prop.w,prop.h)
			if mechanism.intersects(r): safe=false;break
		if not safe: continue
		for obj:Dictionary in s.loot:
			var size:Vector2=world.LootProps.SIZES.get(obj.kind,Vector2(45,46))
			var r:=Rect2(obj.foot-Vector2(size.x*.5+12,size.y+8),size+Vector2(24,8))
			if physical.intersects(r) or mechanism.intersects(r): safe=false;break
		if not safe: continue
		for e:Array in s.enemies:
			var r:=Rect2(e[1]-27,e[2]-86,54,86)
			if physical.intersects(r) or mechanism.intersects(r): safe=false;break
		if not safe: continue
		# Both sides have an ordinary jumping stance on the original floor
		# or low rock. No special gear, purchase, or raised route is needed.
		var feet:Array[Vector2]=[]
		for side:float in [-1,1]:
			var supported:=false
			for distance:float in [35,45,55]:
				var px:=x+side*distance
				var fy:=_footing(world,s,px,base)
				var body:=Rect2(px-19.0,fy-55.0,38.0,54.95)
				var reachable:bool=fy-base>=15.0 and fy-(base-_height_change())<=78.0
				for r:Rect2 in s.rocks+s.scaffolds:
					if body.intersects(r): reachable=false;break
				if reachable:
					feet.append(Vector2(px,fy))
					supported=true
					break
			if not supported: safe=false;break
		if not safe: continue
		s.swing={"anchor":upper,"base":Vector2(x,base),"feet":feet,"mirrored":room.mirrored}
		return

func reset()->void:
	layout={}
	age=0.0
	riding=false
	previous=Rect2()

func enter(world,stage:int)->void:
	reset()
	if stage==STAGE: layout=world.swing_layout(stage)
	previous=deck()

func deck()->Rect2:
	if layout.is_empty(): return Rect2()
	var f:=sin(TAU*age/PERIOD)
	var dx:=AMPLITUDE*f*(-1.0 if layout.mirrored else 1.0)
	var up:=LENGTH-sqrt(LENGTH*LENGTH-dx*dx)
	var base:Vector2=layout.base
	return Rect2(base+Vector2(dx-WIDTH*.5,-up),Vector2(WIDTH,THICKNESS))

func snapshot()->Dictionary:
	if layout.is_empty(): return {}
	return {"deck":deck(),"mount":Vector2(layout.base.x,layout.anchor.end.y),
		"age":age,"riding":riding,"base":layout.base,"mirrored":layout.mirrored}

func detach(r)->void:
	if not riding: return
	riding=false
	r.grounded=false

func _overlaps(r,rect:Rect2,x:float)->bool:
	return x+r.PLAYER_HALF>rect.position.x+EPS and x-r.PLAYER_HALF<rect.end.x-EPS

func _allowed(r)->bool:
	return r.state=="combat" and r.hp>0.0 and not r.climbing and not r.ascent_rail.has_area() and not r.night_controls_locked() and not r.gear_dash_active() and not r.diving and not r.dropping_through and not r.creep_ride.attached() and not r._mine_lift.occupied

func _clear(r,feet:Vector2)->bool:
	if not r.creep_ride.clear_pose(r,feet): return false
	for e:Dictionary in r.foes:
		if r.creep_contact.solid(e) and r.creep_contact.same_height(feet.y,e,r.PLAYER_HEIGHT) and absf(feet.x-e.x)<r.creep_contact.clearance(e): return false
	return true

func validate(r)->void:
	if riding and (not _allowed(r) or not r.grounded or absf(r.p.y-deck().position.y)>EPS or not _overlaps(r,deck(),r.p.x)):
		detach(r)

func step(r,dt:float)->void:
	if layout.is_empty(): return
	previous=deck()
	age=fposmod(age+maxf(0.0,dt),PERIOD)
	var current:=deck()
	if not riding: return
	if not _allowed(r) or not r.grounded or absf(r.p.y-previous.position.y)>EPS or not _overlaps(r,previous,r.p.x):
		detach(r)
		return
	var delta:=current.position-previous.position
	var count:=maxi(1,ceili(delta.length()/3.0))
	for i in range(1,count+1):
		if not _clear(r,r.p+delta*float(i)/count):
			detach(r)
			return
	r.p+=delta

## A moving one-way surface: test both positions in the downward sweep.
## The player cannot grab from the side or be lifted from below by the pendulum.
func landing(r,old_p:Vector2,static_y:float,was_grounded:bool)->float:
	if layout.is_empty(): return static_y
	var now:=deck()
	var y:=now.position.y
	if riding:
		if _allowed(r) and absf(old_p.y-y)<=EPS and _overlaps(r,now,r.p.x) and y<static_y-EPS and _clear(r,Vector2(r.p.x,y)):
			return y
		riding=false
		return static_y
	if was_grounded or not _allowed(r) or r.v.y<=0.0 or y>=static_y-EPS: return static_y
	var prev_dist:float=old_p.y-previous.position.y
	var dist:float=r.p.y-y
	if prev_dist>EPS or dist<0.0 or dist-prev_dist<=EPS: return static_y
	var t:=clampf(-prev_dist/(dist-prev_dist),0,1)
	var cross_rect:=Rect2(previous.position.lerp(now.position,t),now.size)
	# If the platform moves up under an airborne downward trajectory, check
	# the true crossed top, not just its end-of-tick horizontal projection.
	if not _overlaps(r,cross_rect,lerpf(old_p.x,r.p.x,t)) or not _overlaps(r,now,r.p.x) or not _clear(r,Vector2(r.p.x,y)): return static_y
	riding=true
	return y
