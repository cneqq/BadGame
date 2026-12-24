extends RefCounted
# Ground mesh is derived from the same world heights as collision. A common
# material on all slopes, flat land and pit walls keeps the texture phase stable.
const World=preload("res://game/world.gd")
const MATERIALS=[
	preload("res://assets/terrain_continuous/plains.png"),
	preload("res://assets/terrain_continuous/cave.png"),
	preload("res://assets/terrain_continuous/ice.png"),
	preload("res://assets/terrain_continuous/night.png")]
const ROCK=preload("res://assets/terrain_continuous/rock.png")
const ICE_ROCK=preload("res://assets/terrain_continuous/ice_rock.png")

static func quad(c,art:Texture2D,a:Vector2,b:Vector2,depth:float,u:float,v:float,src_y:float,src_h:float,tint:Color)->void:
	var h:=float(art.get_height())
	c.draw_polygon(PackedVector2Array([a,b,b+Vector2(0,depth),a+Vector2(0,depth)]),
		PackedColorArray([tint]),PackedVector2Array([Vector2(u,src_y/h),Vector2(v,src_y/h),Vector2(v,(src_y+src_h)/h),Vector2(u,(src_y+src_h)/h)]),art)

static func rear(c,path,art:Texture2D,left:float,right:float)->void:
	if not path.pit() and not path.bridge(): return
	var a:=maxf(left,path.left)
	var b:=minf(right,path.left+path.span())
	if b<=a: return
	var depth:float=path.depth()+260.0
	for i in range(floori(a/64),ceili(b/64)):
		var x:=maxf(a,i*64.0)
		var end:=minf(b,(i+1)*64.0)
		var u:=fposmod(x,float(art.get_width()))/art.get_width()
		var v:=u+(end-x)/art.get_width()
		var p:=Vector2(x-c.cam,path.FLOOR)
		var q:=Vector2(end-c.cam,path.FLOOR)
		# Subdued wall inside the hole. Its highlights remain much darker
		# than the solid rim, and it has no grass or snow crown.
		var top:=float(art.get_height())*.50
		quad(c,art,p,q,depth,u,v,top,float(art.get_height())-top,Color(.36,.40,.48))

static func paint_rear(c,bounds:Rect2)->void:
	var m=c.model
	var art:Texture2D=MATERIALS[m.stage]
	var left:float=bounds.position.x+c.cam
	var right:float=bounds.end.x+c.cam
	rear(c,m.world.crossing(m.stage),art,left,right)
	var gap=m.world.short_gap(m.stage)
	if gap:
		rear(c,gap,art,left,right)
		var a:float=maxf(left,gap.left)-c.cam
		var b:float=minf(right,gap.left+gap.span())-c.cam
		if b>a:
			# The shaft fades into darkness; don't paint the sentinel as a
			# walkable bottom or an invisible platform under the camera.
			var dark:=Color("#0b111c")
			var top:=Color(.03,.05,.08,.28)
			c.draw_polygon(PackedVector2Array([Vector2(a,gap.FLOOR),Vector2(b,gap.FLOOR),Vector2(b,gap.FLOOR+180),Vector2(a,gap.FLOOR+180)]),PackedColorArray([top,top,dark,dark]))
			c.draw_rect(Rect2(a,gap.FLOOR+180,b-a,gap.VOID_DEPTH-180),dark)

# Shared mesh/debug breakpoints: both sample the real floor on each side of a step.
static func surface_cuts(m,left:float,right:float,paths:Array)->Array[float]:
	var cuts:Array[float]=[left,right]
	for i in range(floori(left/64)+1,ceili(right/64)):
		cuts.append(i*64.0)
	var region_edges:Array=[World.Forest.SLOPE_EDGES,World.Cave.BREAKS,World.Ice.RIDGE_X,World.NightRoute.XS][m.stage]
	for x in region_edges:
		if x>left and x<right: cuts.append(x)
	for path in paths:
		for x in path.terrain_cuts():
			if x>left and x<right: cuts.append(x)
	# Include every rolling-ground interpolation knot.
	for s in m.world.rolling(m.stage).sections:
		for i in s.samples.size():
			var x:float=s.start+i*32
			if x>left and x<right: cuts.append(x)
	cuts.sort()
	return cuts

