extends RefCounted
## New, independently selected gameplay layouts. Geometry is authoritative:
## every deck/rock uses the normal collider, every rail joins real surfaces.
## The two existing creature slots and the clear ground-route budget remain.
const PLAINS := [
	# A high watchwalk above the courtyard. The shorter western platform is
	# also reachable by a running jump, while rails connect both heights.
	{"id":"stone_watchwalk","rock":[],"deck":[[58,170,77],[163,297,167],[399,212,77]],
	 "rung":[[92,0,77],[193,77,167],[429,77,167],[578,0,77]],
	 "foe":[[297,1],[522,2]],
	 "prop":[["ruin",308,0],["campfire",264,0],["lantern",135,77],["lantern",289,167],["crates",518,77]]},
	# Separate high terraces across an exposed yard; no mandatory upward jump.
	{"id":"twin_guardposts","rock":[],"deck":[[44,186,115],[414,192,145],[111,146,209]],
	 "rung":[[74,0,115],[153,115,209],[567,0,145]],
	 "foe":[[214,2],[483,1]],
	 "prop":[["tower",285,0],["campfire",358,0],["lantern",188,209],["lantern",489,145]]},
	# Low boulder steps with a tall, long alternative route above them. Widely
	# spaced rocks never require speed gear and don't sit below the bridge.
	{"id":"stony_trade_road","rock":[[82,64,32],[496,68,35]],"deck":[[209,240,136]],
	 "rung":[[242,0,136],[417,0,136]],"foe":[[327,0],[585,-1]],
	 "prop":[["route_plains_bones",113,32],["camp",325,0],["lantern",326,136],["campfire",462,0]]},
	# Broad elevated walkway above an open caravan court. Ground-accessible
	# flanks and two real routes across the level differ from the split span.
	{"id":"caravan_court","rock":[],"deck":[[67,526,103],[207,250,195]],
	 "rung":[[100,0,103],[243,103,195],[553,0,103]],
	 "foe":[[333,1],[490,0]],
	 "prop":[["camp",279,0],["camp",428,0],["crates",152,103],["lantern",338,195],["lantern",496,103]]}
]
const MINE := [
	# Two connected decks and independent exit to the mine-floor.
	{"id":"ore_causeway","rock":[],"deck":[[88,488,123],[178,286,221]],
	 "rung":[[130,0,123],[209,123,221],[541,0,123]],
	 "foe":[[333,1],[493,0]],
	 "prop":[["route_mine_depot_cart",244,0],["route_mine_depot_ore",407,0],
		["lantern",324,221],["crates",395,123],["lantern",493,123]]},
	# Switch sides through a vertical stair of real, overlapping catwalks.
	{"id":"staggered_shafts","rock":[],"deck":[[50,226,95],[197,268,187],[331,257,280],[421,184,95]],
	 "rung":[[87,0,95],[237,95,187],[374,187,280],[444,95,187],[571,0,95]],
	 "foe":[[348,1],[502,2]],
	 "prop":[["cave_arch",343,0],["route_mine_depot_ore",112,0],["lantern",352,187],["lantern",506,280],["crates",547,95]]},
	# Twin ore stations; the short high bridge can be reached from both sides,
	# and the tall ore station has its own rail if the other side is bypassed.
	{"id":"twin_ore_stations","rock":[],"deck":[[58,247,146],[355,244,146],[254,154,236]],
	 "rung":[[97,0,146],[282,146,236],[379,146,236],[561,0,146]],
	 "foe":[[188,0],[471,1]],
	 "prop":[["route_mine_depot_cart",193,0],["route_mine_adit_winch",331,236],
		["route_mine_depot_cart",465,0],["lantern",158,146],["lantern",511,146]]},
	# A narrow raised workbench near a low rock and an independent two-tier
	# far-side gallery. Main passage is always unlocked, no breakable wall.
	{"id":"quarry_workshop","rock":[[205,60,35]],"deck":[[62,124,91],[306,278,132],[393,198,231]],
	 "rung":[[100,0,91],[344,0,132],[430,132,231],[553,0,132]],
	 "foe":[[130,0],[500,2]],
	 "prop":[["route_mine_depot_ore",155,0],["cave_arch",438,0],
		["lantern",135,91],["crates",481,132],["lantern",499,231]]}
]
const SOURCES := [
	{"fallen_aqueduct":[0],"border_watch":[1],"broken_causeway":[2],"quarry_lift":[3]},
	{"ore_lift":[0,3],"split_gallery":[1],"crystal_switchback":[2]}
]

static func choose(seed_value:int,stage:int,slot:int,room:Dictionary)->Dictionary:
	# Ownership by the distinct original catalog ID prevents duplicate new
	# layouts within a level. Preserve named event/optional/special rooms.
	var eligible:Array=SOURCES[stage].get(room.id,[])
	if eligible.is_empty(): return room
	var k:=hash([seed_value,stage,slot,room.id,"early-room-variety-v1"])
	if posmod(k,3)==0: return room
	return [PLAINS,MINE][stage][eligible[posmod(k>>3,eligible.size())]]

static func changed(stage:int,chunks:Array)->bool:
	for chunk:Dictionary in chunks:
		for room:Dictionary in [PLAINS,MINE][stage]:
			if chunk.id==room.id: return true
	return false

static func compatible(base:Dictionary,candidate:Dictionary)->bool:
	# A tighter room can cause an optional spawn or a container to have no
	# safe slot. Never add, remove, or reroll that seed's budget to rescue it.
	# In that rare case keep the entire unmodified geometry for the stage.
	if base.enemies.size()!=candidate.enemies.size() or base.loot.size()!=candidate.loot.size(): return false
	for i in base.enemies.size():
		var a:Array=base.enemies[i]
		var b:Array=candidate.enemies[i]
		if a.size()!=b.size() or a[0]!=b[0]: return false
		if a.size()>5 and a[5]!=b[5]: return false
	for i in base.loot.size():
		var a:Dictionary=base.loot[i]
		var b:Dictionary=candidate.loot[i]
		for key:String in ["id","kind","gold","tier","potion","indoor","bridge_prize"]:
			if a.get(key)!=b.get(key): return false
		for key:String in ["cache","secret","key_cache"]:
			if a.has(key)!=b.has(key): return false
		if a.has("plains_poi") and not b.has("plains_poi"): return false
	# Preserve existing special routes. New dressings are just artwork around
	# the same supplies. The optional platforms' actual layouts are free to
	# choose another safe site, never remove a route selected before.
	for key:String in ["swing","crumble","fork","cabin","short_gap"]:
		if base.has(key)!=candidate.has(key): return false
	for i in base.chunks.size():
		var a:Dictionary=base.chunks[i]
		var b:Dictionary=candidate.chunks[i]
		if a.has("landmark") and a.get("landmark")!=b.get("landmark"): return false
	return true
