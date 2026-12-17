class_name Tutorial_StagePlan
extends TutorialBase

func get_tutorial_type() -> Type:
	return Type.RUN

func get_tutorial_order() -> int:
	return 30

func start_listening() -> void:
	Utils.get_active_run().signals.foray_started.connect(_on_stage_started)

func stop_listening() -> void:
	Utils.get_active_run().signals.foray_started.disconnect(_on_stage_started)

func _on_stage_started() -> void:
	var run := Utils.get_active_run()
	await run.get_tree().create_timer(0.5).timeout  # Let stage UI finish animating.
	if run.get_current_stage().get_spots().size() >= 4:
		ready_to_trigger.emit()

func trigger() -> void:
	var run := Utils.get_active_run()
	var scroller := run.get_current_stage().get_node('%SpotsScroller') as ScrollContainer

	var text := tr('''
When there are many <term_lower:spot>s available, it's easy to lose track of your plans.

To deal with that, you can mark <term_lower:spot_upgrade>s as planned using the %s.

This will show an arrow next to them, and add up their <term_lower:bonus>s in the bottom left corner.
''').strip_edges() % InputPrompts.get_input_markup(InputPrompts.InputType.MIDDLE_CLICK)

	_outline_controls([], false, [])
	_show_tooltip(scroller, text, [Tooltip.RelativeDirection.FORCE_CENTER])

func get_skip_id() -> String:
	return 'stage_plan'
