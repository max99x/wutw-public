@tool
class_name Relic_DaikonRadish
extends Relic

@export var max_triggers: int = 5
@export var satisfy_amount: int = 2

var _num_triggers_this_stage: int = 0

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.stage_started.connect(_on_stage_started)
	_run.signals.card_cast_finished.connect(_on_card_cast_finished)

func on_removed() -> void:
	_run.signals.stage_started.disconnect(_on_stage_started)
	_run.signals.card_cast_finished.disconnect(_on_card_cast_finished)
	super.on_removed()

func get_current_counter() -> int:
	return _num_triggers_this_stage

func get_max_counter() -> int:
	return max_triggers

func _on_stage_started() -> void:
	_num_triggers_this_stage = 0
	_state = State.ACTIVE
	counter_changed.emit()

func _on_card_cast_finished(card: Card) -> void:
	if card.card_type.rarity != CardType.Rarity.NEGATIVE:
		return
	var stage := _run.get_current_stage()
	if stage.mode != Stage.Mode.REGULAR:
		return
	_run.run_or_queue_action(func() -> void:
		if _state == State.PASSIVE:
			return
		var reqs := stage.get_goal().get_remaining_requirements(stage.get_stage_bonus_amounts())
		if not reqs.is_empty():
			_num_triggers_this_stage += 1
			var bonus_type := stage.get_card_deck().get_random_state().pick(reqs.keys()) as BonusType
			counter_changed.emit()
			triggered.emit()
			_run.gain_bonus(BonusGain.new(bonus_type, satisfy_amount, self))
			await _brief_wait()
			if _num_triggers_this_stage >= max_triggers:
				_state = State.PASSIVE
	)

func get_description() -> String:
	return tr(default_description) % [max_triggers, satisfy_amount]
