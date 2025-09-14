extends Area3D
class_name AaaaaahhhCone

var selected : bool = false
var burger_material : StandardMaterial3D = preload("res://burger_mat.tres")
var selecting_user : int

signal burger_selected
signal burger_unselected

func _ready() -> void:
	reset_color()
	Aaaaaahhh.aaaaaahhh_started.connect(_on_aaaaaahhh_started)
	Aaaaaahhh.aaaaaahhh_stopped.connect(_on_aaaaaahhh_stopped)
	
func _enter_tree():
	set_multiplayer_authority(name.to_int())

# Enables the cone collider, shows visuals
func _on_aaaaaahhh_started() -> void:
	print("Aaaaaahhh started")
	$CollisionShape3D.disabled = false
	$GPUParticles3D.emitting = true
	
# Disables the cone collider, hides visuals
func _on_aaaaaahhh_stopped() -> void:
	print("Aaaaaahhh stopped")
	$CollisionShape3D.disabled = true
	$GPUParticles3D.emitting = false
	
	
func reset_color():
	burger_material.albedo_color = Color(1.0, 1.0, 1.0, 0.0)

func _on_area_entered(area: Area3D) -> void:
	
	# Don't try to select if it is already selected
	if selected: return
	
	# Make sure we've actually encountered a burger
	if area is not Burger:
		return
	
	# The burger is unclaimed, select it!
	select_burger()

func _on_area_exited(area: Area3D) -> void:
	# If the area is not selected, no need to continue
	if not selected: return
	
	# If it is selected, but we're not the one who selected it, then ignore
	# Burgers must be de-selected by the person that selected it
	if selecting_user != multiplayer.get_unique_id(): return
	
	# Make sure this actually is a burger and not something else
	if area is not Burger:
		return
	
	# Great, we're the ones who selected the burger and now we're de-selecting it
	unselect_burger()
	
# In a shared script, e.g., a singleton or a node on which all clients have a copy
@rpc("any_peer")
func receive_burger_selected(sender_id: int):
	# Process the received message
	print("Burger selected by %d" % sender_id)
	selected = true
	selecting_user = sender_id
	burger_selected.emit()
	
@rpc("any_peer")
func receive_burger_unselected(sender_id: int):
	# Process the received message
	print("Burger unselected by %d" % sender_id)
	selected = false
	reset_color()
	burger_unselected.emit()
	
# Tell everyone we've selected the burger
func select_burger():
	var my_id = multiplayer.get_unique_id()
	selected = true
	selecting_user = my_id
	burger_selected.emit()
	rpc("receive_burger_selected", my_id)
	
# Tell everyone we've unselected the burger
func unselect_burger():
	var my_id = multiplayer.get_unique_id()
	selected = false
	reset_color()
	burger_unselected.emit()
	rpc("receive_burger_unselected", my_id)
	
'''func _on_select(burger: Burger) -> void:
	selected = true
	# Server is the only one starting the timer
	if multiplayer.is_server():
		burger.timer.start()
	
func _on_unselect(burger: Burger) -> void:
	selected = false
	reset_color()
	# Server stops the timer
	if multiplayer.is_server():
		burger.timer.stop()'''

func _process(delta: float) -> void:

	if !selected:
		return
		
	# First, make it opaque
	if (burger_material.albedo_color.a < 1.0):
		burger_material.albedo_color = Color(burger_material.albedo_color, min(1.0, burger_material.albedo_color.a + 0.5*delta))
	# Then, make it brighter
	else:
		burger_material.albedo_color = Color(burger_material.albedo_color.r + 2*delta, 
			burger_material.albedo_color.g + 2*delta, burger_material.albedo_color.b + 2*delta, 1.0)
	# Eventually it just explodes
