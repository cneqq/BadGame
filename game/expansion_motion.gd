extends RefCounted
const Venom=preload("res://game/venom_ink.gd")
## Bottom-center coordinates. The caller owns transforms and the playback clock.
const Bounds = preload("res://game/expansion_bounds.gd")
const ROOT := "res://assets/expansion/atlases/"
var textures := {}

func sprite(c:CanvasItem, sheet:String, index:int, feet:Vector2, width:float, alpha:=1.0, crop:=1.0, tint:=Color.WHITE) -> void:
	if width<=0 or alpha<=0 or crop<=0: return
	if not textures.has(sheet):
		textures[sheet] = load(ROOT+sheet+".webp")
	var src:Rect2=Bounds.RECTS[sheet][index]
	src.size.y*=crop
	var size:=src.size*(width/src.size.x)
	c.draw_texture_rect_region(textures[sheet],Rect2(feet-Vector2(width*.5,size.y),size),src,Color(tint,alpha*tint.a))

func sparks(c:CanvasItem, pos:Vector2, age:float, tint:Color, count:=9) -> void:
	if age<0 or age>.64: return
	for i in count:
		var v:=Vector2(cos(i*2.4)*(55+7*i),-95-(i*47)%120)
		var point:=pos+v*age+Vector2.DOWN*330*age*age
		c.draw_line(point,point-(v+Vector2.DOWN*660*age)*.028,Color(tint,1-age/.64),2.3,true)

func reward(c:CanvasItem, pos:Vector2, age:float) -> void:
	if age<0 or age>.85: return
	for i in 4:
		var t:=age-i*.047
		if t<0 or t>.7: continue
		var point:=pos+Vector2((i-1.5)*35*t,-(180+i*19)*t+298*t*t)
		var shade:=Color(1,.76,.22,clampf((.7-t)*6,0,1))
		c.draw_circle(point,3.8,shade)
		c.draw_line(point-Vector2(1,2),point+Vector2(-1,1),Color(1,.98,.69,shade.a),1.5)

