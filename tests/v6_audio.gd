extends SceneTree

const Soundscape = preload("res://game/soundscape.gd")
var errors := 0

func check(result: bool, label: String) -> void:
	if not result:
		errors += 1
		printerr("FAIL audio: ", label)

func _initialize() -> void:
	call_deferred("test_all")

func test_all() -> void:
	var audio := Soundscape.new()
	root.add_child(audio)
	check(audio.voices.size() == 4, "four one-shot voices")
	check(not audio.bed.playing, "menu initially quiet")
	for name: String in Soundscape.BANK:
		var s: AudioStreamWAV = Soundscape.BANK[name]
		check(s != null and s.mix_rate == 24000 and s.get_length() > .08 and s.get_length() < 1.3, "original cue format "+name)
		check(s.loop_mode == AudioStreamWAV.LOOP_DISABLED, "one-shot "+name)
		audio.set_muted(true)
		audio.set_muted(false)
		check(audio.cue(name), "play "+name)
		check(not audio.cue(name), "repeated cue coalesced "+name)
	check(not audio.cue("not-in-bank"), "unknown cue ignored")
	audio.set_muted(true)
	audio.set_scene(0,true)
	audio.set_muted(false)
	for i in Soundscape.STAGES.size():
		audio.set_scene(i,true)
		var stage_sound: AudioStreamOggVorbis = Soundscape.STAGES[i]
		check(audio.bed.stream == stage_sound and stage_sound.loop and absf(stage_sound.get_length()-8.0) < .02, "correct looping stage %d"%i)
		var instance_id := audio.bed.get_stream_playback().get_instance_id()
		audio.set_scene(i,true)
		check(audio.bed.playing and instance_id == audio.bed.get_stream_playback().get_instance_id(), "repeated update doesn't restart stage")
	audio.set_scene(2,false)
	check(not audio.bed.playing, "menu/overlay stops ambience")
	audio.set_scene(21,true)
	check(not audio.bed.playing, "invalid stage silent")
	audio.set_scene(1,true)
	audio.set_muted(true)
	check(not audio.bed.playing and not audio.cue("tap"), "mute silence")
	check(not audio.voices.any(func(p): return p.playing), "mute cancels old one-shots")
	audio.set_muted(false)
	check(audio.bed.playing and not audio.voices.any(func(p): return p.playing), "unmute ambience only")
	audio.set_volume(-.5)
	check(audio.volume == 0.0 and not audio.bed.playing and not audio.cue("mark"), "zero volume is silent")
	audio.set_volume(1.5)
	check(audio.volume == 1.0 and audio.bed.playing, "clamped")
	check(audio.bed.volume_db < audio.voices[0].volume_db-8.0, "effects intelligible over environment")
	audio.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not audio.bed.playing and not audio.cue("tap"), "background silent")
	audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(audio.bed.playing, "resumed stage sound")
	audio.set_muted(true)
	audio.set_muted(false)
	for key: String in ["victory","defeat","frost","mark"]: check(audio.cue(key), "multivoice "+key)
	check(not audio.cue("hit"), "low priority never steals result or spell")
	# Inspect the actual Godot digital mix, not just each player's "playing" property.
	audio.set_muted(true)
	audio.set_scene(0,false)
	audio.set_volume(.7)
	audio.set_muted(false)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = .5
	var effect_at := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	await create_timer(.11).timeout
	capture.clear_buffer()
	audio.cue("frost")
	await create_timer(.25).timeout
	var n := capture.get_frames_available()
	var peak := 0.0
	for frame in capture.get_buffer(n): peak = maxf(peak,absf(frame.x))
	check(n > 100 and peak > .01 and peak < .65, "digital mixer receives bounded nonzero sound")
	audio.set_muted(true)
	await create_timer(.13).timeout
	capture.clear_buffer()
	await create_timer(.13).timeout
	var silence_peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()): silence_peak = maxf(silence_peak,absf(frame.x))
	check(silence_peak < .0001, "mute verified in mixer samples")
	AudioServer.remove_bus_effect(0,effect_at)
	audio.set_muted(true)
	audio.queue_free()
	await process_frame
	# Let the audio mixer release its playback snapshots before stopping the test.
	await create_timer(.30).timeout
	print("V6 audio checks: ", "OK" if errors == 0 else str(errors)+" errors")
	quit(0 if errors == 0 else 1)
