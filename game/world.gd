extends RefCounted

const BridgeKeySite := preload("res://game/bridge_key_site.gd")
const EarlyRoomVariety := preload("res://game/early_room_variety.gd")
const LateRoomVariants := preload("res://game/late_room_variants.gd")
const MineSecretRoom := preload("res://game/mine_secret_room.gd")
const TimedIceRoom := preload("res://game/timed_ice_room.gd")
const Waysides := preload("res://game/wayside_scenes.gd")
const PathFork := preload("res://game/path_fork.gd")
const Rolling=preload("res://game/rolling_ground.gd")
const Crossing := preload("res://game/crossing.gd")
const Forest := preload("res://game/forest_slice.gd")
const Cave := preload("res://game/cave_slice.gd")
const Ice := preload("res://game/ice_slice.gd")
const IceRoomWings := preload("res://game/ice_room_wings.gd")
const IceBridge := preload("res://game/ice_bridge.gd")
const OptionalRoutes := preload("res://game/optional_routes.gd")
const ExtraRoutes := preload("res://game/extra_routes.gd")
const LootProps := preload("res://game/loot_props.gd")
const CaravanLoft := preload("res://game/caravan_loft.gd")
const RoomLandmarks := preload("res://game/room_landmarks.gd")
const PlainsPoi := preload("res://game/plains_poi.gd")
const SecretCache := preload("res://game/secret_cache.gd")
const IceSlide := preload("res://game/ice_slide.gd")
const SwingPlatform := preload("res://game/swing_platform.gd")
const CrumbleSlope := preload("res://game/crumble_slope.gd")
const NightRoute := preload("res://game/night_route.gd")
const EntryRoutes := preload("res://game/entry_routes.gd")
const REGION_LAYOUTS := [Forest,Cave,Ice,NightRoute]
const FLOOR := Forest.FLOOR
const NAMES := ["Равнина", "Пещера", "Ледяная пещера", "Ночная равнина"]
const MODULE_WIDTH := 660.0

# Local coordinates use +height above the ground. All gameplay and dressing are
# transformed together: mirroring a room never leaves a ladder under empty air.
# Fields: rock/deck [left, width, height], rung [center, bottom_h, top_h],
# foe [center, deck_index or -1 for ground], prop [sprite suffix, center, foot_h].
const PLAINS := [
	{"id":"fallen_aqueduct",
	 "rock":[[44,94,44],[497,80,56]], "deck":[[175,248,84]],
	 "rung":[[200,0,84]], "foe":[[320,0],[449,-1]],
	 "prop":[["ruin",268,0],["crates",391,84],["lantern",540,56],["campfire",609,0]]},
	{"id":"hunters_camp",
	 "rock":[[235,76,45],[458,76,62]], "deck":[],
	 "rung":[], "foe":[[139,-1],[380,-1]],
	 "prop":[["camp",108,0],["campfire",189,0],["crates",414,0],["lantern",285,45]]},
	{"id":"border_watch",
	 "rock":[[67,88,50]], "deck":[[213,249,98],[340,192,185]],
	 "rung":[[244,0,98],[381,98,185]], "foe":[[185,-1],[459,1]],
	 "prop":[["camp",349,0],["crates",418,98],["lantern",502,185],["campfire",581,0]]},
	{"id":"broken_causeway",
	 "rock":[[63,86,44],[518,95,50]], "deck":[[164,130,72],[368,129,72]],
	 "rung":[[189,0,72],[465,0,72]], "foe":[[248,0],[421,1]],
	 "prop":[["ruin",237,0],["crates",398,72],["lantern",215,72],["campfire",334,0]]},
	{"id":"quarry_lift",
	 "rock":[[65,92,42],[184,106,65]], "deck":[[330,235,107]],
	 "rung":[[352,0,107],[539,0,107]], "foe":[[312,-1],[437,0]],
	 "prop":[["crates",421,0],["lantern",477,107]]}
]

const CAVES := [
	{"id":"ore_lift",
	 "rock":[[42,74,45]], "deck":[[152,308,90],[273,222,181],[358,245,268]],
	 "rung":[[178,0,90],[304,90,181],[433,181,268]], "foe":[[237,0],[535,2]],
	 "prop":[["cave_arch",382,0],["crates",404,90],["crystal",456,181],["lantern",558,268]]},
	{"id":"split_gallery",
	 "rock":[[272,76,40]], "deck":[[89,155,91],[366,202,91],[186,244,181]],
	 "rung":[[116,0,91],[542,0,91],[214,91,181],[399,91,181]], "foe":[[161,0],[313,2]],
	 "prop":[["crystal",276,181],["crates",463,91],["lantern",374,181],["crystal",303,40]]},
	{"id":"timber_mine",
	 "rock":[[495,87,52]], "deck":[[108,410,96],[210,202,183]],
	 "rung":[[147,0,96],[378,96,183]], "foe":[[270,1],[610,-1]],
	 "prop":[["cave_arch",296,0],["lantern",324,183],["crates",459,96],["crystal",541,52]]},
	{"id":"crystal_switchback",
	 "rock":[[52,88,52]], "deck":[[190,311,86],[267,254,175],[180,209,264]],
	 "rung":[[223,0,86],[469,86,175],[308,175,264]], "foe":[[365,1],[252,2]],
	 "prop":[["crystal",105,52],["cave_arch",363,0],["crystal",365,86],["lantern",343,264]]},
	{"id":"survey_post",
	 "rock":[[354,86,48]], "deck":[[88,178,95],[274,230,179],[446,153,95]],
	 "rung":[[133,0,95],[548,0,95],[475,95,179]], "foe":[[200,0],[365,1]],
	 "prop":[["crystal",231,0],["crates",217,95],["crystal",350,179],["lantern",453,179]]}
]

