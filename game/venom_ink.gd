extends RefCounted

const Path=preload("res://game/poison_spit_path.gd")
const Move=preload("res://game/creep_behaviors.gd")
const Night=preload("res://game/night_butcher.gd")
const ACID:=Color("#b2f457")
const HOT:=Color("#f1ffc1")
static var halo:CanvasTexture
static var vapor:ImageTexture

# Bake soft masks once. No fullscreen passes or particle nodes on mobile.
static func prepare()->void:
	if halo!=null: return
	var noise:=FastNoiseLite.new()
	noise.seed=73
	noise.frequency=.061
	noise.fractal_octaves=4
	var soft:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	var cloud:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var r:=Vector2(x-47.5,y-47.5).length()/47.5
			var n:=noise.get_noise_2d(x,y)
			var a:=1.0-smoothstep(.15,1.0,r+.29*n)
			soft.set_pixel(x,y,Color(1,1,1,pow(maxf(0,1-r*r),3)))
			cloud.set_pixel(x,y,Color(1,1,1,a*clampf(.55+n,.06,1)))
	halo=CanvasTexture.new()
	halo.diffuse_texture=ImageTexture.create_from_image(soft)
	halo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	halo.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	vapor=ImageTexture.create_from_image(cloud)

static func glow(v,at:Vector2,w:float,h:float,col:Color,alpha:float)->void:
	if halo==null: prepare()
	var size:=Vector2(w,h)
	v.draw_texture_rect(halo,Rect2(at-size*.5,size),false,Color(col,alpha))

static func bloom(v,at:Vector2,radius:float,color:Color)->void:
	if radius<=0 or color.a<=0: return
	glow(v,at,radius*2,radius*2,color,color.a)

static func fog(v,e:Dictionary,front:bool)->void:
	var radius:float=Night.RADII.mist
	var remaining:float=e.mist_life
	var x:float=e.x-v.cam
	if x< -350 or x>1310 or remaining<=0: return
	var age:=Night.MIST_LIFE-remaining
	var t:float=v.model.elapsed
	var base:=Vector2(x,e.y)
	var fade:=smoothstep(0,.20,remaining)
	var bloom:=smoothstep(0,.24,age)
	var pulse:=exp(-7*fposmod(age,.72))
	if not front:
		glow(v,base-Vector2(0,31),radius*2.7,148,Color("#648e39"),fade*(.40+.20*pulse))
		glow(v,base,radius*2.4,29,Color("#c3ed67"),fade*.54)
		# Footprint stays at the true damage radius, even as the gas rises.
		v.draw_line(base-Vector2(radius,1),base+Vector2(radius,-1),Color("#cce67b",.55*fade),1.6,true)
		for side in [-1,1]:
			glow(v,base+Vector2(side*radius,-2),21,13,HOT,fade*.74)
	for i in (9 if front else 15):
		var phase:=i*2.399+(1.4 if front else 0.0)
		var u:=fposmod(age*.81+phase*.37,1.0)
		var side:=sin(phase)
		var spread:=radius*(.54+.26*bloom)
		var rise:=(15.0 if front else 53.0)*u*(.4+.6*bloom)
		var at:=base+Vector2(side*spread+sin(t*3+phase+u*4)*10,-5-rise)
		var size:=Vector2(66+24*cos(phase+t*2),28 if front else 63)*(1+.37*u)
		var color:=Color("#bedb69") if front else Color("#38562f").lerp(Color("#9bc854"),.5+.45*cos(phase+u*3))
		var opacity:=fade*sin(PI*u)*(.48 if front else .86)
		v.draw_texture_rect(vapor,Rect2(at-size*.5,size),false,Color(color,opacity))
	if front:
		for i in 12:
			var u:=fposmod(age*.95+i*.618,1)
			var p:=base+Vector2(sin(i*3.81)*radius*.87+sin(i+6*u)*6,-4-u*(24+i%4*11))
			v.draw_circle(p,1.45-.7*u,Color("#deff8a",fade*sin(PI*u)*.85),true,-1,true)

