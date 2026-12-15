@tool
class_name Relic_WornRosary
extends Relic

@export var related_aspect: AspectType

func on_added(run: Run, apply_modifiers: bool) -> void:
	super.on_added(run, apply_modifiers)
	_run.signals.redraw_finished.connect(_on_redraw_finished)

func on_removed() -> void:
	_run.signals.redraw_finished.disconnect(_on_redraw_finished)
	super.on_removed()

func _on_redraw_finished(_is_first: bool) -> void:
	_run.run_or_queue_action(func() -> void:
		var deck := _run.get_current_stage().get_card_deck()
		for hand_card in deck.get_hand_cards():
			if related_aspect in hand_card.card_type.aspects:
				return

		for card_type in deck.get_draw_pile_cards():
			if related_aspect in card_type.aspects:
				triggered.emit()
				await deck.draw_specific_card(card_type, CardDeck.CardDrawReason.RELIC)
				return
	)

func get_description() -> String:
	return tr(default_description) % related_aspect.get_term_tag()
