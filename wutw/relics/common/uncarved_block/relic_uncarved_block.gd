@tool
class_name Relic_UncarvedBlock
extends Relic

@export var amount_healed: int = 4

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.foray_finished.connect(_on_foray_finished)

func on_removed() -> void:
	_run.signals.foray_finished.disconnect(_on_foray_finished)
	super.on_removed()

func _on_foray_finished(settlement_state: SettlementState) -> void:
	_run.run_or_queue_action(func() -> void:
		var developed := 0
		for spot_upgrades in settlement_state.activated_upgrades:
			if spot_upgrades:
				developed += 1
		var undeveloped := settlement_state.spot_types.size() - developed
		Utils.ensure(undeveloped >= 0)
		if undeveloped > 0:
			triggered.emit()
			_run.modify_inspiration(undeveloped * amount_healed, Run.InspirationChangeReason.RELIC)
			await _brief_wait()
	)

func get_description() -> String:
	return tr(default_description) % amount_healed
