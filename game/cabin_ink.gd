extends RefCounted
const Run = preload("res://game/run_model.gd")

static func paint(canvas: Node2D, model: Run, cam: float, clock: float, x: float)->void:
	var facade:=preload("res://assets/route_cabin.webp")
	var interior:=preload("res://assets/cabin_inside.webp")
	var floor_y:=Run.FLOOR
	var fade:float=model.cabin_reveal()
	# Keep the roof and the porch in place when revealing the shop behind the wall.
	var size:=Vector2(512,512.0*facade.get_height()/facade.get_width())
	canvas.draw_texture_rect(facade,Rect2(Vector2(x+53,floor_y+4)-Vector2(size.x*.5,size.y),size),false,Color(.86,.85,.92))
	if fade>0:
		var rect:=Rect2(x-174,floor_y-109,348,110)
		var src:=Vector2(interior.get_size())
		canvas.draw_texture_rect_region(interior,rect,Rect2(src*Vector2(.205,.391),src*Vector2(.59,.36)),Color(1,1,1,fade))
		canvas.draw_line(rect.position,rect.position+Vector2(348,0),Color(.14,.08,.07,fade),7)
		preload("res://game/venom_ink.gd").bloom(canvas,Vector2(x,floor_y-91),42+sin(clock*5)*4,Color(1,.72,.24,.14*fade))
	# Side-on doors pivot outwards. Only the approaching leaf opens.
	for side:float in [-1.0,1.0]:
		var threshold:=x+side*Run.CABIN_SIDE
		var distance:=absf(model.p.x-cam-threshold)
		var opening:=1.0-smoothstep(12,65,distance)
		var hinge:=Vector2(threshold,floor_y-3)
		var leaf:=Vector2(side*(8+opening*33),-5*opening)
		var up:=Vector2(0,-95)
		canvas.draw_colored_polygon(PackedVector2Array([hinge,hinge+up,hinge+up+leaf,hinge+leaf]),Color("#492c24"))
		for j in 4:
			var post:=hinge+leaf*j/3.0
			canvas.draw_line(post,post+up,Color("#291c20"),2,true)
		for h in [16,76]:
			canvas.draw_line(hinge-Vector2(0,h),hinge+leaf-Vector2(0,h),Color("#80706a"),4,true)
		canvas.draw_circle(hinge+leaf-Vector2(0,43),3,Color("#ffcc7c"))