static func paint(c,bounds:Rect2)->void:
	var m=c.model
	var art:Texture2D=MATERIALS[m.stage]
	var w:=float(art.get_width())
	var left:float=bounds.position.x+c.cam
	var right:float=bounds.end.x+c.cam
	var paths:Array=[m.world.crossing(m.stage)]
	var gap=m.world.short_gap(m.stage)
	if gap: paths.append(gap)
	var cuts:=surface_cuts(m,left,right,paths)
	for i in range(cuts.size()-1):
		var x0:=cuts[i]
		var x1:=cuts[i+1]
		if x1-x0<.001: continue
		var mid:=(x0+x1)*.5
		var open_bridge:=false
		for path in paths:
			if path.inside(mid) and (path.bridge() or path==gap): open_bridge=true
		if open_bridge: continue
		var y0:float=m.floor_y_at(x0+.001)
		var y1:float=m.floor_y_at(x1-.001)
		var a:=Vector2(x0-c.cam,y0)
		var b:=Vector2(x1-c.cam,y1)
		var u:=fposmod(x0,w)/w
		var v:=u+(x1-x0)/w
		var cap:=32.0 if m.stage!=2 else 34.0
		quad(c,art,a,b,cap,u,v,0,cap,Color.WHITE)
		body(c,art,a+Vector2(0,cap),b+Vector2(0,cap),u,v,cap,550-c.camera_lift)

	for path in paths:
		for step:Rect2 in path.escape_steps():
			var r:=step
			r.position.x-=c.cam
			var len:=0.0
			while len<r.size.x-.001:
				var u:=fposmod(step.position.x+len,w)/w
				var part:=minf(r.size.x-len,(1-u)*w)
				var a:=r.position+Vector2(len,0)
				quad(c,art,a,a+Vector2(part,0),r.size.y,u,u+part/w,0,r.size.y,Color.WHITE)
				len+=part


# The subsurface uses global elevation, so adjacent staircase risers share
# the very same rock pattern. Only the thin surface crown follows each slope.
static func body(c,art:Texture2D,a:Vector2,b:Vector2,u:float,v:float,cap:float,bottom:float)->void:
	var h:=float(art.get_height())
	var size:=h-cap
	var base:=421.0+cap
	for k in range(floori((minf(a.y,b.y)-base)/size),ceili((maxf(bottom,maxf(a.y,b.y)+2)-base)/size)):
		var top:=base+k*size
		var end:=top+size
		var aa:=a
		var bb:=b
		var lu:=u
		var rv:=v
		if aa.y>=end and bb.y>=end: continue
		if aa.y>end:
			var t:=(end-aa.y)/(bb.y-aa.y)
			aa=aa.lerp(bb,t)
			lu=lerpf(u,v,t)
		if bb.y>end:
			var t:=(end-a.y)/(b.y-a.y)
			bb=a.lerp(b,t)
			rv=lerpf(u,v,t)
		aa.y=maxf(aa.y,top)
		bb.y=maxf(bb.y,top)
		var inverse:=posmod(k,2)==1
		var ya:=h-(aa.y-top) if inverse else cap+(aa.y-top)
		var yb:=h-(bb.y-top) if inverse else cap+(bb.y-top)
		var yc:=cap if inverse else h
		var verts:=PackedVector2Array([aa,bb])
		var uv:=PackedVector2Array([Vector2(lu,ya/h),Vector2(rv,yb/h)])
		if bb.y<end-.001:
			verts.append(Vector2(bb.x,end))
			uv.append(Vector2(rv,yc/h))
		if aa.y<end-.001:
			verts.append(Vector2(aa.x,end))
			uv.append(Vector2(lu,yc/h))
		if verts.size()>=3:
			c.draw_polygon(verts,PackedColorArray([Color.WHITE]),uv,art)
