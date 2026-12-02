extends RefCounted
## Headless fixed-FPS frames can advance game time faster than the audio mixer.
## Wait two real mix boundaries while allowing deferred resources to release.
static func drain(tree: SceneTree) -> void:
	var since := maxf(0.0, AudioServer.get_time_since_last_mix())
	var next := maxf(0.0, AudioServer.get_time_to_next_mix())
	var seconds := clampf(since + 2.0 * next + 0.025, 0.025, 0.25)
	var deadline := Time.get_ticks_usec() + int(ceil(seconds * 1_000_000.0))
	while Time.get_ticks_usec() < deadline:
		OS.delay_msec(2)
		await tree.process_frame


## Called after the QA scene has finished evaluating its gameplay results.
static func stop_and_drain(tree: SceneTree) -> void:
	BGMPlayer.stop()
	await AudioManager.drain_pending_timers_for_exit()
	for node in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		var player := node as AudioStreamPlayer
		player.stop()
		player.stream = null
	await drain(tree)
