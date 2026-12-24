extends RefCounted
## Room-local X and height above the ground. The two regular encounters
## live on real catwalks; the ordinary lower lane is continuous in both
## directions. The belfry and crypt are silhouettes, not gates or platforms.
const BELFRY := {"id":"ruined_belfry",
	"rock":[],"deck":[[82,165,76],[186,286,154],[410,170,77]],
	"rung":[[118,0,76],[223,76,154],[443,77,154],[535,0,77]],
	"foe":[[288,1],[497,2]],
	"prop":[["route_night_belfry",328,0],["route_night_brazier",73,0],
		["route_night_brazier",607,0],["lantern",346,154]]}

const CRYPT := {"id":"crypt_terraces",
	"rock":[],"deck":[[98,180,69],[328,237,102]],"rung":[[138,0,69],[518,0,102]],
	"foe":[[207,0],[454,1]],
	"prop":[["route_night_crypt",443,0],["route_night_crypt_tree",247,0],
		["route_night_crypt_banner",185,69],["lantern",535,102]]}

const ROOMS := [BELFRY,CRYPT]
const PROP_SIZE := {
	"route_night_belfry":Vector2(174,231.1),
	"route_night_castle":Vector2(244,244.0*285.0/317.0),
	"route_night_idol":Vector2(100,100.0*324.0/208.0),
	"route_night_siege_cart":Vector2(165,165.0*222.0/314.0),
	"route_night_brazier":Vector2(53,54.1),
	"route_night_crypt":Vector2(156,171.2),
	"route_night_crypt_tree":Vector2(116,124.4),
	"route_night_crypt_banner":Vector2(44,50.7),
}
