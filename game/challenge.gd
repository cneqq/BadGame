extends RefCounted

enum { EASY, NORMAL, HARD }
const NAMES:=["Лёгкий","Средний","Хард"]
const NOTES:=[
	"Камни и бочки −60%  ·  Замах дольше на 30%  ·  Ранние подсказки  ·  3 предмета",
	"Стандартные параметры героев и врагов  ·  2 предмета",
	"Враги атакуют на 20% быстрее  ·  Урон +10%  ·  Точный прицел  ·  Бег −15%  ·  HP −20%  ·  Золото −25%  ·  Прыжок 1,1 с"
]
const LEGACY_FILE:="user://challenge.cfg"
var file:="user://challenge_campaign5.cfg"
var data:=ConfigFile.new()
var selected:=NORMAL
var saved:=true

func load_data()->void:
	if data.load(file)==OK:
		selected=clampi(int(data.get_value("game","mode",NORMAL)),EASY,HARD)
	elif file=="user://challenge_campaign5.cfg":
		# Preserve the previous selected difficulty, but not legacy times:
		# older versions have both four-chapter and swamp wins in one file.
		var old:=ConfigFile.new()
		if old.load(LEGACY_FILE)==OK:
			selected=clampi(int(old.get_value("game","mode",NORMAL)),EASY,HARD)

func choose(mode:int)->void:
	selected=mode
	data.set_value("game","mode",mode)
	saved=data.save(file)==OK

func get_stat(key:String,mode:int)->float:
	return float(data.get_value(str(mode),key,0))

func record(r)->void:
	var mode:int=r.difficulty
	var section:=str(mode)
	var best:=get_stat("time",mode)
	if r.state=="won" and r.swamp!=null and r.swamp.done and r.hp>0.0 and r.mine_boss_defeated and r.boss_defeated and r.final_boss_defeated and (best<=0 or r.elapsed<best):
		data.set_value(section,"time",r.elapsed)
	data.set_value(section,"kills",maxi(int(get_stat("kills",mode)),r.run_kills))
	data.set_value(section,"worth",maxi(int(get_stat("worth",mode)),r.shop.net_worth()))
	var low:=get_stat("low",mode)
	if low<=0 or r.low_hp<low: data.set_value(section,"low",r.low_hp)
	saved=data.save(file)==OK
