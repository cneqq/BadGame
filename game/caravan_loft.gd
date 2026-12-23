extends RefCounted
## An upper supply loft in the last caravan room of the Night Plains.
## Built AFTER the normal world + loot roll: never changes the canonical
## chest/crate/gold/spawns, even in a seed where the loft cannot be fitted.
const ID := "caravan_loft"
const HEIGHT := 128.0
const DECK_FROM := 186.0
const DECK_TO := 506.0
const RUNG_X := 251.0
const CASK_A := 329.0
const CASK_B := 397.0
const LAMP_X := 478.0
const POSTS := [207.0,486.0]

static func install(world,s:Dictionary) -> void:
	for room:Dictionary in s.chunks:
		if room.id!="last_caravan": continue
		var stage_barrel:Dictionary={}
		var y:float=world.FLOOR-HEIGHT
		var a:=Vector2(world._at(room.origin,CASK_A,room.mirrored),y)
		var b:=Vector2(world._at(room.origin,CASK_B,room.mirrored),y)
		var rung_x:float=world._at(room.origin,RUNG_X,room.mirrored)
		var rung:=Rect2(rung_x-22.0,y,44.0,HEIGHT)
		var left:float=world._left(room.origin,DECK_FROM,DECK_TO-DECK_FROM,room.mirrored)
		var deck:=Rect2(left,y,DECK_TO-DECK_FROM,15.0)
		var posts:Array[float]=[]
		for offset:float in POSTS: posts.append(world._at(room.origin,offset,room.mirrored))
		for obj:Dictionary in s.loot:
			if obj.kind==world.LootProps.BARREL:
				stage_barrel=obj
				continue
			# Never put the new pair next to the ordinary rewards, or cover
			# an existing crate at ground level with a new ladder or timber.
			var x:float=obj.foot.x
			if minf(absf(x-a.x),absf(x-b.x))<world.LootProps.GEOMETRY_REACH: return
			if absf(x-rung_x)<55.0: return
			for support in posts:
				if absf(x-support)<42.0: return
		if stage_barrel.is_empty(): return
		s.scaffolds.append(deck)
		s.ladders.append(rung)
		for support in posts:
			s.props.append({"sprite":"prop_timber_support","x":support,"y":world.FLOOR,
				"w":30.0,"h":HEIGHT-7.0})
		world._add_prop(s,"lantern",world._at(room.origin,LAMP_X,room.mirrored),y)
		stage_barrel.foot=a
		stage_barrel.site=ID
		var mate:Dictionary=stage_barrel.duplicate()
		mate.id=s.loot.size()
		mate.foot=b
		s.loot.append(mate)
		return
