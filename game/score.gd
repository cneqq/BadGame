extends Node
## Two voices for location/boss crossfades. The trial pulse follows game time.
const TRACKS := [
	preload("res://assets/audio/score_plain.ogg"),
	preload("res://assets/audio/score_mine.ogg"),
	preload("res://assets/audio/score_ice.ogg"),
	preload("res://assets/audio/score_night.ogg"),
	preload("res://assets/audio/score_boss.ogg")
]
const BOSS := 4
var players: Array[AudioStreamPlayer] = []
var pulse := AudioStreamPlayer.new()
var selected := -1
var music := .65
var blend := [0.0,0.0]
var next_beat := -1.0
var boss_until := -1.0

func _ready() -> void:
	for track: AudioStreamOggVorbis in TRACKS: track.loop = true
	for i in 2:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	pulse.stream = preload("res://assets/audio/land.wav")
	add_child(pulse)

func pause() -> void:
	for player in players: player.stream_paused = true
	pulse.stop()

func reset() -> void:
	for player in players: player.stop()
	pulse.stop()
	blend = [0.0,0.0]
	selected = -1
	boss_until = -1.0
	next_beat = -1.0

func theme(r) -> int:
	for foe in r.foes:
		if not foe.is_boss or foe.mini_boss or foe.hp<=0: continue
		if absf(foe.x-r.p.x)<540 and absf(foe.y-r.p.y)<200:
			boss_until = r.elapsed+1.6
			return BOSS
		if r.elapsed<boss_until: return BOSS
	boss_until = -1.0
	return r.stage

static func bpm(remaining: float) -> float:
	const Trial = preload("res://game/timed_ice_room.gd")
	return lerpf(140.0,70.0,clampf(remaining/Trial.DURATION,0,1))

func update(r, dt: float, gain: float) -> void:
	if music>0:
		var track := theme(r)
		if selected<0 or players[selected].stream!=TRACKS[track]:
			selected = 1 if selected==0 else 0
			var incoming := players[selected]
			incoming.stop()
			incoming.stream = TRACKS[track]
			incoming.volume_db = -80
			incoming.play()
			blend[selected] = 0.0
		for i in 2:
			var voice := players[i]
			voice.stream_paused = false
			blend[i] = move_toward(blend[i],1.0 if i==selected else 0.0,dt/1.1)
			voice.volume_db = linear_to_db(maxf(.00001,gain*music*blend[i]*.32))
			if i!=selected and blend[i]<=0: voice.stop()
	else:
		for voice in players:
			if voice.playing: voice.stop()
		selected = -1
	if r.timed_room.phase!="active":
		if next_beat>=0: pulse.stop()
		next_beat = -1.0
		return
	if r.elapsed>=next_beat:
		var tempo := bpm(r.timed_room.remaining(r.elapsed))
		next_beat = r.elapsed+60.0/tempo
		pulse.pitch_scale = .68+(tempo-70.0)*.003
		pulse.volume_db = linear_to_db(gain*.82)
		pulse.play()
