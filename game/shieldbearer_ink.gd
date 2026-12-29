extends RefCounted

const ACCENT := Color("#91d8b8")
const OUTLINE := Color("#101d24")
const MAIL := Color("#415660")
const STEEL := Color("#94a6aa")
const CLOTH := Color("#38796b")
const GOLD := Color("#e8bf79")

static func plate(v, points: Array[Vector2], color: Color, tint: Color) -> void:
	var border := PackedVector2Array(points)
	var center:=Vector2.ZERO
	for point in points: center+=point
	center/=points.size()
	var shades:=PackedColorArray()
	for point in points:
		var light:float=(center-point).normalized().dot(Vector2(.55,.835))
		shades.append((color.lightened(.36*light) if light>0 else color.darkened(-.55*light))*tint)
	v.draw_polygon(border,shades)
	border.append(border[0])
	v.draw_polyline(border,OUTLINE*tint,1.8,true)
	for i in points.size():
		var a:=points[i]
		var b:=points[(i+1)%points.size()]
		if (a+b).y<center.y*2-3:
			v.draw_line(a.lerp(center,.16),b.lerp(center,.16),Color("#ffe6b785")*tint,1,true)

static func skill_icon(v, center: Vector2, width: float, bash: bool, tint: Color) -> void:
	v.draw_set_transform(center,0.0,Vector2.ONE*width/48.0)
	var offset := Vector2(6,0) if bash else Vector2.ZERO
	plate(v,[offset+Vector2(-12,-16),offset+Vector2(12,-16),offset+Vector2(14,-6),
		offset+Vector2(9,8),offset+Vector2(0,17),offset+Vector2(-9,8),offset+Vector2(-14,-6)],ACCENT,tint)
	v.draw_polyline(PackedVector2Array([offset+Vector2(-7,-3),offset+Vector2(0,4),
		offset+Vector2(7,-3)]),OUTLINE*tint,2.4,true)
	if bash:
		v.draw_line(Vector2(-20,-8),Vector2(-12,-8),ACCENT*tint,2.5,true)
		v.draw_line(Vector2(-20,2),Vector2(-14,2),ACCENT*tint,2.5,true)
	v.draw_set_transform(Vector2.ZERO)

static func helmet(v, at: Vector2, tint: Color) -> void:
	var crest:=at+Vector2(-4,-13)
	plate(v,[crest,crest+Vector2(-8,-6),crest+Vector2(-20,-4),crest+Vector2(-27,4),crest+Vector2(-13,0),crest+Vector2(-7,4)],CLOTH,tint)
	plate(v,[at+Vector2(-12,10),at+Vector2(-14,-4),at+Vector2(-7,-13),
		at+Vector2(7,-14),at+Vector2(16,-6),at+Vector2(15,9),at+Vector2(6,15)],STEEL,tint)
	plate(v,[at+Vector2(-9,-7),at+Vector2(4,-11),at+Vector2(12,-5),
		at+Vector2(11,-1),at+Vector2(-5,1)],MAIL,tint)
	v.draw_line(at+Vector2(2,2),at+Vector2(15,0),OUTLINE*tint,3.8,true)
	v.draw_line(at+Vector2(8,1),at+Vector2(13,0),GOLD*tint,1.1,true)
	for i in 3:
		v.draw_line(at+Vector2(3+i*3,5),at+Vector2(3+i*3,10-i),OUTLINE*tint,1.4,true)
	v.draw_line(at+Vector2(-7,-11),at+Vector2(-10,6),CLOTH*tint,4,true)

static func boot(v, hip: Vector2, foot: Vector2, tint: Color) -> void:
	var knee := (hip+foot)*.5+Vector2(4,0)
	v.draw_polyline(PackedVector2Array([hip,knee,foot-Vector2(0,5)]),OUTLINE*tint,12,true)
	v.draw_polyline(PackedVector2Array([hip,knee,foot-Vector2(0,5)]),MAIL*tint,8,true)
	plate(v,[foot+Vector2(-5,-10),foot+Vector2(4,-9),foot+Vector2(11,-4),
		foot+Vector2(10,0),foot+Vector2(-6,0)],STEEL,tint)

