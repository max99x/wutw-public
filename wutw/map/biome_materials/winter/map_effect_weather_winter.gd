@tool
class_name MapEffect_Weather_Winter
extends MapEffect

var _camera: Camera2D
var _process_material: ShaderMaterial
var _viewport_half_size: Vector2

func _process(_delta: float) -> void:
	if not Utils.ensure(_camera and _process_material):
		return

	var cam_center := _camera.get_screen_center_position()
	_process_material.set_shader_parameter('camera_position', cam_center - _viewport_half_size)
	_process_material.set_shader_parameter('camera_zoom', _camera.zoom.x)
	# TODO: Better frustum culling.

func start(map: Map) -> void:
	_camera = map.get_camera()
	_viewport_half_size = map.get_subviewport_half_size()
	# No need to duplicate as long as there can only ever be one live instance.
	_process_material = (%GPUParticles2D as GPUParticles2D).process_material
	_process_material.set_shader_parameter('landmass_sdf', map.generated_map.distance_to_land_texture)

	# TODO: Handle season switching.
	fade_in()

func animate_destroy() -> void:
	fade_out()

func fade_out() -> void:
	(%GPUParticles2D as GPUParticles2D).emitting = false
	process_mode = Node.PROCESS_MODE_DISABLED

func fade_in() -> void:
	(%GPUParticles2D as GPUParticles2D).restart()
	process_mode = Node.PROCESS_MODE_ALWAYS
