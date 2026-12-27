extends RefCounted

const Loot=preload("res://game/loot_props.gd")
const NAMES:=["Забытая мельница","Медная литейная","Ледяной собор","Обсерватория"]
const FLOOR:=419.0
const WIDTH:=136.0
# A jump reaches 116 px up and travels 210 px at a rise of 80 px.
const PATHS:=[
	[Vector2(185,339),Vector2(364,260),Vector2(540,181),Vector2(720,248),Vector2(856,171)],
	[Vector2(228,340),Vector2(414,266),Vector2(610,340),Vector2(780,258),Vector2(696,177)],
	[Vector2(186,335),Vector2(370,335),Vector2(535,255),Vector2(705,175),Vector2(862,251)],
	[Vector2(264,340),Vector2(440,260),Vector2(258,180),Vector2(623,241),Vector2(804,167)],
	[Vector2(220,340),Vector2(390,260),Vector2(575,260),Vector2(786,339),Vector2(681,178)],
	[Vector2(245,339),Vector2(418,259),Vector2(594,179),Vector2(698,335),Vector2(860,250)]
]
var door:=Vector2.INF
var ruins:Array[Vector2]=[]
var platforms:Array[Vector2]=[]
var marks:Array[int]=[]
var collected:=0
var complete:=false
var mirrored:=false
var layout:=0
var feet:=Vector2.ZERO
var speed:=0.0
var drift:=0.0
var standing:=true
var face:=1
var walking:=false
var age:=0.0
var opened:=-1.0
var gold:=0
var grace:=0.0
var buffer:=0.0

func enter(r) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([r.world.run_seed,"hidden-halls",r.stage])
	layout=rng.randi_range(0,PATHS.size()-1)
	mirrored=rng.randi_range(0,1)==1
	for pos:Vector2 in PATHS[layout]:
		platforms.append(Vector2(960-pos.x,pos.y) if mirrored else pos)
	marks.assign([0,2,3] if rng.randf()<.5 else [1,2,3])
	var w=r.world
	var s:int=r.stage
	var end:=int(minf(r.gate_x()-330,w.crossing(s).left-130))
	if end<410: return
	var gap=w.short_gap(s)
	var geometry:={"rocks":r.rocks(),"scaffolds":r.scaffolds(),"ladders":r.ladders(),
		"enemies":w.enemies(s),"props":w.props(s)}
	var sites:Array[Vector2]=[]
	var backup:Array[Vector2]=[]
	var reserved:Array[Vector2]=[]
	if gap:
		reserved.append(gap.key_foot())
		reserved.append(gap.lock_foot())
	if r.mana_well.present: reserved.append(r.mana_well.foot)
	var timed:Dictionary=w.timed_room_layout(s)
	if not timed.is_empty(): reserved.append(timed.lever)
	for feature in [r.optional_blood_altar(),r.optional_arena_challenge(),w.secret_room_layout(s)]:
		if not feature.is_empty(): reserved.append(feature.get("foot",feature.get("entry",Vector2.INF)))
	for x in range(310+rng.randi_range(0,18),end,19):
		if absf(x-w.cabin(s))<310 or absf(x-r.encounter.foot.x)<152: continue
		if r.tools.offer!="" and absf(x-r.tools.site.x)<142: continue
		if reserved.any(func(at): return absf(at.x-x)<136): continue
		if gap and (gap.inside(x) or gap.inside(x-80) or gap.inside(x+80)): continue
		var y:float=r.floor_y_at(x)
		if y>w.FLOOR+55 or absf(y-r.floor_y_at(x-45))>9 or absf(y-r.floor_y_at(x+45))>9: continue
		var area:=Rect2(x-49,y-103,98,101)
		if r.combat_solids.any(func(rect): return rect.intersects(area)): continue
		if Loot._clear(w,s,geometry,r.loot.objects,Loot.CHEST,x,y): sites.append(Vector2(x,y))
		elif not r.loot.objects.any(func(obj): return absf(obj.foot.x-x)<100) and not r.ladders().any(func(rect): return rect.intersects(area)):
			backup.append(Vector2(x,y))
	if sites.is_empty(): sites=backup
	if not sites.is_empty(): door=sites[rng.randi_range(0,sites.size()-1)]
	while not sites.is_empty() and ruins.size()<4:
		var site:Vector2=sites.pop_at(rng.randi_range(0,sites.size()-1))
		if absf(site.x-door.x)<290 or ruins.any(func(other): return absf(other.x-site.x)<470): continue
		ruins.append(site)

func near(r) -> bool:
	return door.is_finite() and r.state=="combat" and r.grounded and r.hp>0 and not r.climbing \
		and not r.dropping_through and not r.creep_ride.attached() and not r.night_controls_locked() and not r.gear_dash_active() and not r.tools.active() \
		and absf(door.x-r.p.x)<58 and absf(door.y-r.p.y)<22 and r.clear_line(r.p-Vector2(0,28),door-Vector2(0,32))

func start() -> void:
	feet=Vector2(873 if mirrored else 87,FLOOR)
	walking=false
	standing=true
	speed=0
	drift=0
	face=-1 if mirrored else 1
	grace=.09
	buffer=0

func jump() -> void:
	buffer=.13

func step(r,dt:float,axis:float) -> void:
	age+=dt
	walking=axis!=0
	if walking: face=1 if axis>0 else -1
	if standing: grace=.09
	if buffer>0 and grace>0:
		speed=-510 if r.stage==3 else -560
		buffer=0
		grace=0
	grace=maxf(0,grace-dt)
	buffer=maxf(0,buffer-dt)
	# The observatory has longer jumps. Ice keeps a short glide on release.
	var gravity:=1120.0 if r.stage==3 else 1350.0
	drift=move_toward(drift,axis*330,dt*2600) if r.stage==2 and standing else axis*330
	feet.x=clampf(feet.x+drift*dt,32,928)
	var top:=feet.y
	feet.y+=speed*dt+.5*gravity*dt*dt
	speed+=gravity*dt
	standing=false
	if speed>=0:
		var surface:=FLOOR
		for p in platforms:
			if absf(feet.x-p.x)<=WIDTH*.5 and top<=p.y and feet.y>=p.y: surface=minf(surface,p.y)
		if feet.y>=surface:
			feet.y=surface
			standing=true
			speed=0
	if complete or not standing: return
	for i in marks.size():
		if collected & (1<<i): continue
		if feet.distance_to(platforms[marks[i]])<39:
			collected|=1<<i
			r.audio_cue.emit("coin")
	if collected==7 and feet.distance_to(platforms.back())<42:
		complete=true
		opened=age
		gold=r.reward_amount(24+4*r.stage)
		r.shop.add_gold(gold)
		r.audio_cue.emit("coin")