static func paint(v, feet: Vector2, height: float, facing: int, tint: Color,
		stride: float, moving: bool, airborne: bool, clock: float, strike: float=0.0,
		bash: bool=false, guarding: bool=false) -> void:
	var scale := height/84.0
	v.actor_transform(feet,0.0,Vector2(facing*scale,scale))
	var step := sin(stride*TAU) if moving else 0.0
	var rise := 2.0*absf(step) if moving else sin(clock*3.1)
	var lean := Vector2(strike*9.0,-rise)
	var back := Vector2(-7-step*12,-maxf(0,step)*6)
	var front := Vector2(7+step*12,maxf(0,-step)*-6)
	if airborne:
		back=Vector2(-13,-12)
		front=Vector2(14,-4)
	boot(v,Vector2(-8,-34)+lean,back,tint.darkened(.22))
	boot(v,Vector2(5,-32)+lean,front,tint)
	plate(v,[Vector2(-15,-62)+lean,Vector2(-5,-57)+lean,Vector2(-12,-34),
		Vector2(-27-maxf(0.0,step)*3,-25),Vector2(-25,-38)],CLOTH,tint)
	plate(v,[lean+Vector2(-16,-60),lean+Vector2(-8,-67),lean+Vector2(12,-62),
		lean+Vector2(15,-51),lean+Vector2(8,-33),lean+Vector2(-12,-34)],MAIL,tint)
	for row in 3:
		var y := -53.0+4.0*row
		v.draw_line(lean+Vector2(-12,y),lean+Vector2(9,y-2),STEEL.darkened(.4)*tint,1.3,true)
	v.draw_line(lean+Vector2(-12,-39),lean+Vector2(11,-39),GOLD*tint,3,true)
	v.draw_line(lean+Vector2(-13,-55),lean+Vector2(5,-58),STEEL*tint,5,true)
	var hand := lean+Vector2(-18+strike*(40.0 if not bash else 11.0),-49)
	var tip := hand+Vector2(lerpf(-24,40,strike),lerpf(22,-6,strike))
	v.draw_line(hand,tip,OUTLINE*tint,7,true)
	v.draw_line(hand,tip,STEEL*tint,3.5,true)
	plate(v,[hand+Vector2(-7,-6),hand+Vector2(-4,-12),hand+Vector2(6,-13),hand+Vector2(10,-6),hand+Vector2(3,-3)],STEEL,tint)
	v.draw_circle(hand,5,OUTLINE*tint,true,-1,true)
	v.draw_circle(hand,4,GOLD*tint,true,-1,true)
	helmet(v,lean+Vector2(2,-70),tint)
	var shield := lean+Vector2(17+strike*(20.0 if bash else -5.0),-44.0 if not guarding else -55.0)
	plate(v,[shield+Vector2(-9,-20),shield+Vector2(12,-21),shield+Vector2(19,-13),
		shield+Vector2(15,12),shield+Vector2(3,25),shield+Vector2(-11,11)],
		GOLD if guarding else STEEL,tint)
	plate(v,[shield+Vector2(-5,-15),shield+Vector2(11,-16),shield+Vector2(14,-11),
		shield+Vector2(11,10),shield+Vector2(3,19),shield+Vector2(-7,8)],CLOTH,tint)
	v.draw_polyline(PackedVector2Array([shield+Vector2(-4,1),shield+Vector2(3,-7),
		shield+Vector2(10,1)]),GOLD*tint,2.4,true)
	v.draw_line(shield+Vector2(-6,-13),shield+Vector2(-4,7),ACCENT.darkened(.28)*tint,1.2,true)
	v.draw_line(shield+Vector2(3,-6),shield+Vector2(3,14),GOLD*tint,2,true)
	v.draw_circle(shield+Vector2(3,2),5,OUTLINE*tint)
	v.draw_circle(shield+Vector2(3,2),3.7,GOLD*tint)
	v.draw_circle(shield+Vector2(2,1),2,ACCENT*tint)
	for stud in [Vector2(-5,-17),Vector2(12,-17),Vector2(4,20)]:
		v.draw_circle(shield+stud,1.4,GOLD*tint,true,-1,true)
	if bash and strike>.33:
		v.draw_arc(shield+Vector2(2,0),26,-.98,1.04,18,Color(ACCENT,.8)*tint,2.2,true)
	v.actor_transform(Vector2.ZERO)
