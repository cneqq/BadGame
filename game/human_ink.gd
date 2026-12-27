extends RefCounted
const ART=preload("res://assets/human_forms.png")
const ICONS=preload("res://assets/human_icons.png")
const ACCENT=Color("#d699ff")
const RUN=[1,2,3,2]
const FIST=Rect2(807,350,123,128)
static func icon(v,box:Rect2,index:int,altered:bool,tint:=Color.WHITE)->void:
	v.draw_texture_rect_region(ICONS,box,Rect2(index*512+4,516 if altered else 4,504,504),tint)

static func paint(v,feet:Vector2,face:int,frame:int,height:float,tint:=Color.WHITE)->void:
	var size:=Vector2.ONE*height
	var cell:=Rect2((frame%4)*313.5+1,(frame>>2)*313.5+1,311,310)
	if frame==4: cell.size.y=245
	v.creep_picture(feet,face,ART,Rect2(-size.x*.5,-size.y,size.x,size.y),cell,tint)

static func live(v,pos:Vector2,tint:Color)->void:
	var r=v.model
	var h=r.human
	var pose:=0
	if not r.grounded: pose=4
	elif absf(r.v.x)>5: pose=RUN[int(v.stride_turns*4)%4]
	if h._held>=0: pose=5
	if h.action_left>0: pose=h.pose
	var center:=pos-Vector2(0,42)
	if h.switch_fx>0:
		var t:float=h.switch_fx/.55
		for i in 3:
			v.draw_arc(center,14+65*(1-t),i*TAU/3+t*4,i*TAU/3+t*4+1.6,22,Color(ACCENT,t),5,true)
	paint(v,pos,r.face,pose+(8 if h.altered else 0),92,tint)
	if h._held>.17:
		var power:=clampf((h._held-.17)/(h.charge_limit(r)-.17),0,1)
		var at:=center+Vector2(r.face*22,1)
		if h.altered:
			v.draw_circle(at,10+power*20,Color(ACCENT,.65))
			v.draw_circle(at,4+power*11,Color.WHITE)
		else:
			var size:=20+power*32
			v.creep_picture(at,r.face,ART,Rect2(-size*.5,-size*.5,size,size),FIST,tint)
		v.draw_arc(at,29,-PI*.5,power*TAU-PI*.5,32,ACCENT,3,true)
	for e in r.foes:
		if h._weak_timers.has(e.combat_id):
			var spot:Vector2=r.foe_center(e)-Vector2(v.cam+e.facing*19,0)
			v.draw_arc(spot,8,0,TAU,16,v.GOLD,2,true)
	for a in h.allies.snapshot():
		var toe:Vector2=a.foot-Vector2(v.cam,0)
		var atlas:Texture2D=v.tex.get(a.archetype+"_motion")
		if atlas:
			var src:Rect2=v.Motion.cell(Vector2i(int(r.elapsed*6)%4,0),v.Motion.FOE_CELL)
			v.creep_picture(toe,a.facing,atlas,Rect2(-31,-53,62,53),src,Color("#dfadff"))
		else: v.draw_circle(toe-Vector2(0,18),17,ACCENT)
		v.strip(Rect2(toe.x-21,toe.y-62,42,5),a.hp,a.max_hp,ACCENT)
