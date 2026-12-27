extends RefCounted
## Overlay only. Geometry is in world coordinates; triggers are spatial ranges,
## not a promise the action is available (locks, sight and state still apply).
const Terrain=preload("res://game/terrain_ink.gd")
const Loot=preload("res://game/loot_props.gd")
const COLORS={
	"solid":Color("#89ffb7"), "oneway":Color("#78efff"), "climb":Color("#89b9ff"),
	"trigger":Color("#ffce69"), "actor":Color("#ffe9ab"), "target":Color("#ff9dab"),
	"damage":Color("#ff6879"), "windup":Color("#d1a3ff")
}
const BORDER:=Color("#14212e")
var items:Array[Dictionary]=[]
var clip:Rect2

func box(tag:String,category:String,v:Rect2)->void:
	if clip.intersects(v,true): items.append({"tag":tag,"category":category,"rect":v})

func near_box(tag:String,p:Vector2,dx:float,dy:float)->void:
	var half:=Vector2(dx,dy)
	box(tag,"trigger",Rect2(p-half,2.0*half))

func line(tag:String,category:String,p:Vector2,q:Vector2)->void:
	if clip.intersects(Rect2(p,q-p).abs(),true):
		items.append({"tag":tag,"category":category,"points":PackedVector2Array([p,q])})

func ring(tag:String,category:String,p:Vector2,radius:float)->void:
	var half:=Vector2.ONE*radius
	if clip.intersects(Rect2(p-half,2.0*half),true):
		items.append({"tag":tag,"category":category,"center":p,"radius":radius})

func traced_ground(r,paths:Array)->void:
	var left:=maxf(0,clip.position.x)
	var right:=minf(r.width(),clip.end.x)
	if right<=left: return
	var xs:=Terrain.surface_cuts(r,left,right,paths)
	var previous:=Vector2(INF,INF)
	for i in range(xs.size()-1):
		var x:=xs[i]
		var end:=xs[i+1]
		if end-x<.001: continue
		var mid:=(x+end)*.5
		var gap:=false
		for path in paths:
			if path.inside(mid) and (path==r.world.short_gap(r.stage) or (path.bridge() and not path.ready_to_walk())): gap=true
		# The deep offscreen value for an open drawbridge is a respawn
		# sentinel, NOT ground at the bottom of the hole.
		if gap:
			previous=Vector2(INF,INF)
			continue
		var a:=Vector2(x,r.floor_y_at(x+.001))
		var b:=Vector2(end,r.floor_y_at(end-.001))
		if is_finite(previous.x) and absf(previous.y-a.y)>.05: line("riser","solid",previous,a)
		line("floor","solid",a,b)
		previous=b

