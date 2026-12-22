extends RefCounted
## Shaft guardian. Same movement rules as the existing ground foes; he tells
## a short melee strike with his blade, and recovers more quickly below 45%.
const SPEC := {"name":"Сикер","sprite":"hunter","source":"Mine Guardian",
	"hp":850.0,"mana":0.0,"damage_min":24.0,"damage_max":29.0,"xp":75,"gold":60,
	"speed":112.0,"range":101.0,"h":105.0,"hover":0.0,"style":"seeker_boss","windup":.74,"recovery":1.52}
const FURY_HP:=.45
const FURY_WINDUP:=.62
const FURY_REST:=1.00
const SWING_ART:=.31
const TELL:=Color("#f08e6b")
const ENRAGED:=Color("#ff6857")

static func enraged(e:Dictionary)->bool:
	return float(e.hp)<=float(e.max_hp)*FURY_HP