const ICE_ROOMS := [
	{"id":"ice_terrace",
	 "rock":[[40,89,44]], "deck":[[186,265,80],[327,216,163]],
	 "rung":[[214,0,80],[380,80,163]], "foe":[[276,-1],[468,1]],
	 "prop":[["ice_crystal",83,44],["ice_formation",297,0],["ice_crystal",456,163]]},
	{"id":"frozen_fault",
	 "rock":[[132,108,58],[496,90,42]], "deck":[[262,188,109]],
	 "rung":[[293,0,109]], "foe":[[100,-1],[394,0]],
	 "prop":[["ice_crystal",178,58],["ice_formation",369,0],["ice_crystal",550,42]]},
	{"id":"glacial_bridge",
	 "rock":[[65,95,52]], "deck":[[207,364,88],[307,142,171]],
	 "rung":[[230,0,88],[533,0,88],[334,88,171],[418,88,171]], "foe":[[275,0],[483,0]],
	 "prop":[["ice_crystal",108,52],["ice_formation",374,0],["ice_crystal",389,171]]},
	{"id":"blue_mine",
	 "rock":[[430,82,63]], "deck":[[100,262,94],[152,180,185],[218,166,268]],
	 "rung":[[133,0,94],[197,94,185],[282,185,268]], "foe":[[358,-1],[325,2]],
	 "prop":[["ice_formation",252,0],["ice_crystal",471,63],["ice_crystal",278,185],["crates",306,94]]}
]

const PROP_SIZE := {"night_ruin":Vector2(88,124),"ruin":Vector2(128,112), "tower":Vector2(128,160),
	"camp":Vector2(128,92), "crystal":Vector2(80,64), "cave_arch":Vector2(144,120),
	"crates":Vector2(64,48), "lantern":Vector2(32,48), "rope":Vector2(24,64),
	"ice_crystal":Vector2(88,76), "ice_arch":Vector2(232,180), "ice_formation":Vector2(112,164),
	"route_oak":Vector2(186,158), "route_sign":Vector2(68,80),
	"route_lift":Vector2(132,127), "route_ore":Vector2(73,60),
	"campfire":Vector2(52,38), "timber_support":Vector2(30,80), "ice_support":Vector2(30,80)}
# Older stages retain their original encounter distributions.
const SPECIES := [[0,1,2,3,4,2,1,0,3], [2,0,1,3,2,4,1,4,0], [1,2,0,4,2,3,1,4], [3,0,1,3,4,2]]
const ICE_BOSS_SPECIES := 5
const NIGHT_BOSS_SPECIES := 6
const CAVE_BOSS_SPECIES := 7
const PLAINS_MINIBOSS_SPECIES := 8
const CAVE_MINIBOSS_SPECIES := 9
const EARLY_MINIBOSSES := [PLAINS_MINIBOSS_SPECIES,CAVE_MINIBOSS_SPECIES]
const EARLY_EXTRA_SPECIES := [[1,3],[2,0]]

var run_seed := 0
var _stages: Array[Dictionary] = []

func _init() -> void:
	generate(0)