func surfaces(r)->void:
	var path=r.world.crossing(r.stage)
	var gap=r.world.short_gap(r.stage)
	var paths:Array=[path]
	if gap: paths.append(gap)
	traced_ground(r,paths)
	for rect:Rect2 in r.rocks(): box("rock","solid",rect)
	# Runtime decks include fork shelves only while solid, and the short bridge
	# only once fully lowered. Do not outline a broken ice tile or its debris.
	for rect:Rect2 in r.scaffolds(): box("deck","oneway",rect)
	for rect:Rect2 in r._escape_steps(): box("escape_step","oneway",rect)
	for rect:Rect2 in r.ladders():
		var extent:=Vector2(r.world.LADDER_SIDE*2.0,rect.size.y+r.world.LADDER_ABOVE+r.world.LADDER_BELOW)
		box("ladder","climb",Rect2(Vector2(rect.get_center().x-r.world.LADDER_SIDE,rect.position.y-r.world.LADDER_ABOVE),extent))
	var swing:Dictionary=r.optional_swing()
	if not swing.is_empty(): box("swing","oneway",swing.deck)
	var crumble:Dictionary=r.optional_crumble()
	if not crumble.is_empty() and crumble.phase!="broken": line("crumble","oneway",crumble.a,crumble.b)
	var lift:Dictionary=r.optional_mine_lift()
	if lift.get("player_support",false): box("lift","oneway",lift.deck)
	if not lift.is_empty() and lift.phase==&"idle":
		var car=r._mine_lift
		var x1:float=car.x+car.BOARD_FROM*car.towards_landing
		var x2:float=car.x+car.BOARD_TO*car.towards_landing
		line("lift_board","trigger",Vector2(x1,car.y),Vector2(x2,car.y))
		var remote:float=car.bottom_y if car.docked_top else car.top_y
		line("lift_call","trigger",Vector2(car.x-car.CALL_REACH,remote),Vector2(car.x+car.CALL_REACH,remote))
	var glaze:Dictionary=r.world.ice_slide_layout(r.stage)
	if not glaze.is_empty():
		var tile:Rect2=glaze.rect
		line("ice_glaze","trigger",tile.position,Vector2(tile.end.x,tile.position.y))
	if path.bridge() and not path.ready_to_walk():
		if path.opened<0.0:
			near_box("lever",Vector2(path.left-56,path.FLOOR),58,5)
			line("gap_wall","solid",Vector2(path.left,path.FLOOR+1),Vector2(path.left,path.FLOOR+90))
			line("gap_wall","solid",Vector2(path.left+path.span(),path.FLOOR+1),Vector2(path.left+path.span(),path.FLOOR+90))
			line("fall_reset","damage",Vector2(path.left,path.FLOOR+90),Vector2(path.left+path.span(),path.FLOOR+90))
	if gap:
		for x:float in [gap.left,gap.left+gap.span()]:
			line("abyss_wall","solid",Vector2(x,gap.FLOOR),Vector2(x,gap.FLOOR+gap.FALL_DEPTH))
		line("abyss_reset","damage",Vector2(gap.left,gap.FLOOR+gap.FALL_DEPTH),Vector2(gap.left+gap.span(),gap.FLOOR+gap.FALL_DEPTH))
	if gap and gap.lowering<0.0:
		near_box("bridge_lock",gap.lock_foot(),gap.INTERACT_REACH,gap.INTERACT_LEVEL)
		if not gap.carrying_key: near_box("bridge_key",gap.key_foot(),gap.INTERACT_REACH,gap.INTERACT_LEVEL)

func interactions(r)->void:
	var room:Dictionary=r.world.secret_room_layout(r.stage)
	if not room.is_empty() and room.opened_at<0.0:
		near_box("secret_room_entry",room.entry,r.World.MineSecretRoom.REACH,r.World.MineSecretRoom.LEVEL)
	var timed:Dictionary=r.optional_timed_room()
	if not timed.is_empty() and (timed.phase=="ready" or timed.retry_pending):
		near_box("timed_ice_lever",timed.layout.lever,r.timed_room.REACH,r.timed_room.LEVEL)
	for obj:Dictionary in r.loot.objects:
		if not Loot.room_reward_available(r,obj): continue
		if obj.get("potion_ready",false): near_box("potion",obj.foot,56,45)
		if obj.kind==Loot.BARREL and obj.state=="live": ring("barrel_blast","damage",Loot.middle(obj),Loot.BLAST)
		if obj.state!="ready": continue
		if obj.kind==Loot.CHEST:
			if Loot.SecretCache.hidden(obj):
				near_box("secret_wall",obj.foot,Loot.SecretCache.REACH,Loot.SecretCache.LEVEL)
				continue
			near_box("chest",obj.foot,Loot.OPEN_REACH,Loot.KEY_LEVEL if obj.has("key_cache") else Loot.OPEN_HEIGHT)
			if obj.has("cache") and obj.cache.opened_at<0.0: near_box("cache_lever",obj.cache.lever,Loot.LEVER_REACH,Loot.LEVER_LEVEL)
			if obj.has("key_cache") and obj.key_cache.picked_at<0.0: near_box("cache_key",obj.key_cache.foot,Loot.KEY_REACH,Loot.KEY_LEVEL)
		elif not obj.get("indoor",false) or r.cabin_reveal()>=.5: box(obj.kind,"target",Loot.projectile_target(obj))
	var well=r.mana_well
	if well.present and well.used_at<0.0: near_box("well",well.foot,well.REACH,well.LEVEL_TOLERANCE)
	var flag:Dictionary=r.optional_arena_challenge()
	if flag.get("phase","")=="ready": near_box("trial",flag.foot,r.ArenaChallenge.REACH,r.ArenaChallenge.LEVEL)
	var altar:Dictionary=r.optional_blood_altar()
	if altar.get("phase","")=="idle": near_box("altar",altar.foot,r.BloodAltar.REACH,r.BloodAltar.LEVEL)
	if r.stage+1<r.world.NAMES.size():
		var offset:float=r.world.crossing(r.stage).depth() if r.stage==2 else 0.0
		near_box("portal",Vector2(r.gate_x(),r.FLOOR+offset),126,100)
	# The merchant tests X and grounded, not the bounds of the door painting:
	# show the two boundary ticks on the ground, not a fictional filled box.
	for edge in [-82.0,82.0]:
		var x:float=r.world.cabin(r.stage)+edge
		var y:float=r.floor_y_at(x)
		line("merchant_range","trigger",Vector2(x,y-5),Vector2(x,y+5))

