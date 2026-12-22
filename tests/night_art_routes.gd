extends SceneTree

const Run=preload("res://game/run_model.gd")
const Route=preload("res://game/night_route.gd")
const Ink=preload("res://game/night_route_ink.gd")
const STEP:=1.0/60.0
var checks:=0
var errors:=0
func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func grounded_at(r,x:float,y:float) -> void:
	r.p=Vector2(x,y);r.v=Vector2.ZERO;r.grounded=true;r.climbing=false;r.dropping_through=false

func jump_to(r,target:Rect2) -> bool:
	r.jump_or_climb()
	for frame in range(90):
		var axis:=1.0 if r.p.x<target.get_center().x else 0.0
		r.move(STEP,axis,0.0)
		if r.grounded: return is_equal_approx(r.p.y,target.position.y) and absf(r.p.x-target.get_center().x)<target.size.x*.5+Run.PLAYER_HALF
	return false

# Independently sample the supplied images, at the same rects used for drawing.
# At three inboard points on each collider the bright rim must cover the feet.
func rim(tex: Texture2D, art: Rect2, top: Rect2) -> void:
	var image:=tex.get_image()
	for t:float in [.2,.5,.8]:
		var px:=(top.position+Vector2(top.size.x*t,1)-art.position)/art.size*tex.get_size()
		var ink:=false
		for delta in range(-2,3):
			var color:=image.get_pixel(int(px.x),int(px.y)+delta)
			if color.a>.8 and color.r>.36 and color.g>.38: ink=true
		check(ink,"collider misses grass/stone rim at world x=%.1f"%(top.position.x+top.size.x*t))

func _initialize() -> void:
	for tex:Texture2D in [Ink.AQUEDUCT,Ink.CAMP,Ink.SHORT,Ink.TALL,Ink.CART,Ink.REFUGE,Ink.STAIRS,Ink.FENCE]:
		check(tex!=null and tex.get_width()>0,"night texture missing")
	rim(Ink.SHORT,Route.SHORT_A,Route.PIERS[0])
	rim(Ink.TALL,Route.TALL,Route.PIERS[1])
	rim(Ink.SHORT,Route.SHORT_B,Route.PIERS[2])
	rim(Ink.REFUGE,Route.REFUGE,Route.REFUGE_TOP)
	for j in range(Route.STEP_Y.size()): rim(Ink.STAIRS,Route.STAIRS,Route.step_deck(j))
	for hero in [0,1,2]:
		var r=Run.new();r.start(hero,73);r.stage=3;r.enter_stage()
		check(r.world.chunks(3)[0].id=="ruined_aqueduct" and r.world.chunks(3)[1].id=="abandoned_camp","normal generator includes both rooms")
		for deck:Rect2 in Route.PIERS: check(deck in r.scaffolds(),"stone pier is one-way")
		# Terrain and takeoff vary; approach each lip normally, without speed upgrades.
		grounded_at(r,457.0,r.floor_y_at(457.0))
		for i in range(Route.PIERS.size()):
			var target:Rect2=Route.PIERS[i]
			check(jump_to(r,target),"hero %d missed unassisted aqueduct landing %d at %s"%[hero,i,r.p])
			if i+1<Route.PIERS.size():
				for _tick in range(90):
					if r.p.x>=target.end.x-2.0: break
					r.move(STEP,1,0)
		check(r.can_drop() and r.drop_one_level(),"fall from upper route is optional")
		for frame in range(60): r.move(STEP,0,0)
		check(is_equal_approx(r.p.y,r.floor_y_at(r.p.x)),"fall lands on lower route")
		grounded_at(r,1300,Route.CAMP)
		var seen:={}
		for frame in range(100):
			r.move(STEP,1,0)
			if r.p.x>Route.REFUGE_TOP.get_center().x: break
			if r.p.x>=Route.STEP_X[0]:
				check(r.grounded and is_equal_approx(r.p.y,Route.stair_surface(r.p.x)),"foot left the painted tread going up")
				seen[r.p.y]=true
		check(seen.size()==Route.STEP_Y.size()+1,"walk all treads and reach flag without jumping")
		for frame in range(100):
			r.move(STEP,-1,0)
			if r.p.x<1310: break
			check(r.grounded and is_equal_approx(r.p.y,Route.stair_surface(r.p.x)),"foot left the painted tread on descent")
		check(is_equal_approx(r.p.y,Route.CAMP),"stairs return to camp floor")
	print("Night textures, two rooms and actual movement for three heroes: %d checks, %d failures"%[checks,errors]);quit(1 if errors else 0)
