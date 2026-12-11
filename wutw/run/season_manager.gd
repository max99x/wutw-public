class_name SeasonManager
extends Node2D

enum SeasonType { SUMMER, AUTUMN, WINTER, SPRING }

const TRANSITION_DURATION := 8.0

@export var season_configs: Dictionary[SeasonType, SeasonConfig]

var _current_weather_effect: MapEffect
var _transition_tween: Tween

static func get_season_name(season_type: SeasonType) -> String:
	match season_type:
		SeasonType.SUMMER:
			return Utils.TRANSLATION_DUMMY.tr('Summer')
		SeasonType.AUTUMN:
			return Utils.TRANSLATION_DUMMY.tr('Autumn')
		SeasonType.WINTER:
			return Utils.TRANSLATION_DUMMY.tr('Winter')
		SeasonType.SPRING:
			return Utils.TRANSLATION_DUMMY.tr('Spring')
		_:
			return Utils.TRANSLATION_DUMMY.tr('Any Season')

func setup_initial_season(run: Run) -> void:
	if GlobalSaveGame.get_main_quest_progress() < SaveGame.MainQuestProgress.P120_ESTABLISHED_CAPITAL:
		run.get_events_random().rand_int(0, 1)  # Advance to keep state consistent.
		run.get_run_data().current_season = SeasonManager.SeasonType.SUMMER
	else:
		run.get_run_data().current_season = run.get_events_random().pick_weighted_dict(
			{SeasonManager.SeasonType.SUMMER: 1.0,
			 SeasonManager.SeasonType.AUTUMN: 1.0,
			 SeasonManager.SeasonType.WINTER: 1.0,
			 SeasonManager.SeasonType.SPRING: 0.25,  # Less chance of first survey being winter.
			})[0] as SeasonManager.SeasonType

	instant_transition(run)

func advance_season(run: Run) -> void:
	run.get_run_data().current_season = ((run.get_run_data().current_season + 1) % SeasonManager.SeasonType.size()) as SeasonManager.SeasonType
	run.signals.season_changed.emit()
	animate_transition(run)

func instant_transition(run: Run) -> void:
	var map := run.get_map()
	var season_config := season_configs[run.get_run_data().current_season]

	_update_weather(map, season_config)

	map.get_shard_base_layer().material = season_config.shard_base_material
	map.get_canvas_layer().material = season_config.canvas_material
	for biome in range(MapBiomes.Biome.SEASHORE + 1):  # HACK: Hardcoded last member.
		var layer := map.get_biome_layer(biome as MapBiomes.Biome)
		if layer:
			layer.material = season_config.biome_layer_materials[biome as MapBiomes.Biome]
	map.get_sprite_renderer().material = season_config.sprite_material

