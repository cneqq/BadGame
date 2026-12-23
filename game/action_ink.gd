extends RefCounted
const Light=preload("res://game/venom_ink.gd")

# Draw only supported surfaces, never the decorative beams underneath.
static func edges(v,bounds:Rect2,lift:Dictionary)->void:
	var r=v.model
	var rim:=Color("#b7eaff") if r.stage==2 else Color("#ffdf9f")
	var left:float=bounds.position.x+v.cam
	var right:float=bounds.end.x+v.cam
	var decks:Array=r.scaffolds()+r._escape_steps()
	if not lift.is_empty() and lift.has("deck"): decks.append(lift.deck)
	var blocks:Array=r.rocks()
	for rect:Rect2 in decks+blocks:
		if rect.end.x<left or rect.position.x>right: continue
		var a:=rect.position-Vector2(v.cam,0)
		var b:=a+Vector2(rect.size.x,0)
		var extent:=Vector2(0,rect.size.y if rect in blocks else minf(6,rect.size.y))
		var outline:=PackedVector2Array([a+extent,a,b,b+extent])
		v.draw_polyline(outline,Color(.05,.06,.10,.62),3.0,true)
		v.draw_polyline(outline,Color(rim,.79),1.25,true)
	var line:=PackedVector2Array()
	for i in range(floori(left/6),ceili(right/6)+1):
		var x:=float(i*6)
		var y:float=r.floor_y_at(x)
		if not line.is_empty() and absf(line[-1].y-y)>8:
			if line.size()>1: v.draw_polyline(line,Color(rim,.48),1.1,true)
			line.clear()
		line.append(Vector2(x-v.cam,y))
	if line.size()>1: v.draw_polyline(line,Color(rim,.48),1.1,true)

static func stance(m)->Vector2:
	if m.diving: return Vector2(.92,1.08)
	if m.dive_stun>0:
		var compression:=smoothstep(0,.3,m.dive_stun)
		return Vector2(1+.09*compression,1-.16*compression)
	if m.gear_dash_active(): return Vector2(1.07,.92)
	if not m.grounded and not m.climbing:
		var stretch:=smoothstep(10,420,absf(m.v.y))*.046
		return Vector2(1-stretch*.6,1+stretch)
	return Vector2.ONE

static func motion(v,p:Vector2,c:Color)->void:
	var m=v.model
	if m.diving:
		Light.glow(v,p-Vector2(0,24),70,105,c,.37)
		for i in 7:
			var u:=fposmod(m.elapsed*6+i*.37,1)
			var a:=p-Vector2((i-3)*7,8+u*53)
			v.draw_line(a,a-Vector2(0,16+18*u),Color(c,.79*(1-u)),2,true)
	elif m.dive_stun>.001:
		for i in 3:
			var a:float=m.elapsed*12+i*TAU/3
			var q:=p+Vector2(18*cos(a),-85+5*sin(a))
			v.draw_line(q-Vector2(3,0),q+Vector2(3,0),Color("#ffe397"),2,true)
			v.draw_line(q-Vector2(0,3),q+Vector2(0,3),Color("#fff4d4"),1.4,true)
	elif m.gear_dash_active():
		Light.glow(v,p-Vector2(m.face*16,22),92,49,c,.38)
		for i in 4:
			var a:=p-Vector2(8*m.face,11+i*12)
			v.draw_line(a,a-Vector2(m.face*(30+15*cos(i+m.elapsed*42)),0),Color(c,.7),1.8,true)

static func wave(v,origin:Vector2,life:float,c:Color)->void:
	var t:=clampf(1-life/.32,0,1)
	var radius:float=v.model.DIVE_RADIUS*(1-pow(1-t,3))
	Light.glow(v,origin,2*radius+30,52,c,.8*(1-t))
	for side in [-1,1]:
		var edge:=origin+Vector2(side*radius,0)
		v.draw_line(edge,edge-Vector2(side*radius*.54,0),Color(c,.85*(1-t)),4*(1-t)+.3,true)
		for i in 7:
			var pos:=origin+Vector2(side*(8+i*14)*t,-(62+32*(i%3))*t*(1-t))
			v.draw_line(pos,pos+Vector2(side*4,-4),Color(c,1-t),2,true)
