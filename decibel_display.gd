extends Label3D

@export var audio_stream_player : AudioStreamPlayer

func _process(delta: float) -> void:
	text = "Volume: %.2f DBs: %.2f" % [Aaaaaahhh.linear_volume, Aaaaaahhh.decibels]

func _on_main_focus_lost() -> void:
	text = "MIC PAUSED"
