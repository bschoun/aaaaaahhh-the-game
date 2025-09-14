extends Area3D
class_name Burger

signal burger_found
@onready var timer : Timer = $Timer
@onready var particles : GPUParticles3D = $GPUParticles3D
var emitting : bool = false

func _on_timer_timeout() -> void:
	burger_found.emit()

func toggle_sparkles() -> void:
	particles.emitting = !particles.emitting
	emitting = particles.emitting
