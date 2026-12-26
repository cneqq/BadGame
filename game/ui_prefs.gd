extends RefCounted
# Audio preferences are separate from saved drag positions. Keep the legacy style
# value on disk for existing profiles; gameplay no longer reads it.
const PROFILE := "user://badgame_appearance.cfg"
const LEGACY_MAX_PRESET := 2
var save_path := PROFILE
var control_preset := 0
var muted := false
var debug_hitboxes := false
var ghost_enabled := false
var volume := .70
var music := .65
var shake := 1

func load_saved() -> void:
	var cfg := ConfigFile.new()
	var stored: Variant = cfg.get_value("controls","appearance",0) if cfg.load(save_path)==OK else 0
	control_preset = int(stored) if stored is int and stored>=0 and stored<=LEGACY_MAX_PRESET else 0
	debug_hitboxes = cfg.get_value("graphics","debug_hitboxes",false)==true
	ghost_enabled = cfg.get_value("game","ghost_enabled",false)==true
	var mute_flag: Variant = cfg.get_value("audio","muted",false)
	var gain: Variant = cfg.get_value("audio","volume",.70)
	muted = mute_flag is bool and mute_flag
	volume = clampf(float(gain),0.0,1.0) if (gain is float or gain is int) and is_finite(float(gain)) else .70
	var music_gain = cfg.get_value("audio","music",.65)
	music = clampf(float(music_gain),0,1) if (music_gain is float or music_gain is int) and is_finite(float(music_gain)) else .65
	var level = cfg.get_value("graphics","shake",1)
	shake = level if level is int and level in [0,1,2] else 1

func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("controls","appearance",control_preset)
	cfg.set_value("graphics","debug_hitboxes",debug_hitboxes)
	cfg.set_value("game","ghost_enabled",ghost_enabled)
	cfg.set_value("audio","muted",muted)
	cfg.set_value("audio","volume",volume)
	cfg.set_value("audio","music",music)
	cfg.set_value("graphics","shake",shake)
	var temp := save_path+".tmp"
	if cfg.save(temp)!=OK: return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(save_path))
	if result!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	return true
