extends Node3D

#@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

#var color: Color
#var selected := false
#var material: StandardMaterial3D

#func _ready():
#	material = mesh_instance.get_surface_override_material(0)

#var _spatial_entity : OpenXRFbSpatialEntity

func setup_scene(spatial_entity: OpenXRFbSpatialEntity) -> void:
	
	print("setting up spatial anchor")
	#var data: Dictionary = spatial_entity.custom_data
	'''spatial_entity.openxr_fb_spatial_entity_set_component_enabled_completed.connect(component_enabled)
	spatial_entity.openxr_fb_spatial_entity_saved.connect(entity_saved)
	var sharable = spatial_entity.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
	if sharable:
		print("SHARABLE")
	else:
		print("NOT SHARABLE")
		spatial_entity.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE, true)
	var storable = spatial_entity.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE)
	if storable:
		print("STORABLE")
	else:
		print("NOT STORABLE")
		spatial_entity.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE, true)
	_spatial_entity = spatial_entity
	#spatial_entity.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)
	#color = Color(data.get('color', '#FFFFFF'))
	#color = Color(Color.DARK_VIOLET, 0.0)'''
	
	#var material: StandardMaterial3D = mesh_instance.get_surface_override_material(0)
	#material.albedo_color = color
	#mesh_instance.set_surface_override_material(0, material)
	#spatial_entity.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)
	
'''func entity_saved(succeeded: bool, location: int):
	if succeeded:
		print("Anchor saved successfully")
		if location == OpenXRFbSpatialEntity.STORAGE_CLOUD:
			print("...to the cloud")
	else:
		print("Anchor did not save")
	
func component_enabled(succeeded: bool, component: int, enabled: bool):
	if succeeded:
		print("Set component %d to %s" % [component, enabled])
		var sharable = _spatial_entity.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE)
		var storable = _spatial_entity.is_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE)
		if sharable and storable:
			_spatial_entity.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)
	else:
		print("Did not set component %d to %s" % [component, enabled])
	#if component == OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_SHARABLE:
	#	spatial_entity.set_component_enabled(OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE, true)
	#elif component == OpenXRFbSpatialEntity.ComponentType.COMPONENT_TYPE_STORABLE:
	#	spatial_entity.save_to_storage(OpenXRFbSpatialEntity.STORAGE_CLOUD)'''
	
'''func _process(delta: float) -> void:
	if selected:
		color = Color(Color.DARK_VIOLET, min(1.0, color.a + 0.25*delta))
		material.albedo_color = color
		mesh_instance.set_surface_override_material(0, material)

func set_selected(p_selected: bool) -> void:
	selected = p_selected

	var material: StandardMaterial3D = mesh_instance.get_surface_override_material(0)
	if !selected:
		reset_color()

func reset_color():
	color = Color(Color.DARK_VIOLET, 0.0)
	material.albedo_color = color
	mesh_instance.set_surface_override_material(0, material)'''
