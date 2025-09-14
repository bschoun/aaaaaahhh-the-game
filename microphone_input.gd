extends AudioStreamPlayer

# Pause the stream when app focus is lost
func _on_main_focus_lost() -> void:
	stream_paused = true

# Un-pause the stream when app focus is gained
func _on_main_focus_gained() -> void:
	
	# Wait a short bit, because idk
	await get_tree().create_timer(0.1).timeout
	stream_paused = false

# This shouldn't happen in Godot 4.5.rc2+. Finishing to early is a problem with 4.4.1
func _on_audio_stream_input_finished() -> void:
	print("THIS IS A BUG. Make sure you run in Godot 4.5.rc2 or higher")