func generate(seed_value: int) -> void:
	run_seed = seed_value
	_stages.clear()
	for stage in range(NAMES.size()):
		var rng := RandomNumberGenerator.new()
		# Independent streams: changing a plain template never changes the cave.
		rng.seed = hash([seed_value, stage, "badgame-map-v3"])
		var initial_rng_state:=rng.state
		match stage:
			2: _stages.append(_make_ice_stage(rng))
			3: _stages.append(_make_night_stage(rng))
			_: _stages.append(_make_stage(stage,rng,false))
		var s:=_stages[stage]
		_decorate_stage(stage,s)
		if stage<2:
			# Select the canonical bridge/event arrangement first. Only try the
			# new layouts at that exact room order and legal bridge slot.
			if s.get("gap_was_first",false):
				s=_compatible_bridge(stage,s)
				_stages[stage]=s
			if s.get("early_variety_available",false):
				var gap_slot:=-1
				for i in s.chunks.size():
					if s.chunks[i].id=="short_gap": gap_slot=i;break
				var canonical_flag:=not Waysides.Flag.layout_for(self).is_empty() if stage==0 else false
				rng.state=initial_rng_state
				var candidate:=_make_stage(stage,rng,true,gap_slot)
				_stages[stage]=candidate
				_decorate_stage(stage,candidate)
				var candidate_flag:=not Waysides.Flag.layout_for(self).is_empty() if stage==0 else false
				if candidate_flag==canonical_flag and EarlyRoomVariety.compatible(s,candidate):
					if BridgeKeySite.install(self,stage,candidate):
						s=candidate
				_stages[stage]=s
		elif LateRoomVariants.selected(s.chunks):
			# The late-room alternatives likewise retain the canonical economy
			# and protected events. Restore the exact stage-local RNG state.
			var shard:=LateRoomVariants.ICICLE.layout_for(self) if stage==2 else {}
			rng.state=initial_rng_state
			var baseline:=_make_ice_stage(rng,false) if stage==2 else _make_night_stage(rng,false)
			_stages[stage]=baseline
			_decorate_stage(stage,baseline)
			if LateRoomVariants.compatible(baseline,s) and (stage!=2 or LateRoomVariants.ICICLE.layout_for(self)==shard):
				_stages[stage]=s
			else:
				s=baseline
		# The candidate may have already passed the key-site check above.
		# The selected layout, not a discarded draft, owns scenery and key.
		var gap=s.get("short_gap")
		if gap and gap.key_room_id.is_empty():
			var installed:=BridgeKeySite.install(self,stage,s)
			assert(installed,"No safe key site in canonical earlier room")
		s.erase("early_variety_available")
		s.waysides=Waysides.plan(self,stage,s)
		MineSecretRoom.install(self,stage,s)
		TimedIceRoom.install(self,stage,s)
		if stage==2: _vary_outer_ice_rooms(s,rng,initial_rng_state)

	for stage:int in [0,3]: EntryRoutes.install(self,stage,_stages[stage])

# Reuse the settled 0.4.6 layout and its own RNG state. A special middle room,
# boss, locked prize or time trial always wins over an alternate layout.
func _vary_outer_ice_rooms(base:Dictionary,rng:RandomNumberGenerator,initial_state:int)->void:
	var choices:=IceRoomWings.replacements(run_seed,base.chunks)
	if choices.is_empty(): return
	var old_shard:=LateRoomVariants.ICICLE.layout_for(self)
	rng.state=initial_state
	var candidate:=_make_ice_stage(rng,LateRoomVariants.selected(base.chunks),choices)
	_stages[2]=candidate
	_decorate_stage(2,candidate)
	candidate.waysides=Waysides.plan(self,2,candidate)
	TimedIceRoom.install(self,2,candidate)
	if not LateRoomVariants.compatible(base,candidate) or old_shard!=LateRoomVariants.ICICLE.layout_for(self):
		_stages[2]=base
		return
	for key in ["ice_bridge","ice_slide","fork","timed_room"]:
		if base.get(key,{})!=candidate.get(key,{}):
			_stages[2]=base
			return

func _decorate_stage(stage:int,s:Dictionary,expected_loot:Array[Dictionary]=[],capture_raw:bool=false)->void:
	s.loot=LootProps.plan(self,stage,s)
	if not expected_loot.is_empty(): s.loot=BridgeKeySite.fit_loot(self,stage,s,expected_loot)
	if capture_raw: s.bridge_raw=s.loot.duplicate(true)
	if stage==2: IceBridge.install(self,s)
	if stage==3: CaravanLoft.install(self,s)
	RoomLandmarks.install(self,stage,s)
	SecretCache.install(self,stage,s)
	IceSlide.install(self,stage,s)
	SwingPlatform.install(self,stage,s)
	CrumbleSlope.install_with_fallback(self,stage,s)
	PlainsPoi.install(self,stage,s)
	PathFork.install(self,stage,s)

# Check only a formerly arrival-side gap. Regenerate the exact original
# stage before comparing reward IDs/potions and optional encounter types.
# The alternative legal slots are bounded (at most two additional drafts).
func _bridge_candidate(stage:int,slot:int,expected_loot:Array[Dictionary]=[],capture_raw:bool=false)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([run_seed,stage,"badgame-map-v3"])
	var candidate:=_make_stage(stage,rng,false,slot)
	_stages[stage]=candidate
	_decorate_stage(stage,candidate,expected_loot,capture_raw)
	if stage==0: candidate.bridge_flag=Waysides.Flag.layout_for(self)
	return candidate

