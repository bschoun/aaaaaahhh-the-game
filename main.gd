extends StartXR

var passthrough_enabled: bool = false
var scene_and_spatial_anchors_displayed: bool = true
var selected_spatial_anchor_node: Node3D = null
var users = {}
#var storage_location = OpenXRFbSpatialEntity.STORAGE_CLOUD

const USER_DATA_PATH = "user://user_data.json"
var user_data = {}

@onready var left_hand: XRController3D = $XROrigin3D/LeftHand
@onready var right_hand: XRController3D = $XROrigin3D/RightHand
#@onready var right_hand_pointer: XRController3D = $XROrigin3D/RightHandPointer
#@onready var right_hand_pointer_raycast: RayCast3D = $XROrigin3D/RightHandPointer/RayCast3D
#@onready var scene_pointer_mesh: MeshInstance3D = $XROrigin3D/RightHandPointer/ScenePointerMesh
#@onready var scene_colliding_mesh: MeshInstance3D = $XROrigin3D/RightHandPointer/SceneCollidingMesh
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var scene_manager: OpenXRFbSceneManager = $XROrigin3D/OpenXRFbSceneManager
@onready var spatial_anchor_manager: OpenXRFbSpatialAnchorManager = $XROrigin3D/OpenXRFbSpatialAnchorManager
@export var explosion : Node3D
@export var burger : Burger

# Cone attached to our face that is basically our way of interacting with the burger.
@onready var aaaaaahhh_cone_scene : PackedScene = preload("res://aaaaaahhh_cone.tscn")

var _setup := false

var target_transform := Transform3D()

# Keep track of floor, ceiling, walls to know where to spawn burger
var ceiling_nodes = []
var floor_nodes = []
var wall_nodes = []

signal update_message(message: String)
var _root_anchor : OpenXRFbSpatialEntity = null
	

func _ready():
	super._ready()
	#if xr_interface and xr_interface.is_initialized():
	#	xr_interface.session_begun.connect(_on_openxr_session_begun)

	for render_model in [%LeftControllerFbRenderModel, %RightControllerFbRenderModel]:
		render_model.openxr_fb_render_model_loaded.connect(_on_openxr_fb_render_model_loaded.bind(render_model))
	#reset_color()
	
	# Add a cone to your head that will detect the presence of burgers when you yell
	var cone : AaaaaahhhCone = aaaaaahhh_cone_scene.instantiate()
	$XROrigin3D/XRCamera3D/ConeOffset.add_child(cone)
	cone.burger_selected.connect(_on_burger_selected)
	cone.burger_unselected.connect(_on_burger_unselected)
	load_user_data()
	
func _on_burger_selected() -> void:
	if multiplayer.is_server():
		burger.timer.start()
		
func _on_burger_unselected() -> void:
	if multiplayer.is_server():
		burger.timer.stop()

func get_average_vector(vectors: Array) -> Vector3:
	# Check for an empty array to prevent division by zero
	if vectors.is_empty():
		return Vector3.ZERO
	
	# Initialize a total vector
	var sum_vector = Vector3.ZERO
	
	# Iterate through the array and sum the vectors
	for v in vectors:
		sum_vector += v
		
	# Divide the total by the number of elements
	return sum_vector / vectors.size()

func _on_openxr_session_begun() -> void:
	if _setup:
		return
	_setup = true

	enable_passthrough(true)


func _on_spatial_anchor_tracked(_anchor_node: XRAnchor3D, _spatial_entity: OpenXRFbSpatialEntity, _is_new: bool) -> void:

	# Doing a hacky trick to keep MultiplayerSynchronizer happy by maintaining the same path
	burger.get_parent().name = "_SharedAnchor"
	# Make the burger a child of the anchor
	burger.get_parent().remove_child(burger)
	explosion.get_parent().remove_child(explosion)
	_anchor_node.add_child(burger)
	_anchor_node.add_child(explosion)
	
	# Rename this anchor as "SharedAnchor"
	_anchor_node.name = "SharedAnchor"
	_root_anchor = _spatial_entity
	
	# If we're the server, we want to save this uuid. If we're a client, we do not
	if multiplayer.is_server():
	
		# Is the uuid the same as our stored uuid? Then this is already saved,  no need to re-save (will fail)
		if _root_anchor.uuid == user_data["anchor_uuid"]:
			update_message.emit("Saved anchor loaded successfully")
			_root_anchor.openxr_fb_spatial_entity_set_component_enabled_completed.connect(component_enabled)
			var sharable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
			if not sharable:
				print("Setting anchor to sharable")
				_root_anchor.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE, true)

		# Handle new anchor creation
		else:
			update_message.emit("New anchor created, saving to cloud...")
			print("Handling new anchor...")
			
			# Make sure anchor is storable and sharable. Storable is typically on, but sharable is default off
			_root_anchor.openxr_fb_spatial_entity_saved.connect(entity_saved)
			_root_anchor.openxr_fb_spatial_entity_set_component_enabled_completed.connect(component_enabled)
			var sharable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
			if not sharable:
				print("Setting anchor to sharable")
				_root_anchor.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE, true)
			var storable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE)
			if not storable:
				print("Setting anchor to storable")
				_root_anchor.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE, true)
			if sharable and storable:
				print("Trying to save anchor to cloud...")
				_root_anchor.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)