func facing_zone(tag:String,category:String,p:Vector2,direction:float,back:float,front:float,height:float)->void:
	var x0:=p.x-back*direction
	var x1:=p.x+front*direction
	box(tag,category,Rect2(minf(x0,x1),p.y-height,absf(x1-x0),height*2))

# Preview the same footstep solver as the actual dash, not a straight melee
# rectangle. A fresh obstacle can shorten the already locked trajectory.
func mine_zones(r,e:Dictionary)->void:
	var feet:=Vector2(e.x,e.y)
	var cast:Dictionary=e.mine_cast
	if e.boss_mode=="rupture":
		if e.wind>0.0:
			var half:=Vector2(r.Mine.RUNE_RADIUS,r.Mine.RUNE_HEIGHT)
			box("seeker_rupture","windup",Rect2(Vector2(e.aim_point)-half,half*2.0))
		return
	if e.boss_mode!="blood_dash" or cast.hit: return
	var contact:=Vector2(r.Mine.DASH_REACH,40.0)
	if cast.moving:
		box("seeker_dash_contact","damage",Rect2(feet-contact,contact*2.0))
		return
	if e.wind<=0.0: return
	var probe:=e.duplicate()
	box("seeker_dash_start","windup",Rect2(feet-contact,contact*2.0))
	var last:=feet
	for i in range(ceili(float(r.Mine.DASH_RANGE)/float(r.Mine.FOOT_STEP))+1):
		var dx:=clampf(float(cast.end)-float(probe.x),-r.Mine.FOOT_STEP,r.Mine.FOOT_STEP)
		if absf(dx)<.01: break
		var allowed:bool=r.Mine.step_on_surface(r,probe,dx,absf(dx)/r.Mine.DASH_SPEED)
		var next:=Vector2(probe.x,probe.y)
		if not last.is_equal_approx(next):
			line("seeker_dash_path","windup",last,next)
			last=next
		if not allowed: break
	box("seeker_dash_end","windup",Rect2(last-contact,contact*2.0))

