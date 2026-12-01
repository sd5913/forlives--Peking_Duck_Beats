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


func initialize(game: Control) -> void:
	host = game
	player.stream = load("res://assets/rhythm/beat_groove_v4.ogg").duplicate()
	player.stream.loop = true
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
		sound.stream_paused = session.paused or host.audio.muted or host._popup_open() or session.station != "prepare"
	if current_round != null and current_round.revision != last_revision:
		last_revision = current_round.revision
		var result: String = current_round.judgment
		if playback_enabled and not host.audio.muted and session.station == "prepare" and not session.paused:
			if result in ["Perfect!", "Good!"]:
				cues.success.play()
			elif result == "Wrap complete!":
				cues.roll.play()
			elif result != "Good skip":
				cues.error.play()
	var active: bool = session.rhythm_enabled and session.station == "prepare" and session.can_interact() and not host._popup_open() and session.current_food().get("stage") == "preparing"
	var round = session.rhythm_round() if active else null
	active = active and round.started and not round.completed
	if not active:
		player.stream_paused = true
		suspended = true
		return
	if round != current_round:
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