# Callback when the anchor is saved
func entity_saved(succeeded: bool, location: int):
	var _location = "cloud"
	if location == OpenXRFbSpatialEntity.STORAGE_LOCAL:
		_location = "local"
	if succeeded:
		update_message.emit("Anchor save successfully")
		user_data["anchor_uuid"] = _root_anchor.uuid
		save_user_data()
	else:
		update_message.emit("Anchor failed to save")

# Callback when a component is enabled (needed to enable SHARABLE)
func component_enabled(succeeded: bool, component: int, enabled: bool):
	if succeeded:
		print("Set component %d to %s" % [component, enabled])
		var sharable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
		var storable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE)
		if sharable and storable: 
			print("Anchor is now sharable AND storable")
		if sharable and storable and _root_anchor.uuid != user_data["anchor_uuid"]:
			
			print("Trying to save anchor to cloud...")
			_root_anchor.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)
	else:
		print("Did not set component %d to %s" % [component, enabled])
		
# What happens when our anchor is untracked? Haven't figured out what I need to do in this instance...
func _on_spatial_anchor_untracked(_anchor_node: XRAnchor3D, _spatial_entity: OpenXRFbSpatialEntity) -> void:
	
	# Make the burger a child of XROrigin3D again
	burger.get_parent().remove_child(burger)
	explosion.get_parent().remove_child(explosion)
	$XROrigin3D.add_child(burger)
	$XROrigin3D.add_child(explosion)
	_root_anchor = null

func _on_openxr_fb_render_model_loaded(render_model: OpenXRFbRenderModel) -> void:
	for mesh_instance in render_model.find_children("*", "MeshInstance3D", true, false):
		for i in range(mesh_instance.mesh.get_surface_count()):
			var material: Material = mesh_instance.mesh.surface_get_material(i)
			# Make sure these render before the depth buffer is filled with environment depth info.
			material.render_priority = -100


func enable_passthrough(enable: bool) -> void:
	if passthrough_enabled == enable:
		return

	var supported_blend_modes = xr_interface.get_supported_environment_blend_modes()
	if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in supported_blend_modes and XRInterface.XR_ENV_BLEND_MODE_OPAQUE in supported_blend_modes:
		if enable:
			# Switch to passthrough.
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
			get_viewport().transparent_bg = true
			world_environment.environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
		else:
			# Switch back to VR.
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_OPAQUE
			get_viewport().transparent_bg = false
			world_environment.environment.background_color = Color(0.3, 0.3, 0.3, 1.0)
		passthrough_enabled = enable


func display_scene_and_spatial_anchors(value: bool) -> void:
	if scene_and_spatial_anchors_displayed == value:
		return

	scene_manager.visible = value
	spatial_anchor_manager.visible = value
	#right_hand_pointer.visible = value
	#right_hand_pointer_raycast.enabled = value

	scene_and_spatial_anchors_displayed = value

func _on_right_hand_button_pressed(_name: String) -> void:
	#if name == "trigger_click" and right_hand_pointer.visible:
	#	pass

	if _name == "ax_button":
		change_burger_position()
		
func _on_left_hand_button_pressed(_name: String) -> void:
	if _name == "ax_button":
		(burger as Burger).toggle_sparkles()
		$XROrigin3D/RightHand/Hint.visible = (burger as Burger).emitting
	else:
		print(_name)

func _on_scene_manager_scene_capture_completed(success: bool) -> void:
	if success:
		# Recreate scene anchors since the user may have changed them.
		if scene_manager.are_scene_anchors_created():
			scene_manager.remove_scene_anchors()
		scene_manager.create_scene_anchors()
		#game_timer.start()

