@tool
class_name MapEffect_Particles
extends MapEffect

const FADEIN_TIME : float = 1.0
const FADEOUT_TIME : float = 1.0
const SEASON_TRANDITION_TIME : float = 3.0

@export var allowed_seasons: Array[SeasonManager.SeasonType] = [
	SeasonManager.SeasonType.SUMMER,
	SeasonManager.SeasonType.AUTUMN,
	SeasonManager.SeasonType.WINTER,
	SeasonManager.SeasonType.SPRING,
]

func start(_map: Map) -> void:
	for child in get_children():
		if child is GPUParticles2D:
			(child as GPUParticles2D).emitting = true

	modulate.a = 0
	var current_season := Utils.get_active_run().get_run_data().current_season
	if current_season in allowed_seasons:
		var tween := create_tween()
		tween.tween_property(self, 'modulate:a', 1.0, FADEIN_TIME)
		tween.play()

	Utils.get_active_run().signals.season_changed.connect(_on_season_changed)

func animate_destroy() -> void:
	for child in get_children():
		if child is GPUParticles2D:
			(child as GPUParticles2D).emitting = false
	var tween := create_tween()
	tween.tween_property(self, 'modulate:a', 0.0, FADEOUT_TIME)
	tween.play()
	await tween.finished
	queue_free()

func _on_season_changed() -> void:
	var current_season := Utils.get_active_run().get_run_data().current_season
	var tween := create_tween()
	tween.tween_property(self, 'modulate:a', float(current_season in allowed_seasons), SEASON_TRANDITION_TIME)
	tween.play()
