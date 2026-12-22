extends RefCounted
# Presentation preferences are separate from drag positions and never change hitboxes.
const PROFILE := "user://badgame_appearance.cfg"
const PRESET_NAMES := ["Лёгкие","Контрастные","Контурные"]
const PRESET_HINTS := ["Полупрозрачные","Плотный фон","Яркая обводка"]
var save_path := PROFILE
var control_preset := 0
var muted := false
var volume := .70

func load_saved() -> void:
	var cfg := ConfigFile.new()
	var stored: Variant = cfg.get_value("controls","appearance",0) if cfg.load(save_path)==OK else 0
	control_preset = int(stored) if stored is int and stored>=0 and stored<PRESET_NAMES.size() else 0
	var mute_flag: Variant = cfg.get_value("audio","muted",false)
	var gain: Variant = cfg.get_value("audio","volume",.70)
	muted = mute_flag is bool and mute_flag
	volume = clampf(float(gain),0.0,1.0) if (gain is float or gain is int) and is_finite(float(gain)) else .70

func select_preset(index: int) -> bool:
	if index<0 or index>=PRESET_NAMES.size(): return false
	control_preset = index
	return save()

func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("controls","appearance",control_preset)
	cfg.set_value("audio","muted",muted)
	cfg.set_value("audio","volume",volume)
	var temp := save_path+".tmp"
	if cfg.save(temp)!=OK: return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(save_path))
	if result!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	return true

static func button_palette(index: int, accent: Color, pressed: bool) -> Array:
	if index==1:
		return [Color("#48617a") if pressed else Color("#132434"),accent if pressed else Color("#9db2c5"),2,12]
	if index==2:
		return [Color(accent,.24) if pressed else Color(.025,.055,.086,.36),accent,2,18]
	return [Color(.24,.38,.50,.92) if pressed else Color(.05,.095,.15,.68),Color(accent,.94 if pressed else .53),1,15]