func _place_random_spatial_anchors() -> void:
	pass
	# TODO: erase all spatial anchors, then create new ones randomly around the room
	
func _on_scene_manager_scene_data_missing() -> void:
	scene_manager.request_scene_capture()


# A helper function to find the active material.
func get_mesh_material(mesh_instance: MeshInstance3D) -> Material:
	# 1. Check for a surface material override.
	# This is the most common way to apply a material to a MeshInstance3D.
	if mesh_instance.get_surface_override_material_count() > 0:
		var override_material = mesh_instance.get_surface_override_material(0)
		if override_material:
			return override_material

	# 2. Check for a GeometryInstance3D material override.
	# This is a less common but still valid override location.
	if mesh_instance.material_override:
		return mesh_instance.material_override

	# 3. Fall back to the material directly on the Mesh resource.
	if mesh_instance.mesh:
		return mesh_instance.mesh.surface_get_material(0)

	# Return null if no material was found.
	return null
	

func _on_open_xr_fb_scene_manager_openxr_fb_scene_anchor_created(scene_node: Object, spatial_entity: Object) -> void:
	var s = spatial_entity as OpenXRFbSpatialEntity
	var n = scene_node as Node3D
	var labels : PackedStringArray = s.get_semantic_labels()
	if labels.size() == 0:
		return
	
	if labels[0] == "ceiling":
		ceiling_nodes.append(n)

	elif labels[0] == "floor":
		floor_nodes.append(n)
		
	elif labels[0].ends_with("wall_face"):
		wall_nodes.append(n)
	
# Just want to get a point within the room, hopefully. This isn't perfect, doesn't take furniture
# into account. Sorry, I don't have time for perfection!
func get_random_position_in_room() -> Vector3:
	
	var pos = Vector3.ZERO
	var rng = RandomNumberGenerator.new()
	
	# If we don't have the room set up for some reason, just assume a standard-ish room size
	if ceiling_nodes.size() == 0 or floor_nodes.size() == 0 or wall_nodes.size() == 0:
		pos = Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(0.0, 3.0), rng.randf_range(-3.0, 3.0))
	
	else:
		# Our max and min Y values are determined by the floor and ceiling
		# Use the first floor and ceiling nodes as the starting value (sometimes there are multiple ceiling/floor/wall anchors)
		var max_y : float = ceiling_nodes[0].global_position.y
		var min_y : float = floor_nodes[0].global_position.y
		
		# Basically want to use the y position of the highest floor, and y position of the lowest ceiling
		# Not sure that that's *really* what I want but I'm tired, so
		for c in ceiling_nodes:
			max_y = min(max_y, c.global_position.y)
		for f in floor_nodes:
			min_y = max(min_y, f.global_position.y)
		
		# Now onto walls!
		var max_x : float = wall_nodes[0].global_position.x
		var min_x : float = wall_nodes[0].global_position.x
		var max_z : float = wall_nodes[0].global_position.z
		var min_z : float = wall_nodes[0].global_position.z
		
		for w in wall_nodes:
			max_x = max(max_x, w.global_position.x)
			min_x = min(min_x, w.global_position.x)
			max_z = max(max_z, w.global_position.z)
			min_z = min(min_z, w.global_position.z)
		
		# Ok, so now we have an idea of our ranges. Let's generate a random point with these ranges
		pos = Vector3(rng.randf_range(min_x, max_x),
			rng.randf_range(min_y, max_y),
			rng.randf_range(min_z, max_z))
			
	return pos
	
func check_user_file_exists(path: String) -> bool:
	var file_exists = FileAccess.file_exists(path)
	return file_exists
	
func load_or_create_anchor() -> void:
	#user_data["anchor_uuid"] = ""
	#save_user_data()
	
	# Create an anchor at 0,0,0
	if user_data["anchor_uuid"] == "":
		# Create a new anchor
		print("Creating new anchor")
		spatial_anchor_manager.create_anchor(Transform3D())
	else:
		print("Loading anchor")
		
		spatial_anchor_manager.openxr_fb_spatial_anchor_load_failed.connect(_on_saved_anchor_load_failed)
		spatial_anchor_manager.load_anchor(user_data["anchor_uuid"], {}, OpenXRFbSpatialEntity.STORAGE_CLOUD)
	#if check_user_file_exists(USER_DATA_PATH):
	#	print("FILE EXISTS")
	#else:
	#	print("FILE NOT FOUND")
		
