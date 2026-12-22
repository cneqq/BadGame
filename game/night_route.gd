extends RefCounted
## Stage IV only. All positions are in world pixels (Y is the foot plane).
## The two authored rooms lead back to the original seeded approach and boss yard.
const FLOOR := 421.0
const RAVINE := 465.0
const CAMP := 443.0
const XS := [320.0,512.0,896.0,1024.0,1088.0,1216.0,1600.0,1792.0]
const YS := [FLOOR,RAVINE,RAVINE,FLOOR,FLOOR,CAMP,CAMP,FLOOR]
# Rectangles preserve each image's aspect ratio. Source rows 309/443/380/334
# are the solid bases, not the transparent margins. Bury them by 1.5 px.
const SHORT_A := Rect2(515.0,386.16,83.72,83.72)  # .26
const TALL := Rect2(647.0,333.60,100.50,138.0)   # .30
const SHORT_B := Rect2(798.0,374.73,95.634,95.634) # .297
const STAIRS := Rect2(1320.0,350.98,121.52,97.72) # .28
const REFUGE := Rect2(1418.0,253.5,189.0,197.0)    # .5
const CART := Rect2(721,416.25,116.865,53.795)     # .265, wheel on the ravine floor
const FENCE := Rect2(1230,358,129.92,90.44)        # .28
# Only the bright horizontal stone rim catches landings. The open space,
# vines and flag have no additional body, so the low route is always valid.
const PIERS := [Rect2(524.1,397.1,57.5,6),Rect2(662,348.6,79.8,6),Rect2(808.4,387.2,65.6,6)]
const REFUGE_TOP := Rect2(1438,364.0,143,6)
# Source tread X spans (and corresponding source Y) are measured along the
# flat lips, ignoring isolated grass blades. Last tread joins the refuge.
const STEP_X := [1331.5,1342.7,1356.5,1370.7,1385.5,1402.6,1438.0]
const STEP_Y := [427.5,416.3,404.0,391.7,380.4,365.5]

static func height(x:float) -> float:
	if x<=XS[0] or x>=XS[-1]: return FLOOR
	for i in range(1,XS.size()):
		if x<=XS[i]: return lerpf(YS[i-1],YS[i],inverse_lerp(XS[i-1],XS[i],x))
	return FLOOR

static func step_deck(i:int) -> Rect2:
	return Rect2(STEP_X[i],STEP_Y[i],STEP_X[i+1]-STEP_X[i],4.0)

static func is_deck(r:Rect2) -> bool:
	if r in PIERS or r==REFUGE_TOP: return true
	if r.position.x<STEP_X[0] or r.position.x>=STEP_X[-1]: return false
	for i in range(STEP_Y.size()):
		if r==step_deck(i): return true
	return false

static func is_ladder(_r:Rect2) -> bool: return false

static func stair_surface(x:float) -> float:
	if x<STEP_X[0] and x>=STEP_X[0]-26.0: return CAMP
	if x>=REFUGE_TOP.position.x and x<=REFUGE_TOP.end.x: return REFUGE_TOP.position.y
	for i in range(STEP_Y.size()):
		if x>=STEP_X[i] and x<STEP_X[i+1]: return STEP_Y[i]
	return INF

static func walking_step(old_x:float,x:float,old_y:float) -> float:
	# No snap while jumping, falling, under a platform or stepping off its end.
	if minf(old_x,x)>STEP_X[-1]+12.0 or maxf(old_x,x)<STEP_X[0]-12.0: return INF
	var prev:=stair_surface(old_x)
	if prev==INF or absf(old_y-prev)>.08: return INF
	var next:=stair_surface(x)
	return next if next!=INF and absf(next-prev)<=16 else INF

static func add_room(s:Dictionary,index:int,variation:bool) -> void:
	# Variation adjusts patrol spawns, not navigable geometry. Read the same RNG
	# inputs as the replaced early rooms, preserving the later seed stream.
	var drift:=18.0 if variation else -18.0
	if index==0:
		s.chunks.append({"id":"ruined_aqueduct","origin":320.0,"mirrored":false})
		s.scaffolds.append_array(PIERS)
		for f:Array in [[3,570.0+drift],[0,735.0-drift]]:
			s.enemies.append([f[0],f[1],height(f[1]),0.0,0.0])
	else:
		s.chunks.append({"id":"abandoned_camp","origin":1088.0,"mirrored":false})
		s.scaffolds.append(REFUGE_TOP)
		for i in range(STEP_Y.size()): s.scaffolds.append(step_deck(i))
		for f:Array in [[1,1585.0+drift],[3,1260.0-drift]]:
			s.enemies.append([f[0],f[1],height(f[1]),0.0,0.0])

static func segment_limit(a:Vector2,b:Vector2) -> float:
	# Intersect the actual piecewise-linear earth; Ignore projectiles in the
	# unchanged flat boss yard, whose floor is handled by the normal model.
	if minf(a.x,b.x)>XS[-1] or maxf(a.x,b.x)<XS[0]: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	for i in range(XS.size()-1):
		var lo:=0.0
		var hi:=near
		if absf(dx)<.00001:
			if a.x<XS[i] or a.x>XS[i+1]: continue
		else:
			var u:float=(XS[i]-a.x)/dx
			var v:float=(XS[i+1]-a.x)/dx
			lo=maxf(0.0,minf(u,v))
			hi=minf(near,maxf(u,v))
		if lo>=hi: continue
		var p:=a.lerp(b,lo)
		var q:=a.lerp(b,hi)
		var d0:=p.y-height(p.x)
		var d1:=q.y-height(q.x)
		if d0>.02: near=minf(near,lo)
		elif d1>.02: near=minf(near,lerpf(lo,hi,clampf(-d0/(d1-d0),0.0,1.0)))
	return near
