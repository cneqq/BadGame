extends RefCounted

# Reference combat numbers live here; movement, timing, and XP are tuned for this 2D field.
const HERO := {"hp":620.0,"mana":279.0,"damage_min":56.0,"damage_max":62.0,"hp_regen":2.65,"mana_regen":1.75,"kill_heal":0.08}
const NEUTRALS := [
	{"name":"Ночная моль","sprite":"creature_moth","source":"Harpy Scout","hp":400.0,"mana":200.0,"damage_min":28.0,"damage_max":34.0,"xp":14,"x":475.0,"speed":85.0,"range":142.0,"h":60.0,"hover":28.0,"style":"bolt","windup":0.55,"recovery":1.15},
	{"name":"Степной баран","sprite":"creature_ram","source":"Centaur Courser","hp":350.0,"mana":0.0,"damage_min":18.0,"damage_max":20.0,"xp":22,"x":865.0,"speed":120.0,"range":128.0,"h":75.0,"hover":0.0,"style":"charge","windup":0.59,"recovery":1.32},
	{"name":"Каменный крот","sprite":"creature_mole","source":"Kobold","hp":240.0,"mana":0.0,"damage_min":15.0,"damage_max":16.0,"xp":26,"x":1260.0,"speed":77.0,"range":81.0,"h":63.0,"hover":0.0,"style":"dig","windup":0.50,"recovery":1.38},
	{"name":"Колючая птица","sprite":"creature_bird","source":"Wildwing","hp":350.0,"mana":200.0,"damage_min":18.0,"damage_max":20.0,"xp":32,"x":1660.0,"speed":112.0,"range":200.0,"h":71.0,"hover":42.0,"style":"bolt","windup":0.48,"recovery":1.07},
	{"name":"Болотная жаба","sprite":"creature_toad","source":"Ogre Frostmage","hp":600.0,"mana":400.0,"damage_min":18.0,"damage_max":20.0,"xp":50,"x":2060.0,"speed":63.0,"range":104.0,"h":98.0,"hover":0.0,"style":"slam","windup":0.82,"recovery":1.43},
	{"name":"Ледяная лучница","sprite":"archer","source":"Original Boss","hp":1050.0,"mana":255.0,"damage_min":30.0,"damage_max":37.0,"xp":85,"x":0.0,"speed":132.0,"range":345.0,"h":99.0,"hover":0.0,"style":"archer_boss","windup":0.68,"recovery":1.20}
]

# Archer retains her previous PvE sustain. Hunter trades base HP for a stronger kill heal.
const ARCHER := {"hp":520.0,"mana":255.0,"damage_min":57.0,"damage_max":65.0,"hp_regen":1.85,"mana_regen":1.60,"kill_heal":0.058}
const BUTCHER := {"hp":950.0,"mana":252.0,"damage_min":71.0,"damage_max":81.0,"hp_regen":2.4,"mana_regen":1.65,"kill_heal":0.05}
const HUMAN := 4
const SHIELDBEARER := 3
const SHIELD_STATS := {"hp":690.0,"mana":250.0,"damage_min":47.0,"damage_max":53.0,"hp_regen":2.1,"mana_regen":1.7,"kill_heal":0.0}
const HEROES := [
	{"name":"Охотник","sprite":"hunter","desc":"Ближний бой. Убийство лечит на 8% макс. HP", "stats":HERO, "skills":["Азарт","Кровавая метка"],"shorts":["Азарт","Метка"],"cost":[30.0,65.0]},
	{"name":"Ледяная лучница","sprite":"archer","desc":"Лёд и прицельный выстрел с бонусом за дальность", "stats":ARCHER,"skills":["Морозная стрела","Прицельный выстрел"],"shorts":["Мороз","Прицел"],"cost":[25.0,55.0]},
	{"name":"Мясник","sprite":"butcher","desc":"Тяжёлый боец: подтягивает крюком и рубит тесаком", "stats":BUTCHER,"skills":["Цепной хук","Тяжёлый рассекатель"],"shorts":["Хук","Тесак"],"cost":[35.0,50.0]},
	{"name":"Щитоносец","sprite":"shieldbearer","desc":"Ближний бой, оглушение и защитная стойка","stats":SHIELD_STATS,"skills":["Удар щитом","Стойка"],"shorts":["Щит","Стойка"],"cost":[30.0,40.0]},
	{"name":"Человек","sprite":"human","desc":"Удерживай атаку для заряда. Меняй форму для стрельбы и призыва.","stats":{"hp":720.0,"mana":300.0,"damage_min":60.0,"damage_max":67.0,"hp_regen":2.4,"mana_regen":3.9,"kill_heal":.04},"skills":["Пинок / призыв","Смена формы"],"shorts":["Пинок","Форма"],"cost":[0.0,0.0]}
]
