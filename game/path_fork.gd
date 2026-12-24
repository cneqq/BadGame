extends RefCounted
## A fork replaces one unoccupied inter-room rolling section, never the room,
## its occupants or the progression gate. The valley floor is the *same*
## sampled mesh used for actor/projectile collision and for rendering.
const SPAN := 320.0
const BANK := 96.0
const DEPTH := 128.0
const WIDTH := 72.0

static func install(w,stage:int,s:Dictionary)->void:
	if stage not in [1,2]: return
	# Keep placement independent of the combat, loot and room-order streams.
	if posmod(hash([w.run_seed,stage,"fork-presence"]),4)==0: return
	var target:Dictionary={}
	for kind in ["chest","crate"]:
		for obj:Dictionary in s.loot:
			if obj.get("bridge_prize",false) or obj.kind!=kind or obj.get("indoor",false) or obj.has("cache") or obj.has("secret") or obj.has("key_cache"): continue
			if absf(obj.foot.y-w.floor_y_at(stage,obj.foot.x))>.05: continue
			target=obj
			break
		if not target.is_empty(): break
	if target.is_empty(): return
	var sites:Array=[]
	for i in range(s.terrain.sections.size()-1):
		var sec:Dictionary=s.terrain.sections[i]
		var l:float=sec.start
		if sec.finish-l<SPAN or not _clear(s,l,sec.finish): continue
		sites.append(sec)
	if sites.is_empty(): return
	var chosen:Dictionary=sites[posmod(hash([w.run_seed,stage,"fork-site"]),sites.size())]
	var left:float=chosen.start
	var samples:PackedFloat32Array=chosen.samples.duplicate()
	for i in samples.size():
		var x:=i*32.0
		samples[i]=DEPTH*clampf(minf(x,SPAN-x)/BANK,0.0,1.0)
	chosen.samples=samples
	var decks:Array[Rect2]=[]
	for dx:float in [64,184]:
		decks.append(Rect2(left+dx,w.FLOOR-10.0,WIDTH,14))
	if stage==1: s.scaffolds.append_array(decks)
	var foot:=Vector2(left+SPAN*.5,w.FLOOR+DEPTH)
	target.foot=foot
	s.fork={"left":left,"right":left+SPAN,"decks":decks,"reward_foot":foot,"reward_id":target.id}
	# Flush lanterns/crystals flank the existing reward on the flat floor.
	if stage==1:
		for dx:float in [-43,43]: w._add_prop(s,"lantern",foot.x+dx,foot.y)
	else:
		w._add_light(s,foot.x,foot.y-35,123,Color("#91d8ff"))

static func _clear(s:Dictionary,left:float,right:float)->bool:
	var area:=Rect2(left-23,0,right-left+46,720)
	for r:Rect2 in s.rocks+s.scaffolds+s.ladders:
		if r.intersects(area): return false
	for p:Dictionary in s.props:
		if Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h).intersects(area): return false
	for obj:Dictionary in s.loot:
		if area.grow(26).has_point(obj.foot): return false
	for spawn:Array in s.enemies:
		if spawn[1]>area.position.x-45 and spawn[1]<area.end.x+45: return false
	return true

# World-space movement on the two banks, at the same speed per unit of
# path length as on level ground. Split steps that cross a grade boundary:
# no frame-rate-dependent slowdown, and no change to airborne motion.
static func surface_dx(f:Dictionary,x:float,dx:float)->float:
	if f.is_empty() or is_zero_approx(dx): return dx
	var left:float=f.left
	if maxf(x,x+dx)<=left or minf(x,x+dx)>=left+SPAN: return dx
	var dir:=signf(dx)
	var remain:=absf(dx)
	var val:=x
	var boundaries:=[left,left+BANK,left+SPAN-BANK,left+SPAN]
	if dir<0: boundaries.reverse()
	for b:float in boundaries:
		if (b-val)*dir<=.00001: continue
		var m:=_cost(left,val+dir*.001)
		var dist:=absf(b-val)*m
		if remain<=dist: return val-x+dir*remain/m
		remain-=dist
		val=b
	return val-x+dir*remain

static func _cost(left:float,x:float)->float:
	var offset:=x-left
	return Vector2(BANK,DEPTH).length()/BANK if (offset>0 and offset<BANK) or (offset>SPAN-BANK and offset<SPAN) else 1.0
