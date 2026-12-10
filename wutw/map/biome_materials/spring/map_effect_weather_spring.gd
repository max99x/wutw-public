@tool
class_name MapEffect_Weater_Spring
extends MapEffect

func start(map: Map) -> void:
	# No need to duplicate as long as there can only ever be one live instance.
	var process_material := (%GPUParticles2D as GPUParticles2D).process_material as ShaderMaterial
	process_material.set_shader_parameter('forest_sdf', map.generated_map.blurred_biome_sdfs[MapBiomes.FOREST])
	process_material.set_shader_parameter('swamp_sdf', map.generated_map.blurred_biome_sdfs[MapBiomes.SWAMP])
	fade_in()

func animate_destroy() -> void:
	fade_out()

func fade_out() -> void:
	(%GPUParticles2D as GPUParticles2D).emitting = false

func fade_in() -> void:
	(%GPUParticles2D as GPUParticles2D).restart()
