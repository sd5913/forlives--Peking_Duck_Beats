extends Node
## Persistent music clock: view rebuilds never restart the song or lose a round.
var host: Control
var player := AudioStreamPlayer.new()
var current_round
var anchor := 0.0
var last_position := 0.0
var loops := 0
var suspended := true
var playback_enabled := DisplayServer.get_name() != "headless"
var cues: Dictionary = {}
var last_revision := 0
var tracks: Dictionary = {}


func initialize(game: Control) -> void:
	host = game
	var shared_track: AudioStreamOggVorbis = load("res://assets/rhythm/shared_kitchen_rhythm.ogg")
	shared_track = shared_track.duplicate()
	shared_track.loop = true
	player.stream = shared_track
	tracks.prepare = player.stream
	tracks.roast = shared_track.duplicate()
	player.volume_db = -10
	add_child(player)
	for cue in ["success", "error", "roll"]:
		var sound := AudioStreamPlayer.new()
		sound.stream = load("res://assets/rhythm/%s.ogg" % cue)
		sound.volume_db = -25 if cue == "error" else -20
		add_child(sound)
		cues[cue] = sound


func tick(delta: float) -> void:
	var session = host.session
	for sound in cues.values():
		var pause_cue: bool = session.paused or host.audio.muted or host._popup_open() or session.station not in ["roast", "prepare"]
		if sound.stream_paused != pause_cue:
			sound.stream_paused = pause_cue
	if current_round != null and current_round.revision != last_revision:
		last_revision = current_round.revision
		var result: String = current_round.judgment
		if playback_enabled and not host.audio.muted and session.station in ["roast", "prepare"] and not session.paused:
			if result.begins_with("Perfect") or result.begins_with("Good"):
				cues.success.play()
			elif result == "Wrap complete!" or result.begins_with("Plate ready"):
				cues.roll.play()
			elif result != "Good skip" and not result.begins_with("Spreading") :
				cues.error.play()
	var round = session.active_rhythm_round()
	var active: bool = round != null and not host._popup_open() and round.started and not round.completed
	if not active:
		if not player.stream_paused:
			player.stream_paused = true
		suspended = true
		return
	if round != current_round:
		player.stream = tracks[session.station]
		current_round = round
		last_revision = round.revision
		loops = 0
		last_position = 0
		anchor = round.time
		suspended = true
		if playback_enabled:
			player.play(fmod(round.time, player.stream.get_length()))
	if playback_enabled:
		if suspended:
			# Seeking on resume aligns music with the frozen chart, including popup/return.
			var seek_to := fmod(float(round.time), player.stream.get_length())
			player.seek(seek_to)
			last_position = seek_to
			loops = 0
			anchor = round.time - seek_to
			player.stream_paused = false
		var position := maxf(0.0, player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
		if position < last_position - 0.5:
			loops += 1
		last_position = position
		var clock := anchor + loops * player.stream.get_length() + position
		session.advance_rhythm(maxf(0.0, clock - round.time))
	else:
		session.advance_rhythm(delta)
	# Muting preserves timing; pausing the stream would freeze an otherwise live chart.
	player.volume_db = -80 if host.audio.muted else -10
	suspended = false


func _exit_tree() -> void:
	player.stop()
	player.stream = null
	for sound in cues.values():
		sound.stop()
		sound.stream = null
