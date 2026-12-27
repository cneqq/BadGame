extends RefCounted
## Local progress, independent of the current run and the control-layout file.
const PROFILE := "user://badgame_heroes.cfg"
var save_path := PROFILE
var archer_unlocked := false
var butcher_unlocked := false
var shieldbearer_unlocked := false

static func _flag(cfg: ConfigFile, key: String) -> bool:
	var value: Variant=cfg.get_value("heroes",key,false)
	return value is bool and value

func load_saved() -> void:
	var cfg:=ConfigFile.new()
	var valid:=cfg.load(save_path)==OK
	archer_unlocked=valid and _flag(cfg,"frost_archer")
	butcher_unlocked=valid and _flag(cfg,"butcher")
	shieldbearer_unlocked=valid and _flag(cfg,"shieldbearer")

func available(i: int) -> bool:
	match i:
		0: return shieldbearer_unlocked
		4: return true
		1: return archer_unlocked
		2: return butcher_unlocked
		3: return shieldbearer_unlocked
		_: return false

func _persist() -> bool:
	# A v1 Drow-only profile migrates without wiping the original flag.
	var cfg:=ConfigFile.new()
	var err:=cfg.load(save_path)
	if err!=OK and err!=ERR_FILE_NOT_FOUND: return false
	cfg.set_value("profile","version",3)
	cfg.set_value("heroes","frost_archer",archer_unlocked or _flag(cfg,"frost_archer"))
	cfg.set_value("heroes","butcher",butcher_unlocked or _flag(cfg,"butcher"))
	cfg.set_value("heroes","shieldbearer",shieldbearer_unlocked or _flag(cfg,"shieldbearer"))
	var temp:=save_path+".tmp"
	if cfg.save(temp)!=OK: return false
	var result:=DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(save_path))
	if result!=OK: DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	return result==OK

func record_mine_victory(run) -> bool:
	if run.stage!=1 or not run.mine_boss_defeated: return false
	shieldbearer_unlocked=true
	return _persist()

func record_ice_victory(run) -> bool:
	if run.stage!=2 or not run.boss_defeated: return false
	archer_unlocked=true
	return _persist()

func record_night_victory(run) -> bool:
	if run.stage!=3 or not run.final_boss_defeated: return false
	butcher_unlocked=true
	return _persist()