func _compatible_bridge(stage:int,preferred:Dictionary)->Dictionary:
	if stage==0: preferred.bridge_flag=Waysides.Flag.layout_for(self)
	var original:=_bridge_candidate(stage,0,[],true)
	if BridgeKeySite.same_budget(original,preferred): return preferred
	for alternative:int in range(1,4):
		if preferred.chunks[alternative].id in ["short_gap","wood_cabin"]: continue
		var candidate:=_bridge_candidate(stage,alternative)
		if BridgeKeySite.same_budget(original,candidate): return candidate
	# A formerly occupied join may change whether an ordinary crate/barrel
	# finds a site. Restore the canonical raw loot plan BEFORE the cache/
	# branch dressing so all sticky IDs/potions and their consumers agree.
	for alternative:int in range(1,4):
		if preferred.chunks[alternative].id=="wood_cabin": continue
		var candidate:=_bridge_candidate(stage,alternative,original.bridge_raw)
		if BridgeKeySite.same_budget(original,candidate): return candidate
	# Keep all original gameplay content in the rare case where every
	# alternative's ordinary placement fails: translate the actual source
	# room geometries including their existing loot and encounters.
	return BridgeKeySite.relocate_original(self,stage,original)

func extend_route(s:Dictionary,index:int,x:float)->float:
	var path:=Crossing.new()
	path.configure(index,x,posmod(hash([run_seed,index,"hinge"]),2)==1)
	s.crossing=path
	if index==0:
		for i in 4:
			s.enemies.append([[2,0,1,2][i],path.left+32+i*58,Crossing.FLOOR+Crossing.DEPTH,0.0,0.0,true])
	return path.left+path.span()+72.0 if index!=2 else path.left+path.span()

func crossing(index:int)->RefCounted:
	return _stages[index].crossing

func _make_stage(stage: int, rng: RandomNumberGenerator, vary_rooms:=true,bridge_slot_override:=-1) -> Dictionary:
	var s := _empty_stage()
	var catalog: Array = PLAINS if stage == 0 else CAVES
	var order := _room_order(catalog.size(),rng)
	var x := Forest.ROOMS_FROM if stage==0 else Cave.ROOMS_FROM
	# Quiet arrival. The first neutral remains on the ground, outside aggro range.
	_add_prop(s,"camp" if stage == 0 else "cave_arch",113,FLOOR)
	_add_prop(s,"campfire" if stage == 0 else "lantern",217,FLOOR)
	s.enemies.append([SPECIES[stage][0],370.0,FLOOR,0.0,0.0])
	if stage==0: Forest.add_layout(s)
	var variant:=OptionalRoutes.slot(run_seed,stage)
	var extra:=ExtraRoutes.choice(run_seed,stage,variant)
	# Each event occurs once per run. The bridge follows actual rooms so its key can be found before it.
	var first_slot:=3*posmod(hash([run_seed,stage,"rest-site"]),2)
	var cabin_slot:=first_slot if posmod(hash([run_seed,"rest-kind"]),2)==stage else -1
	var gap_slot:=-1
	var source_slots:=range(4)
	var ordinary_species:Array[int]=[]
	if posmod(hash([run_seed,"parkour-biome-v1"]),2)==stage:
		var old_gap:=3-first_slot if cabin_slot>=0 else first_slot
		# Keep the already-valid last-slot gap. Only move an arrival gap,
		# shifting the same real rooms, not dropping one of the protected
		# galleries or introducing an omitted template.
		gap_slot=old_gap if old_gap>0 else (bridge_slot_override if bridge_slot_override>=0 else BridgeKeySite.slot(run_seed,stage,cabin_slot))
		s.gap_was_first=old_gap==0
		source_slots.remove_at(old_gap)
		source_slots.insert(gap_slot,old_gap)
		for old_slot in range(4):
			if old_slot==old_gap or old_slot==cabin_slot: continue
			for i in range(2): ordinary_species.append(SPECIES[stage][1+2*old_slot+i])
	# Draw the identical per-slot RNG stream in the original order; retain
	# each old room's own mirror while preserving all physical room origins.
	var mirrors:Array[bool]=[]
	var spacing:Array[int]=[]
	for k in range(4):
		mirrors.append(rng.randi_range(0,1)!=0)
		spacing.append(rng.randi_range(110,180) if stage==0 else rng.randi_range(20,66))
	for k in range(4):
		var source_slot:int=source_slots[k]
		var room: Dictionary = OptionalRoutes.ROOMS[stage] if source_slot==variant else catalog[order[source_slot]]
		if source_slot==extra.x: room=ExtraRoutes.ROOMS[stage][extra.y]
		var mirror:bool=mirrors[source_slot]
		if k==cabin_slot or k==gap_slot:
			var cabin:=k==cabin_slot
			s.skipped_spawns=int(s.get("skipped_spawns",0))+room.foe.size()
			s.chunks.append({"id":"wood_cabin" if cabin else "short_gap","origin":x,"mirrored":false})
			if cabin:
				s.cabin=x+330
				_add_light(s,x+330,FLOOR-80,136,Color("#ffc272"))
			else:
				var gap:=preload("res://game/short_keyed_gap.gd").new()
				gap.configure(0,x)
				gap.mine_floor=stage==1
				s.short_gap=gap
		else:
			var alternate:=EarlyRoomVariety.choose(run_seed,stage,source_slot,room)
			if alternate.id!=room.id:
				s.early_variety_available=true
				if vary_rooms: room=alternate
			var start_index:int=s.enemies.size()
			_emit(s,room,x,mirror,stage)
			if gap_slot>=0:
				for j in range(start_index,s.enemies.size()): s.enemies[j][0]=ordinary_species[j-1]
		var room_end:=x+MODULE_WIDTH
		x += MODULE_WIDTH + spacing[k]
		x=maxf(x,s.terrain.insert_after(room_end,run_seed,stage))
	# Extra optional encounters stay in seeded rooms. Nothing new can spawn
	# in the authored arrival/ravine or in the clear shaft guardian court.
	_add_early_optionals(s,stage)
	x=extend_route(s,stage,x)
	# The shaft has a clear fighting floor before the guardian's portal.
	# Keep the plains, previous seeded rooms and ordinary enemies unchanged.
	if stage==1:
		var boss_x := x+175.0
		s.enemies.append([CAVE_BOSS_SPECIES,boss_x,FLOOR,0.0,0.0])
		_add_prop(s,"crystal",boss_x-124.0,FLOOR)
		_add_prop(s,"lantern",boss_x+121.0,FLOOR)
	s.gate_x = x+(390.0 if stage==1 else 34.0)
	s.width = s.gate_x+120.0
	if stage == 0:
		_add_prop(s,"crates",x-156.0,FLOOR)
	else:
		_add_prop(s,"crystal",x-151.0,FLOOR)
	_add_prop(s,"lantern",s.gate_x-73.0,FLOOR)
	_add_prop(s,"lantern",s.gate_x+73.0,FLOOR)
	if stage==1: Cave.add_layout(s)
	return s

