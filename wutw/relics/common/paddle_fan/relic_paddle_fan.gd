@tool
class_name Relic_PaddleFan
extends Relic

@export var required_season: SeasonManager.SeasonType
@export var added_card: CardType

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.season_changed.connect(_on_season_changed)
	_run.signals.redraw_finished.connect(_on_redraw_finished)
	_on_season_changed()

func on_removed() -> void:
	_run.signals.season_changed.disconnect(_on_season_changed)
	_run.signals.redraw_finished.disconnect(_on_redraw_finished)
	super.on_removed()

func _on_season_changed() -> void:
	if required_season == _run.get_run_data().current_season:
		_state = State.ACTIVE
	else:
		_state = State.PASSIVE

func _on_redraw_finished(_is_first: bool) -> void:
	if _state == State.ACTIVE:
		_run.run_or_queue_action(func() -> void:
			triggered.emit()
			await _run.get_current_stage().get_card_deck().add_card_to_hand(
				added_card, CardDeck.CardDrawReason.RELIC)
		)

func get_description() -> String:
	return tr(default_description) % added_card.get_term_tag()
