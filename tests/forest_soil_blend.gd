extends SceneTree
# Select the actual game from the mobile UI, walk through the old/new soil
# join, then audit the real painter commands without requiring a GPU.
const Ink := preload("res://game/forest_slice_ink.gd")
const Route := preload("res://game/forest_slice.gd")
const World := preload("res://game/world.gd")
const Run := preload("res://game/run_model.gd")
const STEP:=1.0/60
var fails:=0
var draws:=0

class Trace:
	var gradients: Array = []
	var regions: Array = []
	func draw_rect(_r:Rect2,_c:Color) -> void: pass
	func draw_colored_polygon(_p:PackedVector2Array,_c:Color) -> void: pass
	func draw_texture_rect(_t:Texture2D,_r:Rect2,_tile:bool,_c:Color=Color.WHITE) -> void: pass
	func draw_texture_rect_region(t:Texture2D,r:Rect2,s:Rect2) -> void: regions.append([t.resource_path,r,s])
	func draw_polygon(p:PackedVector2Array,c:PackedColorArray,uv:PackedVector2Array=PackedVector2Array(),t:Texture2D=null) -> void: gradients.append([p,c,uv,t])

func _initialize() -> void: call_deferred("exercise")

func ck(ok:bool,msg:String) -> void:
	if not ok:
		fails+=1
		push_error(msg)

func audit() -> void:
	ck(is_equal_approx(Ink.soil_coverage(Ink.SOIL_BLEND_FROM),1.0) and is_equal_approx(Ink.soil_coverage(Ink.SOIL_BLEND_TO),0.0),"fade endpoints")
	ck(is_equal_approx(Ink.soil_coverage(Route.ROOMS_FROM),.5),"crossfade midpoint remains at old join")
	var previous:=1.0
	for x in range(int(Ink.SOIL_BLEND_FROM),int(Ink.SOIL_BLEND_TO)+1):
		var alpha:=Ink.soil_coverage(x)
		ck(alpha<=previous and alpha>=0.0,"fade must be smooth in one direction")
		previous=alpha
		ck(Route.height(x)==Route.FLOOR,"visual band cannot change height")
	var src:=FileAccess.get_file_as_string("res://game/forest_slice_ink.gd").replace("canvas: CanvasItem","canvas")
	var painter:=GDScript.new()
	painter.source_code=src
	var reloaded:=painter.reload()==OK
	ck(reloaded,"renderer trace source compiles")
	if not reloaded: return
	var t:=Trace.new()
	var grass:=load("res://assets/grass.svg") as Texture2D
	var underlay:=load("res://assets/underlay_plain.svg") as Texture2D
	const CAM:=760.0
	painter.call("terrain",t,CAM,4300.0,grass,underlay)
	ck(t.gradients.size()==2*Ink.SOIL_STRIPS,"no unmasked strip or second earth layer over the fade")
	var prev_right:=Ink.SOIL_BLEND_FROM
	var prev_alpha:=1.0
	for i in range(0,t.gradients.size(),2):
		var base:Array=t.gradients[i]
		var art:Array=t.gradients[i+1]
		var p:PackedVector2Array=art[0]
		var c:PackedColorArray=art[1]
		var uv:PackedVector2Array=art[2]
		var q:PackedVector2Array=base[0]
		var d:PackedColorArray=base[1]
		ck(art[3]==Ink.FLAT and base[3]==null,"immutable original flat PNG above the bed colour")
		ck(is_equal_approx(p[0].x+CAM,prev_right) and is_equal_approx(c[0].a,prev_alpha),"adjacent strips share their x and opacity")
		ck(is_equal_approx(p[0].y+Ink.CREST*Ink.TILE_H_SCALE,Route.FLOOR) and p[0].y==p[1].y,"no slope introduced in art")
		ck(p[2]==q[1] and p[3]==q[0] and c[0].a==d[0].a and c[1].a==d[1].a,"one opacity per pixel, no doubled/empty horizontal band")
		ck(uv[0].x<uv[1].x and uv[0].y==0.0 and uv[3].y==1.0,"whole height of original art with progressive x UV")
		prev_right=p[1].x+CAM
		prev_alpha=c[1].a
	ck(is_equal_approx(prev_right,Ink.SOIL_BLEND_TO) and prev_alpha==0.0,"full old grass resumes exactly after the fade")
	var found_legacy:=false
	for entry in t.regions:
		var r:Rect2=entry[1]
		var uv:Rect2=entry[2]
		if entry[0]!=grass.resource_path: continue
		ck(is_equal_approx(r.size.x,uv.size.x) and (r.position.x+CAM-uv.position.x)/64.0==floorf((r.position.x+CAM-uv.position.x)/64.0),"old grass tiling phase unchanged")
		if is_equal_approx(r.position.x+CAM,Ink.SOIL_BLEND_FROM): found_legacy=true
	ck(found_legacy,"original grass exists under the whole overlap")
	t=Trace.new()
	painter.call("terrain",t,Ink.SOIL_BLEND_TO,4300.0,grass,underlay)
	ck(t.gradients.is_empty(),"no gradient outside the pilot seam")

func touch(view,rect:Rect2,down:bool,number:int=0) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=number
	ev.position=view.get_global_transform_with_canvas()*rect.get_center()
	ev.pressed=down
	view._input(ev)

func tap(view,rect:Rect2) -> void:
	touch(view,rect,true)
	touch(view,rect,false)

func exercise() -> void:
	audit()
	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.set_process(false)
	view.set_physics_process(false)
	view.soundscape.set_muted(true)
	view.draw.connect(func(): draws+=1)
	tap(view,view.home_art.action_rect(0))
	tap(view,view.HERO_PICK[0])
	# Set the normal entry seed so the random room has no rock directly on
	# this test span. Do not clear collision data or move the player.
	var world:=World.new()
	var picked:=false
	for n in range(32):
		world.generate(n)
		var clear:=true
		for rock in world.rocks(0):
			if rock.position.x-Run.PLAYER_HALF<Ink.SOIL_BLEND_TO+8.0: clear=false
		if not clear: continue
		view.model.world.generate(n)
		picked=true
		break
	ck(picked,"need a clear planted fixture beyond the join")
	tap(view,view.SHOP_START)
	var model=view.model
	ck(model.state=="combat" and model.stage==0 and model.p==Vector2(130,421),"real menu enters Plains with original spawn")
	model.immunity=300.0
	var right:Rect2=view.layout.rect_for("right")
	touch(view,right,true,1)
	var cross:=0
	for i in range(340):
		view._physics_process(STEP)
		if model.p.x>=Ink.SOIL_BLEND_FROM and model.p.x<=Ink.SOIL_BLEND_TO:
			ck(model.grounded and model.p.y==Route.FLOOR,"player must walk flat through the material change")
			cross+=1
		if model.p.x>=Ink.SOIL_BLEND_TO: break
	touch(view,right,false,1)
	ck(cross>=20 and model.p.x>=Ink.SOIL_BLEND_TO,"crossed whole seam via touch with no leap or teleport")
	var after_motion:=draws
	for cam in [740.0,1060.0,1121.0]:
		view.cam=cam
		view.queue_redraw()
		await process_frame
		await process_frame
	ck(draws>=after_motion+3,"normal arena draws gradient/legacy from moving camera")
	view.queue_free()
	await process_frame
	print("Soil blend: six continuous 20px strips; ",cross," grounded touch steps; three viewport positions; ",fails," failures.")
	quit(0 if fails==0 else 1)