func _open_ground(s: Dictionary, room_order:Array, pad:float, spread:float) -> float:
	for room_index: int in room_order:
		if s.chunks[room_index].id in ["wood_cabin","short_gap"]: continue
		var origin: float = s.chunks[room_index].origin
		# Favor the center and thirds, sampling the full room between its ornaments.
		var offsets: Array[float]=[315.0,155.0,480.0,236.0,405.0,95.0,565.0,355.0,255.0,445.0,128.0,515.0,195.0]
		# Two-body rooms can fill up on the surface; the clear joins between
		# plains rooms are a deterministic fallback for the smaller newcomers.
		if pad<40.0:
			if room_index>0: offsets.append(-49.0)
			if room_index<s.chunks.size()-1: offsets.append(715.0)
		for offset in offsets:
			var x:=origin+offset
			var body:=Rect2(x-pad,FLOOR-63.0,pad*2.0,63.0)
			var blocked:=false
			for r:Rect2 in s.rocks+s.scaffolds:
				if r.intersects(body): blocked=true;break
			if blocked: continue
			for f: Array in s.enemies:
				if absf(x-f[1])<spread and absf(FLOOR-f[2])<66.0: blocked=true;break
			if not blocked: return x
	return -1.0

func _add_early_optionals(s: Dictionary, stage:int) -> void:
	var elite_x:=_open_ground(s,[1,2,0,3],79.0,170.0)
	var elite:Array=[]
	if elite_x>0.0:
		elite=[EARLY_MINIBOSSES[stage],elite_x,FLOOR,0.0,0.0]
		s.enemies.append(elite)
	for i in range(2):
		var x:=_open_ground(s,[0,2,1,3] if i==0 else [3,1,2,0],32.0,108.0)
		if x>0.0: s.enemies.append([EARLY_EXTRA_SPECIES[stage][i],x,FLOOR,0.0,0.0,true])
	# Preserve the original encounter list prefix for progression/fixture compatibility.
	if not elite.is_empty():
		s.enemies.erase(elite)
		s.enemies.append(elite)

func _empty_stage() -> Dictionary:
	return {"terrain":Rolling.new(),"rocks":[], "scaffolds":[], "ladders":[], "enemies":[], "props":[],
			"chunks":[], "lights":_light_list(), "width":0.0, "gate_x":0.0}