func create_default_user_data():
	# Define your default user data here
	user_data = {
		"anchor_uuid": ""
	}
	save_user_data() # Save the newly created default data
		
func load_user_data() -> void:
	var file = FileAccess.open(USER_DATA_PATH, FileAccess.READ)
	if FileAccess.file_exists(USER_DATA_PATH):
		# File exists, read and parse the data
		var content = file.get_as_text()
		var parse_result = JSON.parse_string(content)
		if parse_result is Dictionary:
			user_data = parse_result
			print(user_data)
		else:
			# Handle parsing error, e.g., invalid JSON
			print("Error parsing user data JSON: ", parse_result)
			create_default_user_data() # Create default if parsing fails
		file.close() # Close the file after reading or creating
	else:
		# File does not exist, create with default data
		create_default_user_data()
	
	
func save_user_data():
	var file = FileAccess.open(USER_DATA_PATH, FileAccess.WRITE)
	if file:
		file.store_line(JSON.stringify(user_data, "\t")) # Use "\t" for pretty printing
		file.close()
	else:
		print("Error saving user data: Could not open file for writing.")

func _on_game_setup_timer_timeout() -> void:

	# We only want to create an anchor if we are the server. Otherwise, we want to load the server's
	if !multiplayer.is_server(): return
	
	# Only load/create anchor if we're the server. We'll want to share it with clients
	load_or_create_anchor()
	
	# Generate objects at random positions within space
	change_burger_position()
	
func change_burger_position() -> void:
	
	# The server is solely responsible for the movement of the burger
	if !multiplayer.is_server(): return
	target_transform.origin = get_random_position_in_room()
	burger.global_position = target_transform.origin

func _on_anchor_shared(success : bool) -> void:
	if success:
		update_message.emit("Anchor shared!")
		# TODO: send a message to the other user telling them the uuid of _root_anchor
		rpc("host_anchor_uuid", _root_anchor.uuid)
	else:
		update_message.emit("Anchor failed to share")
	
@rpc("any_peer")
func host_anchor_uuid(uuid : String) -> void:
	update_message.emit("Received uuid %s from host" % uuid)
	# Try to load the uuid sent from the server from the cloud
	spatial_anchor_manager.openxr_fb_spatial_anchor_load_failed.connect(_on_shared_anchor_load_failed)
	spatial_anchor_manager.load_anchor(uuid, {}, OpenXRFbSpatialEntity.STORAGE_CLOUD)
	
func _on_shared_anchor_load_failed(uuid: StringName, _custom_data: Dictionary, _location: int):
	update_message.emit("Load shared anchor failed with uuid %s" % uuid)
	if multiplayer.is_server():
		pass
		
func _on_saved_anchor_load_failed(uuid: StringName, _custom_data: Dictionary, _location: int):
	print("Load FAILED")
	update_message.emit("Load saved anchor failed with uuid %s" % uuid)
	user_data["anchor_uuid"] = ""
	save_user_data()
	load_or_create_anchor()
	
func _on_burger_burger_found() -> void:
	
	# Only the server should do this I think?
	if !multiplayer.is_server(): return
	
	# Move the explosion to the anchor location, run the explosion
	explosion.global_position = target_transform.origin
	explosion.explode()
	
	# Find a new location for the burger
	change_burger_position()


func _on_multiplayer_manager_user_joined(client_id: int, meta_user_id: int) -> void:
	update_message.emit("New user joined")
	print("New user joined")
	var spatial_entity_user : OpenXRFbSpatialEntityUser = OpenXRFbSpatialEntityUser.create_user(meta_user_id)
	users[client_id] = spatial_entity_user
	
	if _root_anchor != null:
		update_message.emit("Trying to share anchor...")
		
		var sharable = _root_anchor.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
		if not sharable:
			print("ERROR: Cannot share, not sharable")
			
		else:
			_root_anchor.openxr_fb_spatial_entity_shared.connect(_on_anchor_shared)
			_root_anchor.share_with_users([spatial_entity_user])
			


func _on_open_xr_fb_spatial_anchor_manager_openxr_fb_spatial_anchor_track_failed(_spatial_entity: Object) -> void:
	# Not sure when this would fail. My guess would be when you're a client and you're not in the same physical space as the user?
	update_message.emit("Spatial anchor track failed")
	
	# TODO: Handle what happens after this. If we're a client maybe we need to disconnect from the server?
