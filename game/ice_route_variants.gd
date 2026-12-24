extends RefCounted
## Alternatives for frozen_fault / glacial_bridge, using only existing
## decks and rails. Keep the lower floor continuous under every approach.
const SIGNAL_TOWER := {"id":"route_ice_signal_tower",
	"rock":[],"deck":[[108,216,81],[245,300,166]],
	"rung":[[146,0,81],[282,81,166],[512,0,166]],
	"foe":[[434,1],[564,-1]],
	"prop":[["route_ice_watchtower",406,0],["route_ice_sled",78,0],
		["route_ice_crystals",592,0],["lantern",202,81],["lantern",465,166]]}

const FROZEN_ARCHIVE := {"id":"route_ice_frozen_archive",
	"rock":[],"deck":[[110,174,108],[328,229,172]],
	"rung":[[142,0,108],[524,0,172]],
	"foe":[[414,1],[92,-1]],
	"prop":[["route_ice_archive_gate",445,0],["route_ice_sled",211,0],
		["route_ice_crystals",588,0],["lantern",181,108],["lantern",386,172]]}

const ROOMS := [SIGNAL_TOWER,FROZEN_ARCHIVE]
const PROP_SIZE := {
	"route_ice_watchtower":Vector2(324.0,393.77),
	"route_ice_ruined_arch":Vector2(216.0,216.0*183.0/318.0),
	"route_ice_shards":Vector2(76.0,76.0*137.0/319.0),
	"route_ice_archive_gate":Vector2(269.0,210.27),
	"route_ice_sled":Vector2(106.0,55.22),
	"route_ice_crystals":Vector2(62.0,53.69),
}
