@tool
class_name Relic_SlitGoggles
extends Relic

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.foray_started.connect(_on_foray_started)
	_run.signals.foray_finished.connect(_on_foray_finished)
	_run.signals.ability_finished.connect(_on_ability_finished)
	_state = State.ACTIVE if _run.get_state() == RunData.State.STAGE else State.PASSIVE

func on_removed() -> void:
	_run.signals.foray_started.disconnect(_on_foray_started)
	_run.signals.foray_finished.disconnect(_on_foray_finished)
	_run.signals.ability_finished.disconnect(_on_ability_finished)
	super.on_removed()

func _on_foray_started() -> void:
	_state = State.ACTIVE

func _on_foray_finished(_settlement_state: SettlementState) -> void:
	_state = State.PASSIVE

func _on_ability_finished(_card: Card, ability: CardAbility) -> void:
	if _state == State.ACTIVE and ability is CardAbility_Divine:
		_run.run_or_queue_action(func() -> void:
			var hauntings := _run.get_current_stage().get_hauntings()
			if hauntings:
				triggered.emit()
				var haunting := _run.get_card_deck_random().pick(hauntings) as HauntingBase
				haunting._pacify()
				await _brief_wait()
				_state = State.PASSIVE
		)
