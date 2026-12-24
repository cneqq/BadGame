extends RefCounted
## Two alternate authored approaches per surface biome. The previously
## authored scene remains one of three choices. Each new approach replaces
## only the pre-room terrain and structures, after the canonical rolls.
const Forest=preload("res://game/forest_slice.gd")
const Night=preload("res://game/night_route.gd")
const FLOOR:=421.0
const PLAINS_XS:=[[],[480.,575.,860.,960.],[480.,552.,684.,752.,910.,976.]]
const PLAINS_YS:=[[],[FLOOR,386.,386.,FLOOR],[FLOOR,461.,461.,441.,441.,FLOOR]]
const NIGHT_XS:=[[],[320.,444.,520.,642.,816.,920.,1008.,1100.,1248.,1360.,1432.,1616.,1792.],
	[320.,470.,800.,1008.,1100.,1232.,1320.,1416.,1608.,1792.]]
const NIGHT_YS:=[[],[FLOOR,390.,390.,450.,450.,458.,FLOOR,FLOOR,389.,389.,452.,452.,FLOOR],
	[FLOOR,473.,473.,FLOOR,FLOOR,448.,448.,475.,475.,FLOOR]]
const NIGHT_NAMES:=[[],["crypt_approach","belfry_hill"],["siege_gully","old_guard_court"]]

static func edges(stage:int,variant:int)->Array:
	return (PLAINS_XS if stage==0 else NIGHT_XS)[variant]

static func height(stage:int,variant:int,x:float)->float:
	var xs:Array=edges(stage,variant)
	var ys:Array=(PLAINS_YS if stage==0 else NIGHT_YS)[variant]
	if x<=xs[0] or x>=xs[-1]: return FLOOR
	for i:int in range(1,xs.size()):
		if x<=xs[i]: return lerpf(ys[i-1],ys[i],inverse_lerp(xs[i-1],xs[i],x))
	return FLOOR

static func segment_limit(stage:int,variant:int,a:Vector2,b:Vector2)->float:
	# Solve on the same piecewise-linear surface drawn by TerrainInk.
	var xs:Array=edges(stage,variant)
	if minf(a.x,b.x)>xs[-1] or maxf(a.x,b.x)<xs[0]: return 1.0
	var dx:=b.x-a.x
	var near:=1.0
	for i:int in range(xs.size()-1):
		var lo:=0.0
		var hi:=near
		if absf(dx)<.00001:
			if a.x<xs[i] or a.x>xs[i+1]: continue
		else:
			var u:float=(xs[i]-a.x)/dx
			var v:float=(xs[i+1]-a.x)/dx
			lo=maxf(0.,minf(u,v))
			hi=minf(near,maxf(u,v))
			if lo>=hi: continue
		var p:=a.lerp(b,lo)
		var q:=a.lerp(b,hi)
		var d0:=p.y-height(stage,variant,p.x)
		var d1:=q.y-height(stage,variant,q.x)
		if d0>.02: near=minf(near,lo)
		elif d1>.02: near=minf(near,lerpf(lo,hi,clampf(-d0/(d1-d0),0.,1.)))
	return near

static func _prop(world,s:Dictionary,stage:int,variant:int,id:String,x:float)->void:
	var size:Vector2=world.prop_size(id)
	# Bury the base into the near bank, never float the uphill corner across
	# a slope. These are backdrop silhouettes; the decks own collision.
	var y:=height(stage,variant,x)
	for i:int in range(9):
		y=maxf(y,height(stage,variant,x-size.x*.5+size.x*i/8.))
	world._add_prop(s,id,x,y)

