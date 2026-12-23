extends RefCounted
const FLOOR := 421.0
const DEPTH := 144.0
const SPAN := 428.0
const LENGTH := 720.0
var left:=0.0
var stage:=0
var opened:=-1.0
var broken:=-1.0
var rock_at:=-1.0
var next_rock:=4.0
var target:=Vector2.ZERO

func configure(index:int,origin:float)->void:
	stage=index
	left=origin+110
	opened=-1
	broken=-1
	rock_at=-1
	next_rock=4

func bridge()->bool: return stage==1 or stage==3
func inside(x:float)->bool: return x>=left and x<left+SPAN
func pit()->bool: return stage==0 or (stage==2 and broken>=0)

# Narrow ledges seat into the western wall without flattening the fall or
# replacing the straight, walkable stairs on the eastern side of the basin.
# After landing, three ordinary jumps can take any hero back to the west.
func escape_steps()->Array[Rect2]:
	if not pit(): return []
	return [Rect2(left,FLOOR+48.0,28.0,12.0),Rect2(left,FLOOR+96.0,39.0,12.0)]

func height(x:float)->float:
	if not inside(x): return FLOOR
	if bridge(): return FLOOR+550 if opened<0 else FLOOR
	if not pit(): return FLOOR
	return FLOOR+DEPTH-18*clampi(floori((x-left-252)/22)+1,0,8)

func lever(r)->bool:
	return r.state=="combat" and bridge() and opened<0 and r.grounded and absf(r.p.x-(left-56))<58 and absf(r.p.y-FLOOR)<5

func step(r,dt:float)->void:
	if opened>=0: opened+=dt
	if broken>=0: broken+=dt
	if stage==2 and broken<0 and r.grounded and r.p.x>left+16 and r.p.x<left+SPAN-22 and absf(r.p.y-FLOOR)<2:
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
	rock_at+=dt
	if rock_at>=1.14:
		if absf(r.p.x-target.x)<36 and absf(r.p.y-target.y)<66: r.take_environment_hit(52.0)
		r.effects.append({"pos":target,"kind":"dust","life":.31,"amount":0})
		rock_at=-1
		next_rock=4.2+fposmod(target.x*.013,2.4)

func constrain(r,old:float)->void:
	if not bridge():
		if pit() and old>=left and r.p.x<left and r.p.y>FLOOR+1: r.p.x=left+.1
		return
	if opened>=0: return
	if inside(r.p.x) and r.p.y>FLOOR+90:
		r.p=Vector2(left-64,FLOOR)
		r.v=Vector2.ZERO
		r.grounded=true
		r.gear_dash.cancel()
		r.take_environment_hit(45)
	elif inside(old) and not inside(r.p.x) and r.p.y>FLOOR+1:
		r.p.x=old

func paint(c,cam:float,ink)->void:
	if stage==1:
		for i in range(-1,23):
			var n:=floori(cam/48)+i
			var x:=n*48-cam
			var h:=34.0+absf(sin(n*1.72))*18
			c.draw_rect(Rect2(x,0,49,h),Color("#121a26"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(x,h-2),Vector2(x+48,h-2),Vector2(x+16,h+14+12*cos(n))]),Color("#202c39"))
			if n%3==0: ink.sprite(c,"mine",10,Vector2(x+23,h+33),47,.85)
		if rock_at>=0:
			var spot:=target-Vector2(cam,0)
			var k:=clampf((rock_at-.73)/.41,0,1)
			c.draw_line(spot-Vector2(34,3),spot+Vector2(34,-3),Color.CORAL,3)
			ink.sprite(c,"mine",10,Vector2(spot.x+sin(rock_at*67)*2,lerpf(74,spot.y,k*k)),51)
			if k>0: ink.sprite(c,"mine",5,Vector2(spot.x-10,lerpf(58,spot.y-13,k*k)),24)
	var x0:=left-cam
	if x0>1080 or x0+SPAN< -80: return
	if stage==2 and broken<0: return
	c.draw_rect(Rect2(x0,FLOOR,SPAN,550),Color("#0d1522"))
	for i in 12:
		var col:=Color("#1c2a38") if i%2 else Color("#162333")
		c.draw_rect(Rect2(x0+i*35,FLOOR+14,21,170),col)
	if bridge():
		ink.play(c,"lever",Vector2(x0-56,FLOOR),opened)
		for edge in [x0-6,x0+SPAN+6]:
			c.draw_rect(Rect2(edge-6,FLOOR-29,12,66),Color("#674432"))
			c.draw_circle(Vector2(edge,FLOOR-30),4,Color.GOLD)
		if opened>=0:
			for i in 20:
				var pos:=Vector2(x0+i*SPAN/20,FLOOR)
				c.draw_rect(Rect2(pos,Vector2(SPAN/20-1,16)),Color("#815235"))
				c.draw_line(pos,pos+Vector2(20,0),Color("#ffcf83"),3)
				if opened<.55: c.draw_circle(pos+Vector2(9,7),2,Color(1,.95,.6,1-opened/.55))
		return
	for i in range(9):
		var a:=0 if i==0 else 252+(i-1)*22
		var w:=252 if i==0 else 22
		var corner:=Vector2(x0+a,FLOOR+DEPTH-i*18)
		var tile:Texture2D=c.tex.get("grass" if stage==0 else "ice_floor")
		c.draw_rect(Rect2(corner,Vector2(w,350)),Color("#273847" if stage==0 else "#30516b"))
		if tile:
			for j in range(0,w,84):
				var span:=minf(84,w-j)
				c.draw_texture_rect_region(tile,Rect2(corner+Vector2(j,0),Vector2(span,32)),Rect2(Vector2.ZERO,Vector2(tile.get_width()*span/84.0,tile.get_height())))
		c.draw_line(corner,corner+Vector2(w,0),Color("#aeb77e" if stage==0 else "#a5ebff"),5)
		for j in range(0,w,22):
			c.draw_line(corner+Vector2(j+3,7),corner+Vector2(j+16,10),Color("#465d69"),3)
	for step:Rect2 in escape_steps():
		step.position.x-=cam
		c.draw_rect(step,Color("#31434f" if stage==0 else "#30516b"))
		c.draw_line(step.position,step.position+Vector2(step.size.x,0),Color("#aeb77e" if stage==0 else "#a5ebff"),3)
		c.draw_line(step.position+Vector2(7,5),step.end-Vector2(4,3),Color("#546777"),2)
	if broken>=0 and broken<.65:
		for i in 6:
			ink.sprite(c,"ice",6,Vector2(x0+34+i*70,FLOOR+380*broken*broken),58,1-broken/.65)

# Clip projectiles to the vertical cut and to each riser, in either direction.
func limit(a:Vector2,b:Vector2)->float:
	if not pit() or maxf(a.y,b.y)<=FLOOR or maxf(a.x,b.x)<left or minf(a.x,b.x)>left+SPAN: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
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
