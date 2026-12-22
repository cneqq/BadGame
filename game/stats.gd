extends RefCounted

# Reference combat numbers live here; movement, timing, and XP are tuned for this 2D field.
const HERO := {"hp":680.0,"mana":279.0,"damage_min":59.0,"damage_max":65.0,"hp_regen":2.65,"mana_regen":0.85}
const NEUTRALS := [
	{"name":"Ночная моль","sprite":"creature_moth","source":"Harpy Scout","hp":400.0,"mana":200.0,"damage_min":28.0,"damage_max":34.0,"xp":14,"x":475.0,"speed":85.0,"range":142.0,"h":60.0,"hover":28.0,"style":"bolt","windup":0.55,"recovery":1.15},
	{"name":"Степной баран","sprite":"creature_ram","source":"Centaur Courser","hp":350.0,"mana":0.0,"damage_min":18.0,"damage_max":20.0,"xp":22,"x":865.0,"speed":120.0,"range":128.0,"h":75.0,"hover":0.0,"style":"charge","windup":0.59,"recovery":1.32},
	{"name":"Каменный крот","sprite":"creature_mole","source":"Kobold","hp":240.0,"mana":0.0,"damage_min":15.0,"damage_max":16.0,"xp":26,"x":1260.0,"speed":77.0,"range":81.0,"h":63.0,"hover":0.0,"style":"dig","windup":0.50,"recovery":1.38},
	{"name":"Колючая птица","sprite":"creature_bird","source":"Wildwing","hp":350.0,"mana":200.0,"damage_min":18.0,"damage_max":20.0,"xp":32,"x":1660.0,"speed":112.0,"range":200.0,"h":71.0,"hover":42.0,"style":"bolt","windup":0.48,"recovery":1.07},
	{"name":"Болотная жаба","sprite":"creature_toad","source":"Ogre Frostmage","hp":600.0,"mana":400.0,"damage_min":18.0,"damage_max":20.0,"xp":50,"x":2060.0,"speed":63.0,"range":104.0,"h":98.0,"hover":0.0,"style":"slam","windup":0.82,"recovery":1.43}
]
