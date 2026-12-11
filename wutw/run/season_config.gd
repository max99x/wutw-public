class_name SeasonConfig
extends Resource

@export var shard_base_material: ShaderMaterial
@export var canvas_material: ShaderMaterial
@export var sprite_material: ShaderMaterial
@export var weather_effect: PackedScene
@export var biome_layer_materials: Dictionary[MapBiomes.Biome, ShaderMaterial]
