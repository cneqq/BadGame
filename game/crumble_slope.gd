extends RefCounted
## A fragile inclined rock spur over ONE unmodified Plains rolling slope.
## It is an optional one-way hero support, not replacement soil, a staircase,
## a flat collider wearing an inclined picture, or a new combat hazard.
const STAGE := 0
const SPAN := 96.0
const RISE := 16.0
const THICKNESS := 18.0
const WARNING := .90
const EPS := .05
var layout:Dictionary={}
var phase:="idle"
var since:=0.0
var standing:=false

static func install(world,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([world.run_seed,"optional-crumble-v1"]),3)==0: return
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	for p:Dictionary in s.props:
		occupied.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for obj:Dictionary in s.loot:
		var size:Vector2=world.LootProps.SIZES.get(obj.kind,Vector2(45,46))
		occupied.append(Rect2(obj.foot-Vector2(size.x*.5+14,size.y+12),size+Vector2(28,12)))
	for spawn:Array in s.enemies:
		occupied.append(Rect2(spawn[1]-27,spawn[2]-86,54,86))
	var candidates:Array[Dictionary]=[]
	for section:Dictionary in s.terrain.sections:
		# A clear inter-room descent, never the authored ravine, a short
		# bridge, the boss approach or any gate. Preserve every old sample.
		if section.finish>world.gate_x(stage)-450.0: continue
		var samples:PackedFloat32Array=section.samples
		for i in range(1,samples.size()-1):
			for direction:int in [-1,1]:
				var j:=i+direction*3
				if j<0 or j>=samples.size(): continue
				var x:float=section.start+32.0*i
				var end_x:float=x+direction*SPAN
				var a:=Vector2(x,world.floor_y_at(stage,x))
				var lower:float=world.floor_y_at(stage,end_x)
				var drop:=lower-a.y
				if drop<40.0 or drop>58.0: continue
				var descent:=true
				for n in [1,2,3]:
					if samples[i+n*direction]<samples[i+(n-1)*direction]+4.0:
						descent=false;break
				if not descent:continue
				# Full span (incl. original lower ground and body-clearance).
				# No loot, decor, foe spawn or authored geometry is moved.
				var area:=Rect2(minf(x,end_x)-24.0,a.y-RISE-58.0,SPAN+48.0,lower-a.y+RISE+68.0)
				var clear:=true
				for rect:Rect2 in occupied:
					if area.intersects(rect):
						clear=false;break
				if not clear: continue
				var b:=Vector2(end_x,a.y-RISE)
				# No possibility of crossing any original terrain vertically
				# while following the line. Beyond the seated root it lies
				# monotonically above the natural descending bank.
				candidates.append({"a":a,"b":b,"lower":lower})
	if not candidates.is_empty():
		s.crumble=candidates[posmod(hash([world.run_seed,"crumble-site-v1"]),candidates.size())]

# Alternate profiles can occasionally lack the descent needed by the old
# optional shelf. Try the legacy profile on empty joins only. Keep at most
# the single supporting slope; other inter-room shapes remain independent.
static func install_with_fallback(world,stage:int,s:Dictionary)->void:
	install(world,stage,s)
	if stage!=STAGE or s.has("crumble") or posmod(hash([world.run_seed,"optional-crumble-v1"]),3)==0: return
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	for p:Dictionary in s.props:
		occupied.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for obj:Dictionary in s.loot:
		var size:Vector2=world.LootProps.SIZES.get(obj.kind,Vector2(45,46))
		occupied.append(Rect2(obj.foot-Vector2(size.x*.5+14,size.y+12),size+Vector2(28,12)))
	for spawn:Array in s.enemies:
		occupied.append(Rect2(spawn[1]-27,spawn[2]-86,54,86))
	var restored:Array[Dictionary]=[]
	var sections:Array[Dictionary]=s.terrain.sections
	for i in sections.size():
		var sec:Dictionary=sections[i]
		var legacy:PackedFloat32Array=world.Rolling.legacy_profile(world.run_seed,stage,i)
		if sec.samples==legacy: continue
		var span:=Rect2(sec.start,0,sec.finish-sec.start,720)
		if occupied.any(func(r): return span.intersects(r)): continue
		restored.append({"section":sec,"current":sec.samples})
		sec.samples=legacy
	if restored.is_empty(): return
	install(world,stage,s)
	var layout:Dictionary=s.get("crumble",{})
	for trial:Dictionary in restored:
		var sec:Dictionary=trial.section
		var keep:bool=not layout.is_empty() and minf(layout.a.x,layout.b.x)>=sec.start and maxf(layout.a.x,layout.b.x)<=sec.finish
		if not keep: sec.samples=trial.current