static func bead(v,p:Vector2,r:float,a:float)->void:
	v.draw_circle(p,r,Color("#254626",a),true,-1,true)
	v.draw_circle(p-Vector2(0,r*.09),r*.81,Color(ACID,a),true,-1,true)
	v.draw_circle(p-Vector2(.23,.36)*r,r*.28,Color(HOT,a),true,-1,true)

static func spit(v,b:Dictionary)->void:
	var at:=Vector2(b.pos)-Vector2(v.cam,0)
	var age:=float(b.age)/Path.DURATION
	glow(v,at,50,45,ACID,.39)
	var last:=at
	# Walk backwards along the same segmented parabola as collision.
	for j in range(1,9):
		var u:=maxf(0,age-j*.021)
		var k:=minf(Path.SEGMENTS-.0001,u*Path.SEGMENTS)
		var i:=floori(k)
		var p:=Path._knot(b.origin,b.target,i).lerp(Path._knot(b.origin,b.target,i+1),k-i)-Vector2(v.cam,0)
		var f:=1-j/10.0
		v.draw_line(last,p,Color("#81cc39",f),8*f,true)
		if j==4 or j==7: bead(v,p+Vector2(0,j*1.35),3*f+1,.84)
		last=p
		if u==0: break
	bead(v,at,7.2,1)

static func surface(v,p:Dictionary,x:float)->float:
	return v.model.floor_y_at(x) if p.terrain else p.pos.y

static func pool(v,p:Dictionary)->void:
	var b:Vector2=p.bounds
	if b.y<v.cam-160 or b.x>v.cam+1120 or b.y<=b.x: return
	var age:float=Move.POOL_TIME-p.life
	var fade:=smoothstep(0,.34,p.life)
	var spread:=smoothstep(0,Move.POOL_DELAY,age)
	var start:=lerpf(p.pos.x,b.x,.12+.88*spread)
	var end:=lerpf(p.pos.x,b.y,.12+.88*spread)
	var last:=Vector2.ZERO
	var last_top:=Vector2.ZERO
	for i in 25:
		var u:=i/24.0
		var x:=lerpf(start,end,u)
		var y:=surface(v,p,x)
		var foot:=Vector2(x-v.cam,y)
		var h:=sin(PI*u)*(.72+.28*fade)*(4+.7*sin(x*.32-age*6)+.6*cos(x*.61+age*8))
		var top:=foot-Vector2(0,h)
		if i%4==2: glow(v,foot,41,23,ACID,fade*.34)
		if i>0 and absf(foot.y-last.y)<10:
			v.draw_line(last+Vector2(0,2),foot+Vector2(0,2),Color("#233317",fade*.74),4,true)
			v.draw_polygon(PackedVector2Array([last_top,top,foot+Vector2(0,2),last+Vector2(0,2)]),
				PackedColorArray([Color(ACID,fade),Color(ACID,fade),Color("#50932e",fade),Color("#50932e",fade)]))
			v.draw_line(last_top,top,Color(HOT,fade*(.58+.32*sin(u*22+age*7))),1.25,true)
		last=foot
		last_top=top
	for i in 7:
		var u:=fposmod(age*(1.15+.13*(i%3))+i*.618,1)
		var x:=lerpf(start,end,.1+.8*fposmod(i*.382+.13,1))
		var center:=Vector2(x-v.cam,surface(v,p,x)-2)
		if u<.65:
			var radius:=sin(u*3.4)*3.2
			v.draw_arc(center,radius,PI,TAU,9,Color(HOT,fade*.86),1.2,true)
		else:
			var k:=(u-.65)/.35
			v.draw_circle(center+Vector2(sin(i)*k*6,-3-10*sin(k*PI)),1.6-k,Color(ACID,fade*(1-k)),true,-1,true)

static func impact(v,at:Vector2,t:float)->void:
	glow(v,at,78,36,ACID,.66*(1-t))
	for i in 9:
		var k:=minf(1,t*(1+.12*(i%4)))
		var p:=at+Vector2((i-4)*9*k,-(13+6*(i%3))*4*k*(1-k))
		bead(v,p,3.8-2.7*k,1-k)
