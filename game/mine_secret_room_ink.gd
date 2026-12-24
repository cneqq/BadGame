extends RefCounted
## The closed façade is part of the cave's rear wall, not a platform.
## On discovery the mouth/light expose the very same native room geometry.
const WallArt := preload("res://game/route_prop_art.gd")
const Stone := preload("res://assets/terrain_continuous/rock.png")
const Timber := preload("res://game/regional_wood.gd")
const MineArt := preload("res://game/mine_route_variants_ink.gd")
const Lantern := preload("res://assets/prop_lantern.svg")

static func local(rect:Rect2,cam:float)->Rect2:
	rect.position.x-=cam
	return rect

static func draw(v:CanvasItem,room:Dictionary,cam:float,bounds:Rect2)->void:
	if room.is_empty(): return
	if room.bounds.end.x<cam+bounds.position.x or room.bounds.position.x>cam+bounds.end.x: return
	var base:Rect2=local(room.deck,cam)
	var space:=Rect2(Vector2(base.position.x,room.shelf.position.y-44),Vector2(base.size.x,base.position.y-room.shelf.position.y+50))
	var opened:bool=room.opened_at>=0.0
	# Broad rear-wall stone shadow, muted so neither its top nor edges look
	# like jumpable floor while the actual hidden ledges are absent.
	v.draw_texture_rect(Stone,space.grow(8),false,Color("#3a404c") if not opened else Color("#64636a"))
	v.draw_rect(space,Color("#17212f") if opened else Color("#28313b74"))
	# Both states share grounded timber silhouettes, so the closed room
	# appears built into old mining works rather than floating in the cave.
	var wood:=Timber.for_stage(1)
	var beam:Texture2D=wood.get("prop_timber_support")
	for r:Rect2 in room.columns:
		var dest:=local(r,cam)
		if beam:
			v.draw_texture_rect(beam,dest,false,Color(.78,.76,.72) if opened else Color(.35,.38,.43))
		else:
			v.draw_rect(dest,Color("#564638") if opened else Color("#303338"))
			if opened: v.draw_line(dest.position+Vector2(4,0),dest.position+Vector2(4,dest.size.y),Color("#8d704f"),3,true)
	if opened:
		# The ceiling beam is background architecture. The platform and rock
		# walls are painted next by the ordinary collision-driven renderer.
		v.draw_line(space.position+Vector2(6,7),Vector2(space.end.x-6,space.position.y+7),Color("#5f5043"),8,true)
		for y:float in [space.position.y+13,space.position.y+49,space.position.y+85]:
			v.draw_line(Vector2(space.position.x+24,y),Vector2(space.end.x-24,y),Color("#343746"),2,true)
		# Existing ore art seats on the actual lower floor: the room
		# reads as hidden mining storage, not merely a floating chest.
		var ore_x:float=base.position.x+(base.size.x-107 if room.mirrored else 107)
		MineArt.draw(v,"prop_route_mine_depot_ore",Rect2(ore_x-34,base.position.y-54.5,68,54.5))
		var shelf:Rect2=local(room.shelf,cam)
		var lamp:=Rect2(shelf.get_center()-Vector2(16,54),Vector2(32,48))
		v.draw_texture_rect(Lantern,lamp,false)
	var foot:Vector2=room.entry-Vector2(cam,0)
	WallArt.wall(v,foot,opened)
