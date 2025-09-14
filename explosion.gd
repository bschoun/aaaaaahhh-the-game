extends Node3D

@onready var fire : GPUParticles3D = $Fire
@onready var sparks : GPUParticles3D = $Sparks
#@onready var flash : GPUParticles3D = $Flash
@onready var sound : AudioStreamPlayer3D = $AudioStreamPlayer3D

func explode() -> void:
	fire.emitting = true
	sparks.emitting = true
	#flash.emitting = true
	sound.play()
