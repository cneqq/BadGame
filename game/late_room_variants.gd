extends RefCounted
## Distinct, authored 660-pixel layouts; choose with a separate seed stream.
## The two spawn slots stay in their original order. Only ordinary third-room
## variants on Night, and unprotected Ice rooms, are eligible: never replace
## the room that owns an altar, loft, ice ledge, sled shelf or falling shard.
## Lower ground remains traversable with starter gear. All high walks have
## their own connected ladders, not collision inferred from a painted detail.
const ICICLE := preload("res://game/ice_icicle.gd")

const ICE := [
	{"id":"ice_arch_viaduct",
	 "rock":[[583,57,38]],"deck":[[80,177,73],[310,221,154]],
	 "rung":[[124,0,73],[490,0,154]],"foe":[[197,0],[411,1]],
	 "prop":[["route_ice_ruined_arch",423,0],["route_ice_shards",285,0],
		["ice_crystal",610,38],["lantern",220,73],["lantern",352,154]]},
	{"id":"ice_crystal_stair",
	 "rock":[],"deck":[[78,176,77],[196,180,154],[316,181,232],[439,153,155]],
	 "rung":[[110,0,77],[226,77,154],[346,154,232],[470,155,232],[561,0,155]],
	 "foe":[[275,1],[405,2]],
	 "prop":[["route_ice_shards",65,0],["ice_formation",315,0],
		["route_ice_crystals",573,0],["lantern",160,77],["lantern",401,232]]},
	{"id":"ice_sled_depot",
	 "rock":[[42,60,44]],"deck":[[118,431,94],[390,144,184]],
	 "rung":[[153,0,94],[523,0,94],[419,94,184]],
	 "foe":[[277,0],[483,1]],
	 "prop":[["ice_crystal",72,44],["route_ice_sled",309,0],
		["route_ice_ruined_arch",378,0],["crates",348,94],["lantern",488,184]]},
	{"id":"ice_twin_galleries",
	 "rock":[],"deck":[[81,195,86],[98,173,170],[126,137,255],[386,206,102],[424,153,191]],
	 "rung":[[113,0,86],[152,86,170],[222,170,255],[534,0,102],[462,102,191]],
	 "foe":[[180,2],[496,4]],
	 "prop":[["route_ice_watchtower",195,0],["route_ice_shards",343,0],
		["ice_formation",510,0],["lantern",199,255],["lantern",547,191]]},
	{"id":"ice_survey_bridge",
	 "rock":[],"deck":[[74,177,90],[411,174,90],[194,271,177]],
	 "rung":[[110,0,90],[220,90,177],[438,90,177],[552,0,90]],
	 "foe":[[319,2],[508,1]],
	 "prop":[["route_ice_ruined_arch",335,0],["route_ice_crystals",97,0],
		["route_ice_sled",561,0],["lantern",273,177],["lantern",508,90]]},
	{"id":"ice_drift_spurs",
	 "rock":[[588,63,45]],"deck":[[78,196,86],[330,126,81],[219,190,169],[355,209,254]],
	 "rung":[[112,0,86],[244,86,169],[423,0,81],[374,81,169],[386,169,254],[533,0,254]],
	 "foe":[[292,2],[474,3]],
	 "prop":[["ice_formation",206,0],["route_ice_shards",323,0],
		["route_ice_sled",513,0],["ice_crystal",620,45],["lantern",445,254]]}
]

