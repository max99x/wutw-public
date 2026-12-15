@tool
class_name Relic_RoofTile
extends Relic

@export var required_season: SeasonManager.SeasonType = SeasonManager.SeasonType.WINTER
@export var amount_reduced: int = 50

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.season_changed.connect(_on_season_changed)
	_on_season_changed()

func on_removed() -> void:
	_run.signals.season_changed.disconnect(_on_season_changed)
	super.on_removed()

func _on_season_changed() -> void:
	if required_season == _run.get_run_data().current_season:
		_state = State.ACTIVE
		_run.run_or_queue_action(func() -> void:
			triggered.emit()
			_run.get_vars().add_modifier(RunVars.Var.INSPIRATION_LOSS_PERCENT, -amount_reduced, _get_modifier_tag())
			await _brief_wait()
		)
	else:
		_run.get_vars().remove_modifier(_get_modifier_tag())
		_state = State.PASSIVE

func get_description() -> String:
	return tr(default_description) % [
		SeasonManager.get_season_name(required_season).to_lower(), amount_reduced]