func _room_order(count: int, rng: RandomNumberGenerator) -> Array:
	var order := range(count)
	# Local RNG; Array.shuffle() would depend on unrelated global random draws.
	for i in range(order.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var prev: int = order[i]
		order[i] = order[j]
		order[j] = prev
	return order

func _make_ice_stage(rng: RandomNumberGenerator,vary:bool=true,outer:Dictionary={}) -> Dictionary:
	var s := _empty_stage()
	# Same traversal stats as the other biomes: the floor is icy, not slippery.
	s.rocks.append(Rect2(268,FLOOR-38.0,100,38))
	_add_prop(s,"ice_arch",144,FLOOR)
	_add_prop(s,"lantern",95,FLOOR)
	_add_prop(s,"ice_crystal",323,FLOOR-38.0)
	var x := Ice.ROOMS_FROM
	var extra:=ExtraRoutes.ice_choice(run_seed)
	for k in _room_order(ICE_ROOMS.size(),rng):
		var mirrored := rng.randi_range(0,1) != 0
		var room:Dictionary=ExtraRoutes.ROOMS[2][extra.y] if k==extra.x else ICE_ROOMS[k]
		if outer.has(room.id): room=outer[room.id]
		elif vary: room=LateRoomVariants.choose(run_seed,2,k,room,s.chunks)
		_emit(s,room,x,mirrored,2)
		var room_end:=x+MODULE_WIDTH
		x += MODULE_WIDTH + rng.randi_range(46,102)
		x=maxf(x,s.terrain.insert_after(room_end,run_seed,2))
	# The apparent ice lane breaks under the hero and drops into a sealed court.
	x=extend_route(s,2,x)
	var path:Crossing=s.crossing
	var floor_y:=FLOOR+path.depth()
	var boss_x:=path.left+path.span()*.66
	s.enemies.append([ICE_BOSS_SPECIES,boss_x,floor_y,path.left+65,path.left+path.span()-65])
	_add_prop(s,"ice_formation",path.left+100,floor_y)
	_add_prop(s,"ice_arch",boss_x,floor_y)
	_add_prop(s,"ice_crystal",boss_x-180.0,floor_y)
	_add_prop(s,"ice_crystal",boss_x+115.0,floor_y)
	s.gate_x=path.left+path.span()-92.0
	s.width=x+80.0
	Ice.add_layout(s)
	_add_prop(s,"lantern",Ice.PILOT_LANTERN.x,Ice.PILOT_LANTERN.y)
	return s

# Only the third room uses this seeded catalog. The first two are the
# aqueduct and the camp; the boss ring remains flat and unobstructed.
const NIGHT_ROOMS := [
	{"id":"watchfire", "rock":[[230,72,35]], "deck":[[390,152,69]], "rung":[[417,0,69]],
	"foe":[[115,-1],[468,0]], "prop":[["tower",97,0],["campfire",321,0],["crates",506,69]]},
	{"id":"fallen_gate", "rock":[[58,77,43],[502,63,38]], "deck":[], "rung":[],
	"foe":[[226,-1],[457,-1]], "prop":[["night_ruin",172,0],["night_ruin",406,0],["lantern",337,0]]},
	{"id":"ash_bridge", "rock":[[57,68,31]], "deck":[[188,275,68]],
	"rung":[[220,0,68],[433,0,68]], "foe":[[316,0],[558,-1]],
	"prop":[["lantern",276,68],["night_ruin",369,0],["campfire",515,0]]},
	{"id":"last_caravan", "rock":[[513,73,53]], "deck":[], "rung":[],
	"foe":[[187,-1],[392,-1]], "prop":[["camp",108,0],["crates",323,0],["campfire",445,0]]}
]

func _make_night_stage(rng: RandomNumberGenerator,vary:bool=true) -> Dictionary:
	var s := _empty_stage()
	_add_prop(s,"campfire",158,FLOOR)
	var order := _room_order(NIGHT_ROOMS.size(),rng)
	var x := 390.0
	for k in range(3):
		var variant:=rng.randi_range(0,1)!=0
		if k<2: NightRoute.add_room(s,k,variant)
		else:
			var room:Dictionary=NIGHT_ROOMS[order[k]]
			var extra:=ExtraRoutes.night_choice(run_seed,room.id)
			if extra>=0: room=ExtraRoutes.ROOMS[3][extra]
			_emit(s,LateRoomVariants.choose(run_seed,3,k,room,s.chunks) if vary else room,x,variant,3)
		var room_end:=x+MODULE_WIDTH
		x += MODULE_WIDTH + rng.randi_range(90,145)
		if k>0: x=maxf(x,s.terrain.insert_after(room_end,run_seed,3))
	x=extend_route(s,3,x)
	var boss_x := x+345.0
	s.enemies.append([NIGHT_BOSS_SPECIES,boss_x,FLOOR,0.0,0.0])
	_add_prop(s,"lantern",x+100,FLOOR)
	_add_prop(s,"night_ruin",boss_x-145,FLOOR)
	_add_prop(s,"campfire",boss_x+245,FLOOR)
	s.gate_x=boss_x+480.0
	s.width=s.gate_x+120.0
	return s

func _at(origin: float, coord: float, mirrored: bool) -> float:
	return origin + (MODULE_WIDTH-coord if mirrored else coord)

func _left(origin: float, left: float, span: float, mirrored: bool) -> float:
	return _at(origin,left+span if mirrored else left,mirrored)

func _emit(s: Dictionary, room: Dictionary, x: float, mirror: bool, stage: int) -> void:
	s.chunks.append({"id":room.id,"origin":x,"mirrored":mirror})
	for r in room.rock:
		s.rocks.append(Rect2(_left(x,r[0],r[1],mirror),FLOOR-r[2],r[1],r[2]))
	var decks: Array[Rect2] = []
	for d in room.deck:
		var rect := Rect2(_left(x,d[0],d[1],mirror),FLOOR-d[2],d[1],15)
		s.scaffolds.append(rect)
		decks.append(rect)
	var rungs: Array[Rect2] = []
	for l in room.rung:
		var rect := Rect2(_at(x,l[0],mirror)-22.0,FLOOR-l[2],44,l[2]-l[1])
		rungs.append(rect)
		s.ladders.append(rect)
	for deck in decks:
		_support_deck(s,deck,decks,rungs,stage)
	for f in room.foe:
		var species: int = SPECIES[stage][s.enemies.size()+int(s.get("skipped_spawns",0))]
		var fx := _at(x,f[0],mirror)
		if f[1] < 0:
			s.enemies.append([species,fx,FLOOR,0.0,0.0])
		else:
			var deck: Rect2 = decks[f[1]]
			s.enemies.append([species,fx,deck.position.y,deck.position.x+20.0,deck.end.x-20.0])
	for p in room.prop:
		_add_prop(s,p[0],_at(x,p[1],mirror),FLOOR-p[2])
	if not rungs.is_empty():
		_add_waypoint_light(s,rungs,x)

# Props are rendered before the colliders. Each post meets the underside of
# a deck, and its foot sits on the first deck, rock or ground below it.
func _support_deck(s: Dictionary, deck: Rect2, decks: Array[Rect2], rungs: Array[Rect2], stage: int) -> void:
	var ratios := [0.17,0.50,0.83] if deck.size.x >= 294.0 else [0.17,0.83]
	var posts: Array[float] = []
	var top := deck.position.y+7.0
	for ratio in ratios:
		var wanted := deck.position.x+deck.size.x*float(ratio)
		var site := _post_site(s,deck,decks,rungs,posts,wanted,top)
		if site.y == INF: continue
		posts.append(site.x)
		s.props.append({"sprite":"prop_ice_support" if stage == 2 else "prop_timber_support",
				"x":site.x,"y":site.y,"w":30.0,"h":site.y-top})

func _post_site(s: Dictionary, deck: Rect2, decks: Array[Rect2], rungs: Array[Rect2], others: Array[float], wanted: float, top: float) -> Vector2:
	var fallback := Vector2(0,INF)
	for shift in [0.0,-14.0,14.0,-28.0,28.0,-42.0,42.0,-56.0,56.0]:
		var x := wanted+float(shift)
		if x < deck.position.x+17.0 or x > deck.end.x-17.0: continue
		var overlaps := false
		for placed in others:
			if absf(placed-x) < 38.0: overlaps = true; break
		if overlaps: continue
		var base := FLOOR
		for support in decks:
			if support.position.y <= top: continue
			if x >= support.position.x+12.0 and x <= support.end.x-12.0:
				base = minf(base,support.position.y)
		for rock in s.rocks:
			if rock.position.y <= top: continue
			if x >= rock.position.x+12.0 and x <= rock.end.x-12.0:
				base = minf(base,rock.position.y)
		if base-top < 27.0: continue
		if fallback.y == INF: fallback = Vector2(x,base)
		var hides_rung := false
		for rung in rungs:
			if absf(x-rung.get_center().x) < 30.0 and top < rung.end.y and base > rung.position.y:
				hides_rung = true; break
		if not hides_rung: return Vector2(x,base)
	# If the ladder needs the whole span, its rendering still covers the post.
	return fallback

func _add_waypoint_light(s: Dictionary, rungs: Array[Rect2], origin: float) -> void:
	for rung in rungs:
		if not is_equal_approx(rung.end.y,FLOOR): continue
		var x := rung.get_center().x
		for offset in [-47.0,47.0,-78.0,78.0]:
			var center := x+float(offset)
			if center < origin+18.0 or center > origin+MODULE_WIDTH-18.0: continue
			var path := Rect2(center-19.0,FLOOR-49.0,38.0,48.0)
			var clear := true
			for r in s.rocks:
				if path.intersects(r): clear = false; break
			if not clear: continue
			for prop in s.props:
				if prop.sprite.ends_with("_support"): continue
				var bounds := Rect2(prop.x-prop.w/2.0,prop.y-prop.h,prop.w,prop.h)
				if path.intersects(bounds): clear = false; break
			if not clear: continue
			_add_prop(s,"lantern",center,FLOOR)
			return
		# Try another ground ladder if this one is too close to rock/dressing.

func _light_list() -> Array[Dictionary]:
	return []

func _add_light(s: Dictionary, x: float, y: float, radius: float, color: Color) -> void:
	s.lights.append({"x":x,"y":y,"radius":radius,"color":color})

static func prop_size(kind:String) -> Vector2:
	if PROP_SIZE.has(kind): return PROP_SIZE[kind]
	return ExtraRoutes.prop_size(kind)

func _add_prop(s: Dictionary, kind: String, x: float, y: float) -> void:
	var size: Vector2 = prop_size(kind)
	assert(size.x>0.0 and size.y>0.0,"Unknown decoration: "+kind)
	s.props.append({"sprite":"prop_"+kind,"x":x,"y":y,"w":size.x,"h":size.y})
	match kind:
		"lantern": _add_light(s,x+1.0,y-16.0,118.0,Color("#ffc78b"))
		"campfire": _add_light(s,x,y-18.0,173.0,Color("#ffb066"))
		"ice_crystal": _add_light(s,x+4.0,y-42.0,132.0,Color("#80d9ff"))

static func region_layout(stage: int) -> GDScript:
	return REGION_LAYOUTS[stage] if stage>=0 and stage<REGION_LAYOUTS.size() else null

func timed_room_layout(stage:int)->Dictionary: return _stages[stage].get("timed_room",{})

func waysides(stage:int)->Array: return _stages[stage].waysides

func secret_room_layout(stage:int)->Dictionary: return _stages[stage].get("secret_room",{})

func fork_layout(stage:int)->Dictionary: return _stages[stage].get("fork",{})

func crumble_layout(stage:int)->Dictionary: return _stages[stage].get("crumble",{}).duplicate()

func swing_layout(stage:int)->Dictionary: return _stages[stage].get("swing",{}).duplicate()

func bridge_flag_override():
	return _stages[0].get("bridge_flag_override",null) if not _stages.is_empty() else null

func short_gap(stage:int):
	return _stages[stage].get("short_gap")

func cabin(stage:int)->float:
	return _stages[stage].get("cabin",-10000.0)

func rolling(stage:int)->Rolling: return _stages[stage].terrain

func entry_variant(stage:int)->int:
	return int(_stages[stage].get("entry_variant",0))

func starter_height(stage:int,x:float)->float:
	var variant:=entry_variant(stage)
	return EntryRoutes.height(stage,variant,x) if variant else region_layout(stage).height(x)

func starter_cuts(stage:int)->Array:
	var variant:=entry_variant(stage)
	return EntryRoutes.edges(stage,variant) if variant else [Forest.SLOPE_EDGES,Cave.BREAKS,Ice.RIDGE_X,NightRoute.XS][stage]

func floor_y_at(stage: int,x: float) -> float:
	if stage==1:
		var shaft: Crossing = _stages[stage].crossing
		if shaft.descent>0 and x>=shaft.left+shaft.span(): return FLOOR+shaft.descent
	var gap=short_gap(stage)
	if gap and gap.inside(x): return gap.height(x)
	if _stages[stage].crossing.inside(x): return _stages[stage].crossing.height(x)
	var ground:=rolling(stage)
	if x>=ground.sections[0].start: return ground.height(x)
	var region:=region_layout(stage)
	return starter_height(stage,x) if region else FLOOR

func terrain_segment_limit(stage: int, a: Vector2, b: Vector2) -> float:
	var region:=region_layout(stage)
	var gap=short_gap(stage)
	var limit:float=_stages[stage].crossing.limit(a,b)
	if gap: limit=minf(limit,gap.limit(a,b))
	limit=minf(limit,rolling(stage).limit(a,b))
	var variant:=entry_variant(stage)
	if variant: return minf(limit,EntryRoutes.segment_limit(stage,variant,a,b))
	return minf(limit,region.segment_limit(a,b) if region else 1.0)
func width(stage: int) -> float: return _stages[stage].width + _stages[stage].crossing.widening
func gate_x(stage: int) -> float: return _stages[stage].gate_x
func rocks(stage: int) -> Array: return _stages[stage].rocks
func scaffolds(stage: int) -> Array: return _stages[stage].scaffolds
func ice_slide_layout(stage:int) -> Dictionary: return _stages[stage].get("ice_slide",{}).duplicate()
func ice_bridge_layout(stage: int) -> Dictionary: return _stages[stage].get("ice_bridge",{}).duplicate()
func ladders(stage: int) -> Array: return _stages[stage].ladders
func enemies(stage: int) -> Array: return _stages[stage].enemies
func loot_props(stage:int) -> Array[Dictionary]: return _stages[stage].loot
func props(stage: int) -> Array: return _stages[stage].props
func chunks(stage: int) -> Array: return _stages[stage].chunks
func lights(stage: int) -> Array[Dictionary]: return _stages[stage].lights

const LADDER_SIDE := 27.0
const LADDER_ABOVE := 5.0
const LADDER_BELOW := 8.0

func ladder_for(stage: int, pos: Vector2, axis: float = 0.0):
	for r in ladders(stage):
		var center: float = r.get_center().x
		if absf(pos.x-center) <= LADDER_SIDE and pos.y >= r.position.y-LADDER_ABOVE and pos.y <= r.end.y+LADDER_BELOW:
			if axis < 0 and pos.y <= r.position.y+0.02: continue
			if axis > 0 and pos.y >= r.end.y-0.02: continue
			return r
	return null
