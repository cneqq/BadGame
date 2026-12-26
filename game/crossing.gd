extends RefCounted
const FLOOR := 421.0
const WALL_CLEARANCE := 40.0
const DEPTH := 144.0
const SPAN := 428.0
const LENGTH := 560.0
const ICE_SPAN := 960.0
const ICE_DEPTH := 400.0
var descent := 0.0
var widening := 0.0
var origin_x:=0.0
var hinge_near:=false
func span()->float: return ICE_SPAN+widening if stage==2 else SPAN
func depth()->float: return ICE_DEPTH if stage==2 else DEPTH
func terrain_cuts()->Array[float]:
	var result:Array[float]=[left,left+span()]
	if stage!=2 and pit():
		for i in 8: result.append(left+252+i*22)
	return result
var left:=0.0
var stage:=0
var opened:=-1.0
var broken:=-1.0
const ROCK_DAMAGE:=80.0
const WARNING:=.73
const FALL_TIME:=.41
const ROCK_RADIUS:=17.0
var rock_at:=-1.0
var next_rock:=4.0
var target:=Vector2.ZERO

const SURFACE=preload("res://assets/crossing_surfaces.webp")
const LOWER_TIME:=1.05
var return_fx:=0.0
var mine_floor:=false

func ready_to_walk()->bool:
	return opened>=LOWER_TIME

func texture_band(c,x:float,y:float,w:float,h:float,source:Vector2,tint:Color,offset:=0.0,screen_y:=-1.0)->void:
	var u:=0.0
	while u<w:
		var col:=fposmod(offset+u,252.0)
		var length:=minf(w-u,252-col)
		if length<.001:
			u+=.001
			continue
		c.draw_texture_rect_region(SURFACE,Rect2(x+u,y,length+.5,h),Rect2(source+Vector2(col*2.35,maxf(0,screen_y)*.77),Vector2(length*2.35,588 if screen_y<0 else h*.77)),tint)
		u+=length

func bed(c,x:float,y:float,w:float,cam:float)->void:
	var src:=Vector2(644,16) if stage==2 else (Vector2(16,16) if stage==0 and not mine_floor else Vector2(16,644))
	texture_band(c,x,y,w,287,src,Color(.60,.66,.76) if stage==2 else Color(.58,.55,.63),cam+x)

func draw_span(c,x:float,ink)->void:
	var hinge:=Vector2(x if hinge_near else x+SPAN,FLOOR)
	var t:=clampf(opened/LOWER_TIME,0,1)
	var angle:=PI*.5*(1.0-t*t)
	var along:=Vector2(cos(angle) if hinge_near else -cos(angle),-sin(angle))
	var down:=Vector2(-along.y,along.x) if hinge_near else Vector2(along.y,-along.x)
	var end:=hinge+along*SPAN
	ink.play(c,"lever",Vector2(x-56,FLOOR),opened)
	c.draw_line(hinge+down*10,end+down*10,Color("#171720"),24,true)
	for j in 18:
		var a:=hinge+along*(SPAN*j/18.0)
		var b:=a+along*(SPAN/18.0-1)
		var uv:=Vector2(651+(j%4)*133,634+(j%9)*62)/1254
		var u:=Vector2(.095,0)
		var v:=Vector2(0,.036)
		c.draw_polygon(PackedVector2Array([a,b,b+down*19,a+down*19]),PackedColorArray([Color.WHITE]),PackedVector2Array([uv,uv+u,uv+u+v,uv+v]),SURFACE)
		c.draw_line(a,b,Color("#ffcb83"),2,true)
		if j%3==0:
			c.draw_line(a+along*4,a+along*4+down*20,Color("#524953"),7,true)
			c.draw_circle(a+along*4+down*8,2,Color("#ffda93"))
	for pin in [Vector2(x,FLOOR),Vector2(x+SPAN,FLOOR)]:
		c.draw_circle(pin,10,Color("#272537"))
		c.draw_circle(pin,6,Color("#ac8354"))
		c.draw_circle(pin-Vector2(1,1),3,Color("#fbd399"))
	if ready_to_walk() and opened<LOWER_TIME+.46:
		var age:float=(opened-LOWER_TIME)/.46
		for i in 12:
			c.draw_circle(end+Vector2((i-6)*age*12,-sin(age*PI)*(12+i%4*6)),4+age*6,Color(.87,.75,.56,.52*(1-age)))