func play(c:CanvasItem, kind:String, p:Vector2, t:float, sample_reward:=true) -> void:
	# Negative time is the idle pose. One-shots settle on their final frame.
	var u:=smoothstep(0,.27,t)
	match kind:
		"chest","rare","epic":
			var id:int={"chest":0,"rare":2,"epic":8}[kind]
			if t<.1:
				sprite(c,"loot",id,p+Vector2.RIGHT*(sin(t*90)*2 if t>0 else 0),50)
			else:
				var k:=smoothstep(.1,.32,t)
				# Reveal the lid upwards while keeping the foot stationary.
				if not textures.has("loot"): textures.loot=load(ROOT+"loot.webp")
				var lid:Rect2=Bounds.RECTS.loot[id+1]
				var height:=lid.size.y*50/lid.size.x
				var seam:=roundf(lid.size.y*.43)
				var top:=Rect2(lid.position.x,lid.position.y,lid.size.x,seam)
				var base:=Rect2(lid.position.x,lid.position.y+seam,lid.size.x,lid.size.y-seam)
				var bottom_h:=height*base.size.y/lid.size.y
				var lid_h:=(height-bottom_h)*(.35+.65*k)
				var corner:=p-Vector2(25,bottom_h)
				c.draw_texture_rect_region(textures.loot,Rect2(corner,Vector2(50,bottom_h)),base)
				c.draw_texture_rect_region(textures.loot,Rect2(corner-Vector2(0,lid_h),Vector2(50,lid_h)),top)
				if k<1:
					c.draw_circle(p-Vector2(0,30),12+20*k,Color(1,.8,.25,.55*(1-k)))
				if sample_reward: reward(c,p-Vector2(0,35),t-.14)
		"crate","barrel":
			var bomb:=kind=="barrel"
			if t<0:
				sprite(c,"loot",6 if bomb else 4,p,36)
				return
			sprite(c,"loot",7 if bomb else 5,p,46,.78)
			sparks(c,p-Vector2(0,19),t,Color("#ffc276"))
			if t<.5:
				for i in 7:
					var v:=Vector2(110*cos(i*2.4),-115-i*17)
					var q:=p+v*t+Vector2(0,412*t*t-16)
					if q.y<p.y: c.draw_line(q,q+Vector2.from_angle(i+t*13)*8,Color(.72,.42,.24,1-t*2),4)
				if bomb: Venom.glow(c,p-Vector2(0,21),202,126,Color("#ff962f"),.72*(1-t*2))
				if bomb: sprite(c,"combat",9,p,65+75*smoothstep(0,.24,t),1-smoothstep(.12,.49,t))
		"lever","gate","altar","hatch":
			var id:int={"gate":0,"lever":2,"altar":4,"hatch":10}[kind]
			var w:=88.0 if kind=="gate" else 61.0
			if kind=="gate":
				sprite(c,"events",1,p,w)
				if u<1:
					var bars:Rect2=Bounds.RECTS.events[0]
					var scale:=w/bars.size.x
					# Move only the portcullis. Leave the stone surround fixed.
					var rise:=floorf(150*u)
					var strip:=Rect2(bars.position+Vector2(76,112+rise),Vector2(134,150-rise))
					c.draw_texture_rect_region(textures.events,Rect2(p+Vector2(-67,-162)*scale,strip.size*scale),strip)
			else:
				sprite(c,"events",id,p,w,1-u)
				sprite(c,"events",id+1,p,w,u)
			if kind=="altar" and t>=0: sparks(c,p-Vector2(0,32),t,Color.CORAL)
		"lift":
			var y:=64*smoothstep(0,1.3,t)
			for side in [-1,1]:
				c.draw_line(p+Vector2(29*side,-132),p+Vector2(29*side,-y-10),Color.SLATE_GRAY,2)
			sprite(c,"mine",0,p-Vector2(0,y),74)
		"winch":
			sprite(c,"mine",1,p,68)
			var center:=p-Vector2(0,26)
			c.draw_line(center,center+Vector2.from_angle(smoothstep(0,1.3,t)*TAU*2)*16,Color.BISQUE,3)
		"ice":
			if t<.42: sprite(c,"ice",4 if t<0 else 5,p,95)
			elif t<1:
				var fall:=t-.42
				sprite(c,"ice",6,p+Vector2.DOWN*280*fall*fall,95,1-fall/.58)
				sparks(c,p,fall,Color.LIGHT_BLUE)
		"rocks","icicles":
			var fall:=maxf(t,0)
			if fall<.46:
				sprite(c,"ice" if kind=="icicles" else "mine",7 if kind=="icicles" else 5,p-Vector2(0,100-470*fall*fall),68)
			else: sparks(c,p,t-.46,Color.LIGHT_STEEL_BLUE)
		"dash","hit","upgrade","purchase","branch":
			if t<0: return
			if kind=="purchase": reward(c,p,t)
			elif kind=="upgrade" or kind=="branch":
				sprite(c,"supply",8 if kind=="upgrade" else 9,p,24+10*u,1-smoothstep(.24,.57,t))
				sparks(c,p,t,Color.GOLD)
			else:
				sprite(c,"combat",10 if kind=="dash" else 11,p,32+u*42,1-smoothstep(.05,.29,t))

func well(c:CanvasItem,p:Vector2,age:float,time:float) -> void:
	# events/well is the exact supplied alpha region. Only the light changes;
	# the stone stays anchored to its platform before and after the draw.
	var ready:=age<0.0
	var water:=Color("#73d9ff")
	if ready:
		var pulse:=sin(time*2.7)*.5+.5
		c.draw_circle(p-Vector2(0,24),23.0+4.0*pulse,Color(water,.09+.07*pulse))
	sprite(c,"events",8,p,51.0,1.0,1.0,Color.WHITE if ready else Color("#77848e"))
	if ready:
		var y:=p.y-64.0+2.6*sin(time*2.5)
		var drop:=Vector2(p.x,y)
		c.draw_colored_polygon(PackedVector2Array([drop-Vector2(0,8),drop+Vector2(5,0),drop+Vector2(3,5),drop+Vector2(-3,5),drop+Vector2(-5,0)]),water)
		c.draw_line(drop+Vector2(-2,1),drop+Vector2(-1,-2),Color("#dcf7ff"),1.4,true)
	elif age<.64:
		var t:=age/.64
		c.draw_arc(p-Vector2(0,23+12*t),6+28*sqrt(t),0,TAU,22,Color(water,.72*(1.0-t)),2.0,true)
		sparks(c,p-Vector2(0,27),age,water,6)