func reset()->void:
	layout={}
	phase="idle"
	since=0.0
	standing=false

func enter(world,stage:int)->void:
	var site:Dictionary=world.crumble_layout(stage) if stage==STAGE else {}
	if layout==site: return
	reset()
	layout=site

func solid()->bool:
	return not layout.is_empty() and phase!="broken"

func contains(x:float)->bool:
	return not layout.is_empty() and x>=minf(layout.a.x,layout.b.x)-EPS and x<=maxf(layout.a.x,layout.b.x)+EPS

func top(x:float)->float:
	var a:Vector2=layout.a
	var b:Vector2=layout.b
	return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))

func snapshot(now:float)->Dictionary:
	if layout.is_empty(): return {}
	var data:=layout.duplicate()
	data.phase=phase
	data.age=0.0 if phase=="idle" else maxf(0.0,now-since)
	data.duration=WARNING
	data.standing=standing
	return data

func detach(r)->void:
	if not standing: return
	standing=false
	# At the seated root an unchanged underlying support already exists.
	r.grounded=absf(r.p.y-r.floor_y_at(r.p.x))<=EPS

func _allowed(r)->bool:
	return r.state=="combat" and r.hp>0.0 and not r.climbing and not r.ascent_rail.has_area() and not r.dropping_through and not r.diving and not r.night_controls_locked() and not r.creep_ride.attached() and not r._swing.riding

func validate(r)->void:
	if standing and (not solid() or not _allowed(r) or not r.grounded or not contains(r.p.x) or absf(r.p.y-top(r.p.x))>EPS):
		detach(r)

func step(r)->void:
	validate(r)
	if phase!="warning" or r.elapsed-since<WARNING-.000001: return
	phase="broken"
	since=r.elapsed
	detach(r)

## An exact surface equation, resolved by the same falling sweep as the rest
## of Run.move. Remain planted while walking along the sloped line, but do
## not auto-board from the old ground (only a voluntary descending jump).
func landing(r,old_p:Vector2,static_y:float,was_grounded:bool)->float:
	if not solid(): return static_y
	if standing:
		if _allowed(r) and contains(old_p.x) and contains(r.p.x) and absf(old_p.y-top(old_p.x))<=EPS:
			var y:=top(r.p.x)
			if y<=static_y+EPS:
				# The same exact Y used by the drawing. No stair approximation.
				r.p.y=y+.01 # tiny downward sweep tolerance; Vector2 storage is float32
				return y
		standing=false
		return static_y
	if was_grounded or not r.jumped or not _allowed(r) or r.v.y<=0.0 or not contains(r.p.x): return static_y
	var y:=top(r.p.x)
	if y>=static_y-EPS: return static_y
	var before:=old_p.y-top(old_p.x)
	var after:float=r.p.y-y
	if before>EPS or after<0.0 or after-before<=EPS: return static_y
	var fraction:=clampf(-before/(after-before),0.0,1.0)
	if not contains(lerpf(old_p.x,r.p.x,fraction)): return static_y
	standing=true
	return y

func finish(r)->void:
	validate(r)
	if standing and phase=="idle":
		phase="warning"
		since=r.elapsed
