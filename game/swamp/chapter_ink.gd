extends RefCounted
const SKY=preload("res://assets/swamp_view.png")
const ART=preload("res://assets/swamp_sprites.png")
const GREEN=Color("#b8f453")
const FRAMES={"seeker":8,"butcher":10,"drow":12,"marsh_fish":5,"marsh_boar":7}
const SOURCE=[Rect2(8,67,296,219),Rect2(317,46,306,235),Rect2(631,60,309,207),Rect2(951,26,297,246),
	Rect2(11,319,293,293),Rect2(325,340,296,260),Rect2(641,323,280,290),Rect2(945,328,306,270)]
static func tile(v,index:int,box:Rect2,tint:=Color.WHITE)->void:
	v.draw_texture_rect_region(ART,box,SOURCE[index],tint)
static func paint(v)->void:
	var r=v.model
	var m=r.swamp
	var area:Rect2=v.gutter.area
	area.size.y-=v._world_draw_y
	var size:=Vector2(maxf(area.size.x+260,area.size.y*3),area.size.y)
	v.draw_texture_rect(SKY,Rect2(area.position-Vector2((size.x-area.size.x)*v.cam/(m.LENGTH-960),0),size),false)
	for i in 12:
		var x:float=145+i*346-v.cam*.88
		if x<area.position.x-250 or x>area.end.x: continue
		tile(v,3 if i%2 else 1,Rect2(x,242,223,174),Color(.51,.68,.67,.83))
	for i in 7:
		var x:float=fposmod(i*276-v.cam*.4-m.age*13,1740)-350
		v.Venom.glow(v,Vector2(x,347+24*sin(i)),440,108,Color("#abd6ae"),.13)
	for span in [Vector2(-320,420),Vector2(966,1240),Vector2(1786,3120),Vector2(3666,4400)]:
		var n:=ceili((span.y-span.x)/184)
		var step:float=(span.y-span.x)/n
		for i in n:
			var x:float=span.x+i*step-v.cam
			if x<area.position.x-200 or x>area.end.x: continue
			v.draw_rect(Rect2(x,418,step+1,maxf(170,area.end.y-418)),Color("#201d20"))
			tile(v,0,Rect2(x-5,381,step+10,145))
			if i%3==0: tile(v,4,Rect2(x+34,335,87,75))
	for deck in m.decks:
		tile(v,2,Rect2(deck.position-Vector2(v.cam,43),Vector2(deck.size.x,90)))
	for i in m.water.islands.size():
		var p:Vector2=m.water.deck(i).position-Vector2(v.cam,0)
		tile(v,0,Rect2(p-Vector2(0,13),Vector2(110,72)),Color("#ffb17a") if m.water.phase(i)==1 else Color.WHITE)
	for i in m.water.pools.size():
		var pool:Rect2=m.water.water_rect(i)
		pool.position.x-=v.cam
		pool.size.y=area.end.y-pool.position.y+2
		v.draw_rect(pool,Color("#234832de"))
		for k in 6:
			var band:=Rect2(pool.position+Vector2(0,4+k*14),Vector2(pool.size.x,14))
			v.draw_rect(band,Color(.04,.11,.14,.08+k*.095))
		for j in 35:
			var x:float=pool.position.x+7+j*15.5
			var y:float=pool.position.y+2*sin(m.age*3+j*.9)
			v.draw_line(Vector2(x-7,y),Vector2(x+9,y),GREEN,2,true)
			var u:=fposmod(m.age*.6+j*.36,1)
			v.draw_arc(Vector2(x,y+21-u*39),2+u*3,0,TAU,10,Color(GREEN,1-u),1.4)
	for e in r.foes:
		var pos:=Vector2(e.x-v.cam,e.y)
		if pos.x<area.position.x-200 or pos.x>area.end.x+200: continue
		if e.style=="marsh_fish" and e.wind<=0 and e.get("surge",0)<=0:
			v.draw_arc(Vector2(pos.x,418),18,PI,TAU,16,Color(GREEN,.42),2)
			continue
		var frame:int=FRAMES.get(e.style,7)
		var moving:bool=e.get("surge",0)>0
		if (e.is_boss and (e.wind>0 or moving)) or (moving and frame==5): frame+=1
		var src:Rect2=SOURCE[frame] if frame<8 else Rect2((frame%4)*313.5+3,(frame>>2)*313.5+3,307,307)
		var h:=119.0 if e.is_boss else 69.0
		if e.wind>0:
			var a:Vector2=r.foe_center(e)-Vector2(v.cam,0)
			var b:Vector2=e.aim_point-Vector2(v.cam,0)
			if e.style=="marsh_fish":
				for j in 17:
					var f:=j/16.0
					v.draw_circle(Vector2(lerpf(e.x,e.to_x,f)-v.cam,427-172*sin(PI*f)),26,Color(GREEN,.11))
			elif e.style in ["butcher","drow"]:
				for angle in ([-.16,0,.16] if e.style=="drow" else [0]):
					v.draw_line(a,a+a.direction_to(b).rotated(angle)*640,Color(GREEN,.22),42)
			else: v.draw_line(a,Vector2(e.to_x-v.cam,a.y),Color(GREEN,.34),96)
		v.creep_picture(pos,-e.facing,ART,Rect2(-h*.55,-h,h*1.1,h),src,Color.WHITE if e.flash<=0 else Color(1.7,1.7,1.7))
		v.strip(Rect2(pos.x-39,pos.y-h-12,78,6),e.hp,e.max_hp,v.RED)
static func overlay(v)->void:
	var m=v.model.swamp
	if m.age<m.until:
		var box:=Rect2(191,137,578,43)
		v.ui_face(box,Color("#0c171cdd"),GREEN.darkened(.5),8)
		v.middle(box,m.caption,18,v.LIGHT)
	if m.sink>0:
		v.draw_rect(v.gutter.area,Color(0,0,0,smoothstep(.25,2.1,m.sink)))
		if m.sink>1.3: v.middle(Rect2(0,232,960,56),"@#&$#&$",22,GREEN)
