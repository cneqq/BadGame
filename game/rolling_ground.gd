extends RefCounted

const FLOOR=preload("res://game/forest_slice.gd").FLOOR
const STEP:=32.0
const PROFILES:=[
	[0,-4,-17,-36,-53,-63,-64,-54,-36,-18,-5,0],
	[0,5,21,41,60,74,78,78,74,60,40,20,5,0],
	[0,-5,-22,-33,-24,-10,-15,-30,-44,-33,-16,-4,0],
	[0,5,22,34,25,9,-11,-30,-38,-25,-5,0],
	[0,-5,-22,-39,-44,-30,-11,8,25,32,19,5,0],
	[0,4,17,34,48,52,45,29,12,3,0]
]
# Each row matches the legacy slot's sample count. Every profile rejoins
# the exact flat room floor; its steepest single interval and maximum
# absolute offset are bounded by that row's original walkable profile.
# The alternatives deliberately vary sign, asymmetry and number of crests.
const VARIANTS:=[
	[
		[0,-5,-19,-37,-54,-55,-43,-32,-21,-8,-3,0],
		[0,4,19,37,49,56,56,42,24,9,3,0],
		[0,-5,-19,-28,-18,-3,13,28,18,8,2,0]
	],
	[
		[0,-4,-16,-36,-55,-66,-69,-69,-63,-49,-29,-14,-4,0],
		[0,5,20,37,51,59,48,29,25,36,32,18,4,0],
		[0,4,18,34,41,28,9,-11,-30,-44,-32,-15,-4,0]
	],
	[
		[0,4,17,31,42,44,39,29,18,11,5,2,0],
		[0,-4,-14,-27,-37,-44,-43,-33,-23,-13,-5,-2,0],
		[0,4,16,30,31,17,1,-15,-28,-32,-19,-4,0]
	],
	[
		[0,-3,-14,-30,-38,-34,-20,-6,9,23,5,0],
		[0,4,18,33,38,33,24,15,7,3,1,0],
		[0,-5,-19,-32,-26,-9,6,20,29,18,4,0]
	],
	[
		[0,-5,-23,-38,-43,-40,-29,-12,4,17,26,10,0],
		[0,4,18,35,43,33,16,-2,-19,-37,-27,-10,0],
		[0,-4,-17,-32,-39,-25,-8,-18,-34,-43,-24,-5,0]
	],
	[
		[0,-4,-19,-35,-48,-48,-35,-18,-6,-2,0],
		[0,4,17,34,42,32,15,-1,-15,-5,0],
		[0,-3,-16,-29,-41,-30,-13,4,15,4,0]
	]
]
var sections:Array[Dictionary]=[]

func insert_after(room_end:float,seed_id:int,stage:int)->float:
	var n:=sections.size()
	var key:=hash([seed_id,stage,n,"slope"])
	var index:=posmod(hash([seed_id,stage,"shape"])+n,PROFILES.size())
	# Keep each seed's previous width schedule: room origins, bridge and
	# gate positions depend on the exact number of samples in this slot.
	# Shape choice has its own per-join random stream, not another cycle.
	var profile:Array=PROFILES[index]
	# The final Plains/Mine slope leads to the crossing rather than
	# another room; keep the existing shape under its fixed landmarks.
	if not (stage in [0,1] and n==3):
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([seed_id,stage,n,"rolling-profile-v2"])
		var pool:Array=VARIANTS[index]
		var choice:=rng.randi_range(0,pool.size())
		if choice>0: profile=pool[choice-1]
	var samples:=scaled_profile(profile,key)
	var start:=ceilf((room_end+90)/64)*64
	var finish:=start+STEP*(samples.size()-1)
	sections.append({"start":start,"finish":finish,"samples":samples})
	return finish+64

static func scaled_profile(profile:Array,key:int)->PackedFloat32Array:
	var samples:=PackedFloat32Array(profile)
	if key&1: samples.reverse()
	var scale_factor:=.78+posmod(key>>1,33)*.01
	for i in samples.size(): samples[i]*=scale_factor
	return samples