func configure(index:int,origin:float,near_hinge:bool=false)->void:
	descent=0.0
	widening=0.0
	stage=index
	return_fx=0.0
	origin_x=origin
	left=origin+110 if index==0 else origin+60
	hinge_near=near_hinge
	opened=-1
	broken=-1
	rock_at=-1
	next_rock=4

func bridge()->bool: return stage==1 or stage==3
func inside(x:float)->bool: return x>=left and x<left+span()
func pit()->bool: return stage==0 or (stage==2 and broken>=0)

# Narrow ledges seat into the western wall without flattening the fall or
# replacing the straight, walkable stairs on the eastern side of the basin.
# After landing, three ordinary jumps can take any hero back to the west.
func escape_steps()->Array[Rect2]:
	if not pit() or stage==2: return []
	return [Rect2(left,FLOOR+48.0,54.0,18.0),Rect2(left,FLOOR+96.0,68.0,18.0)]

func height(x:float)->float:
	if not inside(x): return FLOOR
	if bridge(): return FLOOR if ready_to_walk() else FLOOR+550
	if not pit(): return FLOOR
	if stage==2: return FLOOR+ICE_DEPTH
	return FLOOR+DEPTH-18*clampi(floori((x-left-252)/22)+1,0,8)

func lever(r)->bool:
	return r.state=="combat" and bridge() and opened<0 and r.grounded and not r.night_controls_locked() and absf(r.p.x-(left-56))<58 and absf(r.p.y-FLOOR)<5

func rock_y(t:float)->float:
	var k:=clampf((t-WARNING)/FALL_TIME,0,1)
	return lerpf(74,target.y,k*k)

func step(r,dt:float)->void:
	return_fx=maxf(0,return_fx-dt)
	if opened>=0:
		var landed:=ready_to_walk()
		opened+=dt
		if not landed and ready_to_walk(): r.audio_cue.emit("hit")
	if broken>=0: broken+=dt
	if stage==2 and broken<0 and r.grounded and r.p.x>left+16 and r.p.x<left+span()-22 and absf(r.p.y-FLOOR)<2:
		broken=0
		r.grounded=false
		r.audio_cue.emit("hit")
	if stage!=1: return
	if rock_at<0:
		next_rock-=dt
		if next_rock<=0 and r.grounded and not inside(r.p.x) and not r.climbing:
			rock_at=0
			target=r.p
		return
	var previous:=rock_y(rock_at)
	rock_at+=dt
	if rock_at<WARNING: return
	# Sweep the entire fall between frames, including raised decks and jumps.
	var current:=rock_y(rock_at)
	var radius := 31.0 if descent>0 else ROCK_RADIUS
	var hit:bool=absf(r.p.x-target.x)<=r.PLAYER_HALF+radius and previous-radius<=r.p.y and current+radius>=r.p.y-r.PLAYER_HEIGHT
	if hit or rock_at>=WARNING+FALL_TIME:
		var impact:=target
		if hit:
			impact.y=clampf(r.p.y-r.PLAYER_HEIGHT,previous,current)
			var before: float = r.hp
			r.take_environment_hit(r.hazard_damage(ROCK_DAMAGE))
			if descent>0 and r.hp<before: r.stun_on_night_impact(.65)
		r.effects.append({"pos":impact,"kind":"dust","life":.31,"amount":0})
		rock_at=-1
		next_rock=1.85 if descent>0 else 4.2+fposmod(target.x*.013,2.4)

