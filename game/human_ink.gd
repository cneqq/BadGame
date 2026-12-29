extends RefCounted
const Filter=preload("res://game/sprite_filter.gd")
static var ART:=Filter.smooth(preload("res://assets/human_forms.png"))
static var ICONS:=Filter.smooth(preload("res://assets/human_icons.png"))
const ACCENT=Color("#d699ff")
const RUN=[1,2,3,2]
# Sheet coordinates of the body's weight-bearing point, independent of extended limbs.
const ANCHORS=[Vector2(151,299),Vector2(448,298),Vector2(766,296),Vector2(1087,302),
	Vector2(150,575),Vector2(441,604),Vector2(750,605),Vector2(1055,605),
	Vector2(155,926),Vector2(449,926),Vector2(771,925),Vector2(1084,926),
	Vector2(145,1212),Vector2(449,1228),Vector2(746,1228),Vector2(1096,1228)]

static func icon_uv(index:int,altered:bool,uv:Vector2)->Vector2:
	return (Vector2(index,int(altered))*512+Vector2.ONE*10+uv*492)/Vector2(ICONS.get_size())

static func icon(v,box:Rect2,index:int,altered:bool,tint:=Color.WHITE)->void:
	var src:=Rect2(icon_uv(index,altered,Vector2.ZERO)*ICONS.get_size(),Vector2(492,492))
	if box.size.y<box.size.x:
		src.position.y+=57
		src.size.y=365
	v.draw_texture_rect_region(ICONS,box,src,tint)

static func paint(v,feet:Vector2,face:int,frame:int,height:float,tint:=Color.WHITE)->void:
	var cell_size:=Vector2(ART.get_size())/4.0
	var cell:=Rect2(Vector2(frame%4,frame>>2)*cell_size,cell_size).grow(-5)
	var scale:=height/266.0
	var pivot:Vector2=ANCHORS[frame]
	v.creep_picture(feet,face,ART,Rect2((cell.position-pivot)*scale,cell.size*scale),cell,tint)

static func flare(v,at:Vector2,radius:float,color:Color,time:float)->void:
	v.Venom.glow(v,at,radius*4,radius*4,color,.45)
	for j in 3:
		var angle:=time*6+j*TAU/3
		v.draw_arc(at,radius,angle,angle+1.4,12,color,2,true)
		v.draw_circle(at+Vector2.from_angle(angle)*radius,2,Color.WHITE)
	v.draw_circle(at,radius*.58,Color(color,.68))
	v.draw_circle(at,radius*.32,Color("#fff6e3"))

static func shot(v,at:Vector2,velocity:Vector2,time:float)->void:
	var hand:Vector2=v.model.p+Vector2(v.model.face*47-v.cam,-58)
	var casting:bool=v.model.human.action_left>0 and v.model.human.pose==6 and at.distance_to(hand)<104
	var tail:=at-velocity.normalized()*44
	if casting:
		tail=hand
		v.Venom.glow(v,hand,30,30,ACCENT,.65)
	var side:=(at-tail).normalized().orthogonal()
	for k in [-1,1]:
		var trail:=PackedVector2Array()
		for j in 12:
			trail.append(at.lerp(tail,j/11.0)+side*(k*7*sin(j*.47+time*15)*sin(PI*j/11)))
		v.draw_polyline(trail,Color("#b75cffb0"),3,true)
	flare(v,at,12,ACCENT,time)

static func live(v,pos:Vector2,tint:Color)->void:
	var r=v.model
	var h=r.human
	var pose:=0
	if not r.grounded: pose=4
	elif absf(r.v.x)>5: pose=RUN[int(v.stride_turns*4)%4]
	if h._held>=0: pose=5
	if h.action_left>0: pose=h.pose
	var center:=pos-Vector2(0,42)
	var transition:float=1.0-h.switch_fx/.55
	if h.switch_fx>0:
		var pulse:=sin(PI*transition)
		var hue:=ACCENT if h.altered else Color("#ffbe74")
		v.Venom.glow(v,center,140,175,hue,.69*pulse)
		var old_pose:=pose+(0 if h.altered else 8)
		paint(v,pos,r.face,old_pose,78,Color(tint,1.0-smoothstep(.15,.55,transition)))
		tint.a*=smoothstep(.22,.62,transition)
		for i in 12:
			var angle:=i*TAU/12+transition*2.7
			var radius:=14+50*absf(transition*2-1)
			var tip:=center+Vector2(cos(angle)*radius,sin(angle)*(radius+16))
			v.draw_line(tip,tip+Vector2.from_angle(angle+.85)*12,Color(hue,pulse),2,true)
	if h.altered and r.gear_dash.active():
		pose=3
		for i in range(3,0,-1):
			paint(v,pos-Vector2(r.face*i*14,0),r.face,11,78,Color(.75,.42,1,.42/i))
	var power:=clampf((h._held-.17)/(h.charge_limit(r)-.17),0,1)
	if r.grounded: v.Venom.glow(v,pos,74,11,Color("#0b1120"),.82)
	var height:=78.0
	if pose==5 and not h.altered: height+=power*6
	paint(v,pos,r.face,pose+(8 if h.altered else 0),height,tint)
	if h.switch_fx>0:
		var ring:=PackedVector2Array()
		for j in 33:
			var angle:=j*TAU/32
			ring.append(pos+Vector2(cos(angle)*45,-82*transition+sin(angle)*9))
		v.draw_polyline(ring,Color(ACCENT,sin(PI*transition)),3,true)
	if h._held>.17:
		var at:=pos+Vector2(1,-34) if h.altered else pos+Vector2(r.face*31,-37)
		var tone:=ACCENT if h.altered else Color("#ffb453")
		if h.altered:
			flare(v,at,6+power*14,tone,r.elapsed)
		else:
			# The whole wrapped fist, anchored at the wrist, with no rectangular cut through the arm.
			var size:=15+power*16
			v.Venom.glow(v,at,size*2,size*2,tone,.5)
			v.creep_picture(at,r.face,ART,Rect2(-size*.55,-size*.53,size,size),Rect2(798,366,137,137),tint)
		v.draw_arc(at,23,-PI*.5,power*TAU-PI*.5,32,tone,2,true)
	if h.action_left>0 and not h.altered:
		var phase:float=1-h.action_left/.26
		var point:=center+Vector2(r.face*(44+phase*19),-5)
		var turn:=0.0 if r.face==1 else PI
		v.draw_arc(point,12+phase*22,turn-1.1,turn+1.1,18,Color(1,.73,.32,1-phase),4,true)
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
		elif a.archetype in ["marsh_fish","marsh_boar"]:
			var frame:=7
			if a.archetype=="marsh_fish": frame=6 if a.phase=="rush" else 5
			v.creep_picture(toe,-a.facing,v.MarshInk.ART,Rect2(-31,-53,62,53),v.MarshInk.SOURCE[frame],Color("#dfadff"))
		else: v.draw_circle(toe-Vector2(0,18),17,ACCENT)
		v.strip(Rect2(toe.x-21,toe.y-62,42,5),a.hp,a.max_hp,ACCENT)