const NIGHT := [
	{"id":"night_gatehouse",
	 "rock":[],"deck":[[85,180,79],[397,177,79],[210,244,167]],
	 "rung":[[117,0,79],[236,79,167],[428,79,167],[542,0,79]],
	 "foe":[[316,2],[488,1]],
	 "prop":[["route_night_castle",332,0],["route_night_brazier",78,0],
		["route_night_crypt_banner",525,79],["lantern",330,167]]},
	{"id":"night_siege_yard",
	 "rock":[[41,62,40]],"deck":[[126,415,91],[136,157,184],[374,153,184]],
	 "rung":[[159,0,91],[260,91,184],[471,91,184],[509,0,91]],
	 "foe":[[211,1],[448,2]],
	 "prop":[["route_night_siege_cart",319,0],["campfire",598,0],
		["crates",327,91],["lantern",189,184],["lantern",436,184]]},
	{"id":"night_idol_steps",
	 "rock":[],"deck":[[88,209,76],[238,190,152],[368,211,228]],
	 "rung":[[122,0,76],[268,76,152],[397,152,228],[546,0,228]],
	 "foe":[[326,1],[477,2]],
	 "prop":[["route_night_idol",332,0],["route_night_crypt_tree",601,0],
		["lantern",173,76],["route_night_crypt_banner",512,228]]},
	{"id":"night_burned_sentries",
	 "rock":[[251,61,44]],"deck":[[79,151,66],[317,148,136],[516,103,88]],
	 "rung":[[116,0,66],[408,0,136],[571,0,88]],
	 "foe":[[170,0],[377,1]],
	 "prop":[["route_night_belfry",151,0],["night_ruin",280,44],
		["route_night_brazier",491,0],["lantern",568,88]]},
	{"id":"night_crypt_balcony",
	 "rock":[[41,68,43]],"deck":[[156,178,89],[298,277,178]],
	 "rung":[[185,0,89],[316,89,178],[542,0,178]],
	 "foe":[[237,0],[427,1]],
	 "prop":[["route_night_crypt",443,0],["route_night_idol",195,0],
		["route_night_crypt_tree",618,0],["lantern",273,89],["lantern",470,178]]},
	{"id":"night_bell_ramparts",
	 "rock":[],"deck":[[88,180,103],[211,272,205],[418,166,118]],
	 "rung":[[128,0,103],[241,103,205],[450,118,205],[551,0,118]],
	 "foe":[[333,1],[517,2]],
	 "prop":[["route_night_belfry",345,0],["route_night_crypt_banner",156,103],
		["route_night_brazier",594,0],["lantern",275,205],["lantern",519,118]]}
]

static func choose(seed_value:int,stage:int,slot:int,room:Dictionary,used:Array)->Dictionary:
	# Leave every event-owning room EXACTLY as it was selected. In particular
	# never steal the ground beneath the Frozen Fault's existing sled shelf.
	if stage==2 and room.id not in ["glacial_bridge","route_ice_signal_tower","route_ice_frozen_archive"]: return room
	if stage==3 and room.id not in ["watchfire","ash_bridge","ruined_belfry","crypt_terraces"]: return room
	var catalog:=ICE if stage==2 else NIGHT
	# Keep the old shapes in circulation as well as the new authored ones.
	# Avoid two copies of the same new layout in one run by advancing in
	# the fixed catalog if a previous eligible slot selected it.
	var pick:=posmod(hash([seed_value,stage,slot,"late-room-layout-v1"]),8)
	if pick>=catalog.size(): return room
	for _i in catalog.size():
		var selection:Dictionary=catalog[pick]
		if not used.any(func(c): return c.id==selection.id): return selection
		pick=(pick+1)%catalog.size()
	return room

static func selected(chunks:Array)->bool:
	for room in chunks:
		for variant in ICE+NIGHT:
			if room.id==variant.id: return true
	return false

# The alternative is allowed to move ordinary encounters/drops, but never
# omit a reward, change its contents, or remove a protected event/route.
static func compatible(base:Dictionary,variant:Dictionary)->bool:
	if base.loot.size()!=variant.loot.size(): return false
	for i in base.loot.size():
		var a:Dictionary=base.loot[i].duplicate()
		var b:Dictionary=variant.loot[i].duplicate()
		a.erase("foot"); b.erase("foot")
		if a!=b: return false
	for field in ["ice_slide","ice_bridge","fork"]:
		if base.has(field) and not variant.has(field): return false
		if field!="fork" and base.has(field) and base[field]!=variant[field]: return false
	for room in base.chunks:
		if room.has("landmark"):
			if not variant.chunks.any(func(c): return c==room): return false
	return true