func constrain(r,old:float)->void:
	if descent>0:
		r.p.x=maxf(r.p.x,left+span()+22)
		return
	if not bridge():
		if stage==2 and pit() and inside(old):
			var fixed:=clampf(r.p.x,left+WALL_CLEARANCE,left+span()-WALL_CLEARANCE)
			if absf(fixed-r.p.x)>.01: r.v.x=0
			r.p.x=fixed
			return
		if pit() and inside(old) and r.p.y>FLOOR:
			# Round the lip on descent. Keep a full stance clear on both shelves.
			var inset:=WALL_CLEARANCE
			if not r.grounded and r.v.y>0:
				inset*=minf(1.0,(r.p.y-FLOOR)/18.0)
			if r.p.x<left+inset:
				r.p.x=left+inset
				r.v.x=maxf(0,r.v.x)
		return
	if ready_to_walk(): return
	if opened>=0 and inside(r.p.x):
		r.p.x=left-1 if old<left else left+SPAN
		r.v.x=0
		return
	if inside(r.p.x) and r.p.y>FLOOR+90:
		r.p=Vector2(left-64,FLOOR)
		r.v=Vector2.ZERO
		r.grounded=true
		r.gear_dash.cancel()
		return_fx=.42
		r._apply_incoming(45,{})
	elif inside(old) and not inside(r.p.x) and r.p.y>FLOOR+1:
		r.p.x=old

func paint(c,cam:float,ink)->void:
	if stage==1:
		for i in range(-12,33):
			var n:=floori(cam/48)+i
			var x:=n*48-cam
			var h:=34.0+absf(sin(n*1.72))*18
			var next_h:=34.0+absf(sin((n+1)*1.72))*18
			var face:=PackedVector2Array([Vector2(x,-220),Vector2(x+48,-220),Vector2(x+48,next_h),Vector2(x+30,h+12+7*cos(n)),Vector2(x,h)])
			var us:=16+posmod(n,5)*115.0
			var uv:=PackedVector2Array()
			for point in face:
				uv.append(Vector2(us+(point.x-x)*115.0/48.0,644+(point.y+220)*1.8)/1254.0)
			c.draw_polygon(face,PackedColorArray([Color(.35,.43,.53)]),uv,SURFACE)
			c.draw_polyline(face.slice(2),Color("#1a2532"),2,true)
			if n%3==0: ink.sprite(c,"mine",10,Vector2(x+23,h+33),47,.85)
		if rock_at>=0:
			var spot:=target-Vector2(cam,0)
			var k:=clampf((rock_at-WARNING)/FALL_TIME,0,1)
			c.draw_line(spot-Vector2(34,3),spot+Vector2(34,-3),Color.CORAL,3)
			ink.sprite(c,"mine",10,Vector2(spot.x+sin(rock_at*67)*2,rock_y(rock_at)),90 if descent>0 else 51)
			if k>0: ink.sprite(c,"mine",5,Vector2(spot.x-10,lerpf(58,spot.y-13,k*k)),24)
	var x0:=left-cam
	if x0>1600 or x0+span()< -640: return
	if stage==2 and broken<0: return
	if bridge():
		draw_span(c,x0,ink)
		return
	if broken>=0 and broken<.65:
		for i in ceili(span()/70.0):
			ink.sprite(c,"ice",6,Vector2(x0+34+i*70,FLOOR+380*broken*broken),58,1-broken/.65)

# Clip projectiles to the vertical cut and to each riser, in either direction.
func limit(a:Vector2,b:Vector2)->float:
	if not pit() or maxf(a.y,b.y)<=FLOOR or maxf(a.x,b.x)<left or minf(a.x,b.x)>left+span(): return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	if stage==2:
		if absf(dx)>.001:
			for border in [left,left+span()]:
				var u:float=(border-a.x)/dx
				if u>0 and u<near and lerpf(a.y,b.y,u)>FLOOR: near=u
		if b.y>a.y:
			var u:float=(FLOOR+ICE_DEPTH-a.y)/(b.y-a.y)
			if u>=0 and u<near and inside(lerpf(a.x,b.x,u)): near=u
		return near
	for i in 9:
		var x:=left if i==0 else left+252+(i-1)*22
		var top:=FLOOR if i==0 else FLOOR+DEPTH-i*18
		if absf(dx)>.001:
			var u:float=(x-a.x)/dx
			if u>0 and u<near and lerpf(a.y,b.y,u)>top+.1: near=u
		if b.y>a.y:
			var y:=FLOOR+DEPTH-i*18
			var t:float=(y-a.y)/(b.y-a.y)
			var hit:=lerpf(a.x,b.x,t)
			if t>=0 and t<near and hit>=x and hit<x+(252 if i==0 else 22): near=t
	return near
