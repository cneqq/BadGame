extends RefCounted
## Pure rendering. Time stops with the run and seed selection never advances combat RNG.
const Ink=preload("res://game/venom_ink.gd")

static func strength(seed_id:int,stage:int,time:float)->float:
	var offset:=float(posmod(hash([seed_id,stage,"weather"]),1600))*.01
	var phase:=fposmod(time+offset,26.0)
	return smoothstep(0,5,phase)*(1.0-smoothstep(14,22,phase))

static func sky(v,bounds:Rect2)->void:
	var r=v.model
	var stage:int=r.stage
	var t:float=r.elapsed
	var force:=strength(r.world.run_seed,stage,t)
	if force<=0: return
	var shade:Color=[Color("#20364e"),Color("#866145"),Color("#a8dcff"),Color("#802e42")][stage]
	v.draw_rect(bounds,Color(shade,force*[.27,.09,.13,.16][stage]))
	if stage==0:
		# Distant cloud illumination, confined to the sky behind gameplay.
		var flash:=fposmod(t+posmod(r.world.run_seed,7),11.7)
		var pulse:=smoothstep(0,.15,flash)*(1-smoothstep(.15,.83,flash))
		if pulse>0: Ink.glow(v,Vector2(bounds.get_center().x,36),bounds.size.x*1.6,570,Color("#dce8ff"),pulse*.36*force)
	if stage==3:
		Ink.glow(v,Vector2(bounds.position.x+bounds.size.x*.746,99),285,249,Color("#ff653d"),force*.58)
	if stage in [1,2,3]:
		var color:Color=[Color.WHITE,Color("#e2af7b"),Color("#cdf1ff"),Color("#90acbe")][stage]
		for i in 12:
			var u:float=i*.618+t*(.016 if stage!=2 else -.063)-v.cam*.00022
			var x:=bounds.position.x-250+fposmod(u,1)*(bounds.size.x+500)
			var pos:=Vector2(x,285+83*sin(i*7.7+t*.47))
			v.draw_texture_rect(Ink.vapor,Rect2(pos-Vector2(238,62),Vector2(476,124)),false,Color(color,force*.37))
	if stage==3: return
	var count:=int(bounds.size.x*(.115 if stage!=1 else .043))
	for i in count:
		var speed:=float(i%7)/7
		var drift:float=[-97,-12,-217][stage]
		var fall:float=[405,47,121][stage]
		var x:=bounds.position.x+fposmod(i*313.13+t*drift*(.74+speed)-v.cam*.43,bounds.size.x)
		var y:=bounds.position.y+fposmod(i*89.72+t*fall*(.87+.33*speed),bounds.size.y)
		var point:=Vector2(x,y)
		match stage:
			0: v.draw_line(point,point+Vector2(-3,13),Color(.77,.87,.96,force*.35),1,true)
			1: v.draw_circle(point+Vector2(sin(t+i)*20,0),1+speed,Color(.92,.74,.51,force*.47))
			2: v.draw_line(point,point+Vector2(-7,4)*(1+speed),Color(.89,.97,1,force*.58),1+speed,true)

static func near(v,bounds:Rect2)->void:
	var r=v.model
	var stage:int=r.stage
	var t:float=r.elapsed
	var force:=strength(r.world.run_seed,stage,t)
	if force<=0: return
	var cabin:float=r.world.cabin(stage)
	var first:=floori((v.cam+bounds.position.x-32)/32)
	var last:=ceili((v.cam+bounds.end.x+32)/32)
	var decks:Array=r.scaffolds()
	for i in range(first,last):
		var x:=i*32.0+fposmod(i*211.31,32)
		if absf(x-cabin)<202: continue
		var floor_y:float=r.floor_y_at(x)
		if stage==3:
			if i%4==0 and floor_y<650:
				var pos:=Vector2(x-v.cam+sin(t*.66+i)*27,floor_y-22+sin(i+t)*7)
				v.draw_texture_rect(Ink.vapor,Rect2(pos-Vector2(116,34),Vector2(232,68)),false,Color(.68,.77,.84,.27*force))
			continue
		if stage==2:
			var u:=fposmod(t*.62+i*.618,1)
			var pos:=Vector2(x-v.cam-58*u,lerpf(52,minf(550,floor_y),u))
			v.draw_circle(pos,1.3+.6*cos(i),Color(.9,.98,1,.74*sin(u*PI)*force),true,-1,true)
			continue
		for deck:Rect2 in decks:
			if x>=deck.position.x and x<=deck.end.x: floor_y=minf(floor_y,deck.position.y)
		if floor_y>650: continue
		var cycle:=fposmod(t*(1.9 if stage==0 else .69)+i*.7549,1)
		var foot:=Vector2(x-v.cam,floor_y)
		var color:=Color(.81,.92,1,.62*force)
		if cycle<.78:
			var point:=foot.lerp(Vector2(foot.x+(61 if stage==0 else 0),52),1-cycle/.78)
			v.draw_line(point,point+Vector2(2 if stage==0 else 0,-10),color,1.15,true)
		else:
			var k:=(cycle-.78)/.22
			for side in [-1,1]:
				var p:=foot+Vector2(side*6*k,-15*k*(1-k))
				v.draw_line(p,p+Vector2(side*2,-1),Color(color,color.a*(1-k)),1.3,true)