static func legacy_profile(seed_id:int,stage:int,n:int)->PackedFloat32Array:
	var key:=hash([seed_id,stage,n,"slope"])
	var index:=posmod(hash([seed_id,stage,"shape"])+n,PROFILES.size())
	return scaled_profile(PROFILES[index],key)

func height(x:float)->float:
	for s in sections:
		if x<s.start: break
		if x>=s.finish: continue
		var t:float=(x-s.start)/STEP
		var i:=floori(t)
		return FLOOR+lerpf(s.samples[i],s.samples[i+1],t-i)
	return FLOOR

func limit(a:Vector2,b:Vector2)->float:
	var near:=1.0
	var dx:=b.x-a.x
	for s in sections:
		if maxf(a.x,b.x)<s.start or minf(a.x,b.x)>s.finish: continue
		for i in range(s.samples.size()-1):
			var x:float=s.start+i*STEP
			var lo:=0.0
			var hi:=near
			if absf(dx)<.00001:
				if a.x<x or a.x>x+STEP: continue
			else:
				var u:=(x-a.x)/dx
				var v:=(x+STEP-a.x)/dx
				lo=maxf(0,minf(u,v))
				hi=minf(near,maxf(u,v))
			if lo>=hi: continue
			var p:=a.lerp(b,lo)
			var q:=a.lerp(b,hi)
			var d0:=p.y-height(p.x)
			var d1:=q.y-height(q.x)
			if d0>.02: near=lo
			elif d1>.02: near=lerpf(lo,hi,maxf(0,-d0/(d1-d0)))
	return near

func strip(c,art:Texture2D,x:float,cam:float,a:float,b:float,h:float,w:float)->void:
	var u:=fposmod(x,w)/w
	var v:=u+STEP/w
	var p:=Vector2(x-cam,a)
	var q:=Vector2(x+STEP-cam,b)
	var down:=Vector2(0,h)
	var points:=PackedVector2Array([p,q,q+down,p+down])
	if not art:
		c.draw_colored_polygon(points,Color("#394352"))
		return
	c.draw_polygon(points,PackedColorArray([Color.WHITE]),
		PackedVector2Array([Vector2(u,0),Vector2(v,0),Vector2(v,1),Vector2(u,1)]),art)

func paint(c,cam:float,bounds:Rect2,stage:int,path)->void:
	var top=c.tex.get(["grass","cave_tile","ice_floor","night_grass"][stage])
	var base=c.tex.get(["underlay_plain","underlay_cave","","underlay_night"][stage])
	var left:=maxf(sections[0].start,cam+bounds.position.x)
	for i in range(floori(left/STEP),ceili((cam+bounds.end.x)/STEP)):
		var x:=i*STEP
		var a:=height(x)
		var b:=height(x+STEP)
		# Use world-space UVs so adjacent columns share the same stone strata.
		var src:=Vector2(644,16) if stage==2 else (Vector2(16,16) if stage==0 else Vector2(16,644))
		var u:=fposmod(x,256.0)*2.3
		var deep:=PackedVector2Array([Vector2(x-cam,a+26),Vector2(x+STEP-cam,b+26),Vector2(x+STEP-cam,700),Vector2(x-cam,700)])
		var uv:=PackedVector2Array()
		for j in 4:
			uv.append((src+Vector2(u+(STEP*2.3 if j==1 or j==2 else 0.0),(deep[j].y-340)*1.6))/1254.0)
		c.draw_polygon(deep,PackedColorArray([Color(.60,.66,.76) if stage==2 else Color(.58,.55,.63)]),uv,path.SURFACE)
		if stage==2:
			strip(c,top,x,cam,a,b,120,256)
		else:
			strip(c,base,x,cam,a+32,b+32,88,192)
			strip(c,top,x,cam,a,b,32,64)