static func _piece(world,s:Dictionary,stage:int,variant:int,deck:Rect2,rungs:Array,lamp:=true)->void:
	s.scaffolds.append(deck)
	for x:float in rungs:
		var y:=height(stage,variant,x)
		s.ladders.append(Rect2(x-22.,deck.position.y,44.,y-deck.position.y))
	for x:float in [deck.position.x+22.,deck.end.x-22.]:
		var y:=height(stage,variant,x)
		y=maxf(y,maxf(height(stage,variant,x-15.),height(stage,variant,x+15.)))
		var top:=deck.position.y+7.
		s.props.append({"sprite":"prop_timber_support","x":x,"y":y+1.,"w":26.,"h":y-top+1.})
	if lamp: world._add_prop(s,"lantern",deck.get_center().x,deck.position.y)

static func install(world,stage:int,s:Dictionary)->void:
	if stage not in [0,3]: return
	var variant:=posmod(hash([world.run_seed,stage,"surface-entry-v1"]),3)
	if not variant: return
	s.entry_variant=variant
	# Existing entrance-only ground loot has its existing ID and amount.
	# Its X is always a known flat patch in all three approaches.
	for obj:Dictionary in s.loot:
		var foot:Vector2=obj.foot
		if stage==0 and foot.x<Forest.ROOMS_FROM and absf(foot.y-Forest.height(foot.x))<.05:
			obj.foot.y=height(stage,variant,foot.x)
	if stage==0:
		s.scaffolds.erase(Forest.DECK)
		s.ladders.erase(Forest.LEFT_LADDER)
		s.ladders.erase(Forest.TOWER_LADDER)
		if variant==1:
			# Raised stone arch and a long upper lookout, above a clear road.
			_prop(world,s,stage,variant,"route_plains_tunnel_arch",714.)
			_piece(world,s,stage,variant,Rect2(580,278,266,15),[600.,826.])
		else:
			# Split-height gully with independent access to its two watchwalks.
			_prop(world,s,stage,variant,"ruin",621.)
			_prop(world,s,stage,variant,"route_oak",826.)
			_piece(world,s,stage,variant,Rect2(526,325,180,15),[580.])
			_piece(world,s,stage,variant,Rect2(753,302,170,15),[867.])
		return
	# Keep the night chest and key platforms at their exact original
	# coordinates. The two authored approaches' only other fixed contents
	# are the four existing enemy slots. Move their feet to the new earth.
	s.chunks[0].id=NIGHT_NAMES[variant][0]
	s.chunks[1].id=NIGHT_NAMES[variant][1]
	for spawn:Array in s.enemies:
		if float(spawn[1])<1792. and absf(float(spawn[2])-Night.height(spawn[1]))<.05:
			spawn[2]=height(stage,variant,spawn[1])
	for deck:Rect2 in Night.PIERS: s.scaffolds.erase(deck)
	s.scaffolds.erase(Night.REFUGE_TOP)
	for i:int in Night.STEP_Y.size(): s.scaffolds.erase(Night.step_deck(i))
	# Both reward supports have permanent ladders from the lower path.
	_piece(world,s,stage,variant,Night.PIERS[1],[672.],false)
	_piece(world,s,stage,variant,Night.REFUGE_TOP,[1560.],false)
	if variant==1:
		_prop(world,s,stage,variant,"route_night_crypt",507.)
		_prop(world,s,stage,variant,"route_night_crypt_tree",851.)
		_prop(world,s,stage,variant,"route_night_belfry",1325.)
		_prop(world,s,stage,variant,"route_night_brazier",1700.)
		_piece(world,s,stage,variant,Rect2(452,280,198,15),[478.])
		_piece(world,s,stage,variant,Rect2(1188,259,208,15),[1300.])
	else:
		_prop(world,s,stage,variant,"route_night_siege_cart",533.)
		_prop(world,s,stage,variant,"route_night_castle",847.)
		_prop(world,s,stage,variant,"route_night_idol",1325.)
		_prop(world,s,stage,variant,"route_night_crypt_banner",1720.)
		_piece(world,s,stage,variant,Rect2(448,328,202,15),[510.])
		_piece(world,s,stage,variant,Rect2(759,310,170,15),[780.])
		_piece(world,s,stage,variant,Rect2(1188,321,199,15),[1260.])
