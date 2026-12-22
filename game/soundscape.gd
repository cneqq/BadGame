extends Node
## Original offline sound bank. Arena owns actual game events and preferences.
## All sounds are short one-shots except the single stage bed. Master volume
## 0.0..1.0; neither mute nor changing an overlay replays a queued effect.
const BANK := {
	"step": preload("res://assets/audio/step.wav"),
	"rung": preload("res://assets/audio/rung.wav"),
	"drop": preload("res://assets/audio/drop.wav"),
	"drink": preload("res://assets/audio/drink.wav"),
	"coin": preload("res://assets/audio/coin.wav"),
	"level_up": preload("res://assets/audio/level_up.wav"),
	"fury": preload("res://assets/audio/fury.wav"),
	"night_chain": preload("res://assets/audio/night_chain.wav"),
	"night_mist": preload("res://assets/audio/night_mist.wav"),
	"night_slam": preload("res://assets/audio/night_slam.wav"),
	"tap": preload("res://assets/audio/tap.wav"),
	"purchase": preload("res://assets/audio/purchase.wav"),
	"swing": preload("res://assets/audio/swing.wav"),
	"arrow": preload("res://assets/audio/arrow.wav"),
	"hit": preload("res://assets/audio/hit.wav"),
	"hurt": preload("res://assets/audio/hurt.wav"),
	"mark": preload("res://assets/audio/mark.wav"),
	"frost": preload("res://assets/audio/frost.wav"),
	"jump": preload("res://assets/audio/jump.wav"),
	"land": preload("res://assets/audio/land.wav"),
	"victory": preload("res://assets/audio/victory.wav"),
	"defeat": preload("res://assets/audio/defeat.wav"),
}
const STAGES := [
	preload("res://assets/audio/bed_plain.ogg"),
	preload("res://assets/audio/bed_cave.ogg"),
	preload("res://assets/audio/bed_ice.ogg"),
	preload("res://assets/audio/bed_night.ogg"),
]
const VOICES := 4
# A volley hitting several foes or a menu double-tap shouldn't multiply loudness.
const GAP_MS := {"step":148, "rung":155, "drop":130, "drink":145, "coin":150, "level_up":470, "fury":165, "night_chain":260, "night_mist":330, "night_slam":300,
	"hit":86, "hurt":120, "land":95, "tap":65, "jump":80, "frost":105,
	"arrow":65, "swing":65, "mark":115, "purchase":75, "victory":600, "defeat":600}
const PRIORITY := {"step":0, "rung":0, "drop":1, "drink":2, "coin":1, "level_up":2, "fury":2, "night_chain":2, "night_mist":2, "night_slam":2,
	"hit":0, "land":0, "tap":0, "jump":1, "swing":1, "arrow":1,
	"hurt":2, "frost":2, "mark":2, "purchase":2, "victory":3, "defeat":3}

var muted := false
var volume := .70
var bed: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var _priorities: Array[int] = []
var _times: Array[int] = []
var _last := {}
var _stage := -1
var _active := false
var _backgrounded := false

func _ready() -> void:
	bed = AudioStreamPlayer.new()
	bed.name = "Environment"
	add_child(bed)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		add_child(player)
		voices.append(player)
		_priorities.append(-1)
		_times.append(-1)
	# Dynamic loop flag is local to the ambience-only resources.
	for stream: AudioStreamOggVorbis in STAGES:
		stream.loop = true
	_update_levels()
	_sync_bed()

func set_muted(value: bool) -> void:
	if muted == value: return
	muted = value
	if muted: _silence()
	_sync_bed()

func set_volume(value: float) -> void:
	if not is_finite(value): return
	volume = clampf(value, 0.0, 1.0)
	_update_levels()
	if volume <= 0.0: _silence()
	_sync_bed()

func _update_levels() -> void:
	if bed == null: return
	# Full-volume bound: four 0.30-peak cues at -3dB, plus one
	# 0.22-peak bed at -13dB. Normal gameplay is substantially quieter.
	var db := linear_to_db(maxf(volume,.00001))
	bed.volume_db = db-13.0
	for player in voices: player.volume_db = db-3.0

func set_scene(stage: int, active: bool) -> void:
	var valid_stage := stage if stage >= 0 and stage < STAGES.size() else -1
	var audible := active and valid_stage >= 0
	if _stage == valid_stage and _active == audible: return
	_stage = valid_stage
	_active = audible
	_sync_bed()

func _sync_bed() -> void:
	if bed == null: return
	if not _active or muted or _backgrounded or volume <= 0 or _stage < 0:
		if bed.playing: bed.stop()
		return
	if bed.stream != STAGES[_stage]:
		bed.stop()
		bed.stream = STAGES[_stage]
	if not bed.playing: bed.play()

func cue(id: String) -> bool:
	if muted or _backgrounded or volume <= 0.0 or voices.is_empty() or not BANK.has(id): return false
	var now := Time.get_ticks_msec()
	if _last.has(id) and now-int(_last[id]) < int(GAP_MS[id]): return false
	var priority := int(PRIORITY[id])
	var slot := -1
	for i in voices.size():
		if not voices[i].playing:
			slot = i
			break
		# Prefer stealing the weakest, then the oldest equally important voice.
		if _priorities[i] > priority: continue
		if slot < 0 or _priorities[i] < _priorities[slot] or (_priorities[i] == _priorities[slot] and _times[i] < _times[slot]):
			slot = i
	if slot < 0: return false
	var player := voices[slot]
	player.stop()
	player.stream = BANK[id]
	player.play()
	_priorities[slot] = priority
	_times[slot] = now
	_last[id] = now
	return true

func _silence() -> void:
	if bed != null: bed.stop()
	for player in voices: player.stop()
	_last.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_backgrounded = true
		_silence()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_backgrounded = false
		_sync_bed()

func _exit_tree() -> void:
	_silence()
