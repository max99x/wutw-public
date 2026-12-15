@tool
class_name Relic_AncientBark
extends Relic

@export var required_season: SeasonManager.SeasonType = SeasonManager.SeasonType.AUTUMN
@export var gain_percent: int = 50

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.pre_bonus_gained.connect(_on_pre_bonus_gained)
	_run.signals.season_changed.connect(_on_season_changed)
	_on_season_changed()

func on_removed() -> void:
	_run.signals.pre_bonus_gained.disconnect(_on_pre_bonus_gained)
	_run.signals.season_changed.disconnect(_on_season_changed)

func _on_season_changed() -> void:
	if required_season == _run.get_run_data().current_season:
		_state = State.ACTIVE
	else:
		_run.get_vars().remove_modifier(_get_modifier_tag())
		_state = State.PASSIVE
	super.on_removed()

func _on_pre_bonus_gained(gain: BonusGain) -> void:
	if _state == State.ACTIVE:
		var goal := _run.get_current_stage_goal()
		if goal and gain.bonus_type in goal.bonus_requirements:
			triggered.emit()
			gain.amount = roundi(gain.amount * (100.0 + gain_percent) / 100.0)

func get_description() -> String:
	return tr(default_description) % [
		SeasonManager.get_season_name(required_season).to_lower(), gain_percent]