# Screen poses do not imply persistent damage. Show authored range while a
# strike is armed, a real contact while it is active, and nothing in recovery.
func attack_zones(r,e:Dictionary)->void:
	var feet:=Vector2(e.x,e.y)
	if e.style=="night_butcher":
		if e.has("leap_goal"):
			var half:=Vector2(r.Night.Leap.RADIUS,r.Night.Leap.MAX_FEET_DELTA)
			box("boss_leap_landing","windup",Rect2(Vector2(e.leap_goal)-half,half*2))
		if e.get("mist_life",0.0)>0.0:
			var half:=Vector2(r.Night.RADII.mist,75)
			box("boss_mist","damage",Rect2(feet-half,half*2))
		if e.has("rapid_started_at"):
			var age:float=r.Night.rapid_age(r,e)
			if age<r.Night.RAPID_LIFE and r.Night.rapid_phase(age)<r.Night.RAPID_WINDUP:
				facing_zone("boss_flurry","windup",feet,e.aim,6,r.Night.RAPID_RANGE,r.Night.RAPID_HEIGHT)
		if e.wind>0.0 and e.boss_mode in ["knife","hook_swing"]:
			facing_zone("boss_strike","windup",feet,e.aim,10,r.Night.RADII[e.boss_mode],r.Night.RAPID_HEIGHT)
		elif e.wind>0.0 and e.boss_mode=="slam":
			var half:=Vector2(r.Night.RADII.slam,35)
			box("boss_slam","windup",Rect2(feet-half,half*2))
		return
	if e.style=="archer_boss" and e.wind>0.0 and e.boss_mode=="rain":
		for x:float in e.rain_xs:
			box("drow_rain_lane","windup",Rect2(x-r.DrowBoss.RADIUS,e.rain_floor-r.DrowBoss.RAIN_HEIGHT,2*r.DrowBoss.RADIUS,r.DrowBoss.RAIN_HEIGHT))
		return
	if e.style=="seeker_boss" and e.has("mine_cast"):
		mine_zones(r,e)
		return
	if e.has("creep_cast"): return
	if e.charge_timer>0.0 and not e.charge_hit:
		var half:=Vector2(34.0*float(e.get("body_scale",1.0)),44)
		box("charge","damage",Rect2(feet-half,half*2))
	elif e.wind>0.0 and e.style not in ["charge","bolt","archer_boss"]:
		facing_zone("foe_strike","windup",feet,e.aim,18,e.range+9,53 if e.style=="slam" else 43)

func actors(r)->void:
	box("hero","actor",Rect2(r.p-Vector2(r.PLAYER_HALF,r.PLAYER_HEIGHT),Vector2(2.0*r.PLAYER_HALF,r.PLAYER_HEIGHT)))
	for e:Dictionary in r.foes:
		if e.hp<=0.0: continue
		attack_zones(r,e)
		var center:Vector2=r.foe_center(e)
		ring("foe_hurt","target",center,r.arrow_target_radius(e))
		var cast:Dictionary=e.get("creep_cast",{})
		if cast.get("phase","")=="move" and not cast.get("spent",false):
			if cast.kind=="ram": ring("ram_charge","damage",center,33)
			if cast.kind=="moth": ring("moth_dive","damage",cast.dive_center,30)
		if r.hero==2 and r.butcher.chain.get("phase","")=="out":
			ring("hook_target","target",center,21.0*float(e.body_scale))
		if r.CreepContact.solid(e):
			var w:float=r.CreepContact.half_width(e)
			var h:float=r.CreepContact.body_height(e)
			box("foe_body","solid",Rect2(e.x-w,e.y-h,2*w,h))
		if r.CreepRide.rideable(r,e):
			var y:float=r.CreepRide.top(r,e)
			var w:float=r.CreepRide.half_width(e)
			line("creep_perch","oneway",Vector2(e.x-w,y),Vector2(e.x+w,y))

