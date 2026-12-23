extends RefCounted
## Add an optional upper line to an ordinary room AFTER its spawns, terrain,
## authored events and loot are final. Choosing another room must not reroll
## a seed. All distances are room-local (x, height above the ground).
## Art can change independently of the collision and never acts as a floor.
const SITES := [
	{"room":"hunters_camp","id":"camp_storewalk",
		# Two original boulders become approaches to a camp supply rack.
		"decks":[[244,275,116]],"struts":[[254,45,116],[493,62,116]],
		"art":[["crates",348,116],["lantern",445,116]]},
	{"room":"timber_mine","id":"cart_siding",
		# Upper service siding links the tall original gallery to its exit rock.
		"decks":[[415,240,166]],"struts":[[421,96,166],[646,0,166]],
		"art":[["route_mine_siding_cart",490,166]]},
	{"room":"frozen_fault","id":"sled_shelf",
		# Climb over the old fault or descend the far lip via its second step.
		"decks":[[429,151,177],[601,52,105]],
		"struts":[[441,109,177],[485,0,177],[621,0,105]],
		"art":[["route_ice_sled",505,177]]},
]

static func _anchored(x:float,y:float,w:float,h:float) -> Rect2:
	return Rect2(x-w*.5,y-h,w,h)

static func _footing(world,stage:int,s:Dictionary,x:float,y:float) -> bool:
	for dx:float in [-5.0,5.0]:
		var px:=x+dx
		if is_equal_approx(float(world.floor_y_at(stage,px)),y): continue
		var seated:=false
		for surface:Rect2 in s.rocks+s.scaffolds:
			if is_equal_approx(surface.position.y,y) and px>=surface.position.x and px<=surface.end.x:
				seated=true
				break
		if not seated: return false
	return true

static func _install(world,stage:int,s:Dictionary,room:Dictionary,site:Dictionary)->bool:
	var origin:float=room.origin
	var mirror:bool=room.mirrored
	var floor_y:float=world.FLOOR
	var new_decks:Array[Rect2]=[]
	var pieces:Array[Rect2]=[]
	var new_props:Array[Dictionary]=[]
	for d:Array in site.decks:
		var deck:=Rect2(world._left(origin,d[0],d[1],mirror),floor_y-d[2],d[1],15.0)
		new_decks.append(deck)
		pieces.append(deck)
	for p:Array in site.struts:
		var x:float=world._at(origin,p[0],mirror)
		var y:float=floor_y-p[1]
		if not _footing(world,stage,s,x,y): return false
		var post:=_anchored(x,y,12.0,p[2]-p[1]-7.0)
		new_props.append({"sprite":"prop_ice_support" if stage==2 else "prop_timber_support",
				"x":x,"y":y,"w":post.size.x,"h":post.size.y})
		pieces.append(post)
	for a:Array in site.art:
		var dims:Vector2=world.prop_size(a[0])
		var anchor:=Vector2(world._at(origin,a[1],mirror),floor_y-a[2])
		pieces.append(_anchored(anchor.x,anchor.y,dims.x,dims.y))

	# Some seeds have an optional miniboss/flag, ground loot, or a guide lamp
	# beside this room. Keep those exact sites rather than moving any of them.
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	for prop:Dictionary in s.props:
		occupied.append(_anchored(prop.x,prop.y,prop.w,prop.h))
	for obj:Dictionary in s.loot:
		var dims:Vector2=world.LootProps.SIZES.get(obj.kind,Vector2(45,46))
		occupied.append(_anchored(obj.foot.x,obj.foot.y,dims.x+24.0,dims.y+12.0))
	for f:Array in s.enemies:
		if stage==0 and f[0]==world.PLAINS_MINIBOSS_SPECIES and f[1]>=origin and f[1]<=origin+world.MODULE_WIDTH:
			return false
		occupied.append(_anchored(f[1],f[2],50.0,77.0))
	for part:Rect2 in pieces:
		for obstacle:Rect2 in occupied:
			if part.intersects(obstacle): return false
	s.scaffolds.append_array(new_decks)
	s.props.append_array(new_props)
	for a:Array in site.art:
		world._add_prop(s,a[0],world._at(origin,a[1],mirror),floor_y-a[2])
	room.landmark=site.id
	return true

static func install(world,stage:int,s:Dictionary) -> void:
	if stage<0 or stage>=SITES.size(): return
	var site:Dictionary=SITES[stage]
	if posmod(hash([world.run_seed,site.id,"room-landmark-v1"]),3)==0: return
	for room:Dictionary in s.chunks:
		if room.id==site.room:
			_install(world,stage,s,room,site)
			return
