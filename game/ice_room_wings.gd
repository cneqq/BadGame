extends RefCounted
## Geometry variants for the two formerly invariant Ice Cave rooms. The middle
## terrace/shaft belong to existing fragile-bridge/icicle events; never remove
## those rooms. Choose in a separate stream from combat, loot and room order.
const TERRACES := [
	{"id":"ice_gate_causeway",
	 "rock":[],"deck":[[58,544,172]],
	 "rung":[[92,0,172],[565,0,172]],"foe":[[173,-1],[468,0]],
	 "prop":[["route_ice_archive_gate",333,0],["route_ice_shards",162,0],
		["route_ice_sled",493,0],["lantern",192,172],["route_ice_crystals",449,172]]},
	{"id":"ice_watch_stairs",
	 "rock":[],"deck":[[57,192,60],[178,182,117],[310,180,167],[428,170,222]],
	 "rung":[[90,0,60],[212,60,117],[345,117,167],[458,167,222],[566,0,222]],
	 "foe":[[126,-1],[530,3]],
	 "prop":[["ice_crystal",128,60],["route_ice_sled",240,0],["route_ice_watchtower",435,0],
		["lantern",359,167],["route_ice_shards",508,222]]}
]
const SHAFTS := [
	{"id":"ice_split_sentries",
	 "rock":[],"deck":[[53,180,97],[74,146,189],[426,179,73],[416,157,150]],
	 "rung":[[86,0,97],[178,97,189],[569,0,73],[460,73,150]],
	 "foe":[[136,1],[507,3]],
	 "prop":[["route_ice_ruined_arch",154,0],["route_ice_crystals",299,0],
		["ice_formation",510,0],["lantern",160,189],["lantern",486,150]]},
	{"id":"ice_sled_loft",
	 "rock":[],"deck":[[59,202,75],[208,297,152],[425,170,76]],
	 "rung":[[92,0,75],[233,75,152],[464,76,152],[559,0,76]],
	 "foe":[[342,1],[502,2]],
	 "prop":[["route_ice_sled",146,75],["route_ice_ruined_arch",344,0],
		["route_ice_shards",361,152],["route_ice_sled",523,76],["lantern",418,152]]}
]

static func replacements(seed_value:int,chunks:Array)->Dictionary:
	var chosen:Dictionary={}
	for i:int in [0,chunks.size()-1]:
		var id:String=chunks[i].id
		if id not in ["ice_terrace","blue_mine"]: continue
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([seed_value,id,"ice-ordinary-wings-v1"])
		var n:=rng.randi_range(0,2)
		if n!=2: chosen[id]=(TERRACES if id=="ice_terrace" else SHAFTS)[n]
	return chosen