func hazards(r)->void:
	var path=r.world.crossing(r.stage)
	if r.stage==1 and path.rock_at>=path.WARNING:
		var half:=Vector2.ONE*float(path.ROCK_RADIUS)
		box("falling_rock","damage",Rect2(Vector2(path.target.x,path.rock_y(path.rock_at))-half,half*2.0))
	var ice:Dictionary=r.optional_ice_icicle()
	if ice.get("phase","")=="fall":
		line("falling_tip","damage",Vector2(ice.x-ice.radius,ice.tip_y),Vector2(ice.x+ice.radius,ice.tip_y))
	if r.hero==2 and r.butcher.chain.get("phase","")=="out": point_marker("hero_hook",r.butcher.chain.pos)
	if r.hero==2 and r.butcher.action in ["attack","cleave"] and not r.butcher.committed:
		var cleave:bool=r.butcher.action=="cleave"
		facing_zone("hero_strike","windup",r.p-Vector2(0,37),r.butcher.direction,9,127 if cleave else 88,70 if cleave else 57)
	for b:Dictionary in r.elites.blasts:
		if not b.spent: ring("elite_blast","windup",b.at,r.EliteCreeps.BLAST_RADIUS)
	for m:Dictionary in r.marks:
		if not m.hit: box("mark","windup",Rect2(m.x-m.radius,m.y-95,2*m.radius,190))
	for a:Dictionary in r.arrows:
		point_marker("arrow",a.pos)
	for b:Dictionary in r.bolts:
		var kind:String=b.get("kind","bolt")
		if kind=="night_chain" and b.phase!="out": continue
		if kind=="drow_rain":
			if not b.cast.spent: ring(kind,"damage",b.pos,r.DrowBoss.RADIUS)
		elif kind=="creep_spit": point_marker(kind,b.pos)
		elif kind!="creep_feather" or not b.volley.spent: ring(kind,"damage",b.pos,41.0 if kind=="gust" else (18.0 if kind=="creep_feather" else 24.0))
	for pool:Dictionary in r.creep_pools:
		if pool.ticks>=r.CreepActions.POOL_TICKS: continue
		if pool.get("pollen",false):
			ring("pollen","damage",pool.pos,r.CreepActions.POLLEN_RADIUS)
			continue
		var x:float=maxf(clip.position.x,pool.bounds.x)
		var end:float=minf(clip.end.x,pool.bounds.y)
		# Ground-following ink avoids drawing a rectangular pool across two
		# different tiers. The +/-13 tolerance is the feet-contact test.
		while x<end:
			var nx:=minf(x+4,end)
			var y:float=r.floor_y_at(x+.001) if pool.terrain else pool.pos.y
			var yy:float=r.floor_y_at(nx-.001) if pool.terrain else pool.pos.y
			if absf(y-pool.pos.y)<=28.0 and absf(yy-pool.pos.y)<=28.0:
				for side in [-13.0,13.0]: line("poison","damage",Vector2(x,y+side),Vector2(nx,yy+side))
			x=nx

func point_marker(tag:String,p:Vector2)->void:
	# Crosshair denotes a point sweep, not a circle the length of the sprite.
	line(tag,"target",p-Vector2(3,0),p+Vector2(3,0))
	line(tag,"target",p-Vector2(0,3),p+Vector2(0,3))

static func geometry(r,bounds:Rect2)->Array[Dictionary]:
	var g:=new()
	g.clip=bounds.grow(2)
	g.surfaces(r)
	g.interactions(r)
	g.actors(r)
	g.hazards(r)
	return g.items

static func draw(v)->void:
	var offset:=Vector2(-v.cam,v.camera_lift)
	var bounds:Rect2=v.gutter.area
	bounds.position-=offset
	var parts:=geometry(v.model,bounds)
	v.draw_set_transform(offset)
	for shape:Dictionary in parts:
		var color:Color=COLORS[shape.category]
		if shape.has("rect"):
			v.draw_rect(shape.rect,BORDER,false,3,true)
			v.draw_rect(shape.rect,color,false,1.35,true)
		elif shape.has("points"):
			v.draw_polyline(shape.points,BORDER,3,true)
			v.draw_polyline(shape.points,color,1.35,true)
		else:
			v.draw_circle(shape.center,shape.radius,BORDER,false,3,true)
			v.draw_circle(shape.center,shape.radius,color,false,1.35,true)
	v.draw_set_transform(Vector2.ZERO)
