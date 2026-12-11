@tool
class_name MapEffect_Weater_Spring
extends MapEffect

var _to_be_destroyed := false

func start(map: Map) -> void:
	while not map.generated_map:
		await get_tree().process_frame
	if _to_be_destroyed:
		return
	# No need to duplicate as long as there can only ever be one live instance.
	var process_material := (%GPUParticles2D as GPUParticles2D).process_material as ShaderMaterial
	process_material.set_shader_parameter('forest_sdf', map.generated_map.blurred_biome_sdfs[MapBiomes.FOREST])
	process_material.set_shader_parameter('swamp_sdf', map.generated_map.blurred_biome_sdfs[MapBiomes.SWAMP])
	(%GPUParticles2D as GPUParticles2D).restart()

func animate_destroy() -> void:
	_to_be_destroyed = true
	(%GPUParticles2D as GPUParticles2D).finished.connect(queue_free)
	(%GPUParticles2D as GPUParticles2D).emitting = false