func weather(c:CanvasItem, stage:int, cam:float, time:float) -> void:
	for i in (38 if stage==2 else 13):
		var phase:=time*(.8+.06*(i%6))+i*3.71
		var x:=fposmod(i*187.3-cam*.4+sin(phase)*15,1024)-32
		var y:=fposmod(i*79+time*(32+i%5*7),490)
		match stage:
			0: sprite(c,"plains",11,Vector2(x,y),6+2*sin(phase),.5)
			1:
				if y<290: c.draw_line(Vector2(x,y),Vector2(x,y+6),Color(.6,.81,1,.26),1)
			2: c.draw_circle(Vector2(x,y),1+i%3*.45,Color(.85,.96,1,.52))
			3: c.draw_circle(Vector2(x,470-y*.7),1.6,Color(1,.7,.32,.35+.3*sin(phase)))

# Decoration is sampled from world coordinates, not screen coordinates.
# Ask for the same ground height as collision/terrain at every blade stem.
static func grass_roots(cam:float, world_width:float, floor_at:Callable) -> PackedVector2Array:
	var roots:=PackedVector2Array()
	const STRIDE:=176
	var first:=maxi(0,floori((cam-120.0)/STRIDE))
	var last:=mini(ceili(world_width/STRIDE),ceili((cam+1020.0)/STRIDE))
	for cell in range(first,last):
		if cell%5==2: continue # leave open patches between clumps
		var clump_x:=float(cell*STRIDE+36+(cell*53)%83)
		for blade in range(6):
			var x:=clump_x+blade*3.0-7.5
			if x<12 or x>world_width-12 or x<cam-24 or x>cam+984: continue
			roots.append(Vector2(x,float(floor_at.call(x))+.75))
	return roots

func scenery(c:CanvasItem, stage:int, cam:float, time:float, world_width:float, floor_at:Callable) -> void:
	match stage:
		0:
			for world_foot in grass_roots(cam,world_width,floor_at):
				var stem:=world_foot-Vector2(cam,0)
				var wind:=sin(time*2.7+world_foot.x*.07)
				var tip:=stem+Vector2(3.0+wind*5.0,-7.0-fposmod(world_foot.x*11,12.0))
				c.draw_colored_polygon(PackedVector2Array([stem,stem+Vector2.RIGHT*2,tip]),Color("#929953"))
		1:
			var x:=fposmod(time*55-cam*.52,1100)-70
			var center:=Vector2(x,139+14*sin(time*2.4))
			var flap:=sin(time*17)
			for side in [-1,1]:
				c.draw_colored_polygon(PackedVector2Array([center,center+Vector2(13*side,10*flap),center+Vector2(6*side,5*flap+4),center+Vector2(0,4)]),Color("#142033"))
			c.draw_circle(center,3,Color("#142033"))
		2:
			if 594-cam < -28 or 594-cam > 988: return
			var foot:=Vector2(594-cam,float(floor_at.call(594.0))+.5)
			sprite(c,"ice",10,foot,41,.76)
			var pulse:=.5+.5*sin(time*3)
			c.draw_circle(foot-Vector2(0,14),14+6*pulse,Color(.42,.91,1,.1*pulse))
		3:
			var foot:=Vector2(1160-cam,201+sin(time*1.6)*8)
			sprite(c,"night",11,foot,40,.38+.1*cos(time*2))

func cast(c:CanvasItem, a:Dictionary, toe:Vector2, cam:float) -> void:
	if a.is_empty(): return
	var t:=clampf(float(a.age)/maxf(.001,float(a.duration)),0,1)
	if a.phase=="tell" and a.kind=="mole":
		sprite(c,"combat",2,Vector2(a.spot)-Vector2(cam,0),58,.25+.45*t)
	if a.phase=="move" and a.kind=="ram":
		var side:=signf(a.spot.x-a.start.x)
		for i in 5:
			var k:=fposmod(t*2+i*.2,1.0)
			c.draw_circle(toe+Vector2(-side*(13+34*k),-3-13*k),2+4*k,Color(.88,.7,.42,.55*(1-k)))