func animate_transition(run: Run) -> void:
	if _transition_tween and _transition_tween.is_running():
		# Should only happen during debug testing.
		await _transition_tween.finished

	var map := run.get_map()
	var season_config := season_configs[run.get_run_data().current_season]

	_update_weather(map, season_config)

	# Initiate layer transition.
	var transition_layers: Dictionary[TextureRect, TextureRect]
	transition_layers[map.get_shard_base_layer()] = _initiate_layer_transition(
		map.get_shard_base_layer(), season_config.shard_base_material, [&'texture_nearest'])
	transition_layers[map.get_canvas_layer()] = _initiate_layer_transition(
		map.get_canvas_layer(), season_config.canvas_material, [])
	for biome in range(MapBiomes.Biome.SEASHORE + 1):  # HACK: Hardcoded last member.
		var layer := map.get_biome_layer(biome as MapBiomes.Biome)
		if layer:
			transition_layers[layer] = _initiate_layer_transition(
				layer, season_config.biome_layer_materials[biome as MapBiomes.Biome], [])
	var keep_opaque_layers := [
		map.get_shard_base_layer(),
		map.get_canvas_layer(),
		map.get_biome_layer(MapBiomes.Biome.SEA),
	]

	# Initiate sprite material transition.
	var sprite_initial_params: Dictionary[StringName, Variant]
	var sprite_final_params: Dictionary[StringName, Variant]
	var current_sprite_material := map.get_sprite_renderer().material as ShaderMaterial
	for param_info: Dictionary in current_sprite_material.shader.get_shader_uniform_list(false):
		var param_name := param_info['name'] as String
		var initial_value: Variant = current_sprite_material.get_shader_parameter(param_name)
		if (initial_value is float
				or initial_value is int
				or initial_value is Color
				or initial_value is Vector2
				or initial_value is Vector3
				or initial_value is Vector4):
			sprite_initial_params[param_name] = initial_value
			sprite_final_params[param_name] = season_config.sprite_material.get_shader_parameter(param_name)
		else:
			Utils.ensure(initial_value == null
				or initial_value is Texture
				or initial_value is bool
				or initial_value is Vector2i
				or initial_value is Vector3i
				or initial_value is Vector4i)
	current_sprite_material.set_shader_parameter('vegetation_atlas_transition',
		season_config.sprite_material.get_shader_parameter('vegetation_atlas'))
	current_sprite_material.set_shader_parameter('building_atlas_transition',
		season_config.sprite_material.get_shader_parameter('building_atlas'))
	current_sprite_material.set_shader_parameter('water_features_atlas_transition',
		season_config.sprite_material.get_shader_parameter('water_features_atlas'))

	# Apply transition.
	_transition_tween = create_tween()
	_transition_tween.tween_method(func(t: float) -> void:
		for src_layer in transition_layers:
			var dst_layer := transition_layers[src_layer]
			if src_layer not in keep_opaque_layers:
				src_layer.self_modulate.a = 1.0 - t
			dst_layer.self_modulate.a = t
		for param_name in sprite_initial_params:
			var initial_value: Variant = sprite_initial_params[param_name]
			var final_value: Variant = sprite_final_params[param_name]
			var interpolated_value: Variant = lerp(initial_value, final_value, t)
			if initial_value is int:
				interpolated_value = roundi(interpolated_value as float)
			current_sprite_material.set_shader_parameter(param_name, interpolated_value)
		current_sprite_material.set_shader_parameter('atlas_transition_alpha', t)
	, 0.0, 1.0, TRANSITION_DURATION)
	_transition_tween.tween_method(func(t: float) -> void:
		# Needs to smoothly fade out the shore since it is translucent.
		map.get_biome_layer(MapBiomes.Biome.SEA).self_modulate.a = t
	, 1.0, 0.0, TRANSITION_DURATION * 0.1)
	_transition_tween.tween_callback(func() -> void:
		for src_layer in transition_layers:
			var dst_layer := transition_layers[src_layer]
			src_layer.material = dst_layer.material
			src_layer.self_modulate.a = 1.0
			dst_layer.queue_free()
		current_sprite_material.set_shader_parameter('vegetation_atlas',
			season_config.sprite_material.get_shader_parameter('vegetation_atlas'))
		current_sprite_material.set_shader_parameter('building_atlas',
			season_config.sprite_material.get_shader_parameter('building_atlas'))
		current_sprite_material.set_shader_parameter('water_features_atlas',
			season_config.sprite_material.get_shader_parameter('water_features_atlas'))
		current_sprite_material.set_shader_parameter('atlas_transition_alpha', 0.0)
	)

	_transition_tween.play()
	await _transition_tween.finished
	_transition_tween = null

func _initiate_layer_transition(layer: TextureRect, new_material: ShaderMaterial, copied_shader_params: Array[StringName]) -> TextureRect:
	var transition_layer := layer.duplicate() as TextureRect
	layer.add_child(transition_layer)
	transition_layer.material = new_material
	transition_layer.position = Vector2.ZERO
	transition_layer.scale = Vector2.ONE
	transition_layer.set_deferred('size', layer.size)
	for param_name in copied_shader_params:
		var param_value: Variant = (layer.material as ShaderMaterial).get_shader_parameter(param_name)
		new_material.set_shader_parameter(param_name, param_value)
	transition_layer.self_modulate.a = 0.0
	return transition_layer

func _update_weather(map: Map, season_config: SeasonConfig) -> void:
	if _current_weather_effect:
		_current_weather_effect.animate_destroy()
		_current_weather_effect = null
	if season_config.weather_effect:
		if GameSettings.Display.enable_map_effects.value():
			_current_weather_effect = season_config.weather_effect.instantiate() as MapEffect
			add_child(_current_weather_effect)
			_current_weather_effect.start(map)
