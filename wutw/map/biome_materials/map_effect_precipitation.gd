@tool
class_name MapEffect_Precipitation
extends MapEffect

var _to_be_destroyed := false
var _camera: Camera2D
var _process_material: ShaderMaterial
var _viewport_half_size: Vector2

func _process(_delta: float) -> void:
	if not _camera:
		return
	var camera_position := _camera.get_screen_center_position()
	_process_material.set_shader_parameter('camera_position', camera_position - _viewport_half_size)
	_process_material.set_shader_parameter('camera_zoom', _camera.zoom.x)
	# TODO: Better frustum culling.

func start(map: Map) -> void:
	while not map.generated_map:
		await get_tree().process_frame
	if _to_be_destroyed:
		return
	_camera = map.get_camera()
	_viewport_half_size = map.get_subviewport_half_size()
	# No need to duplicate as long as there can only ever be one live instance.
	_process_material = (%GPUParticles2D as GPUParticles2D).process_material
	_process_material.set_shader_parameter('landmass_sdf', map.generated_map.distance_to_land_texture)
	(%GPUParticles2D as GPUParticles2D).restart()

func animate_destroy() -> void:
	_to_be_destroyed = true
	(%GPUParticles2D as GPUParticles2D).finished.connect(queue_free)
	(%GPUParticles2D as GPUParticles2D).emitting = false
	var tween := create_tween()
	tween.tween_property(self, 'modulate:a', 0.0, 3.0)
	tween.play()
