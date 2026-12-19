class_name StagePlan
extends PanelContainer

static var TUTORIAL_ARROW_SCENE := AsyncLoadedResource.new('res://tutorial/tutorial_arrow.tscn', false, AsyncLoadedResource.LoadPhase.SPECULATIVE)

var _tracked_recipes: Array[SpotRecipe]
var _arrows: Dictionary[SpotRecipe, TutorialArrow]

func _ready() -> void:
	for listing: BonusCounter in %Counters.get_children():
		listing.visible = false
	visible = false
	# React to support/neglect.
	Utils.get_active_run().signals.card_cast_finished.connect(refresh.unbind(1))

func _exit_tree() -> void:
	for arrow: TutorialArrow in _arrows.values():
		arrow.queue_free()

func toggle_recipe_tracked(spot: Spot, toggled_recipe: SpotRecipe) -> void:
	if toggled_recipe.state not in [SpotRecipe.State.AVAILABLE, SpotRecipe.State.UNAVAILABLE]:
		return

	var should_track: Array[SpotRecipe]

	# Toggle target if untoggled.
	if toggled_recipe not in _tracked_recipes:
		should_track.append(toggled_recipe)

	# Ancestors are always toggled.
	while toggled_recipe.spot_upgrade.parent_upgrade:
		toggled_recipe = spot.get_recipe(toggled_recipe.spot_upgrade.parent_upgrade)
		if toggled_recipe.state in [SpotRecipe.State.AVAILABLE, SpotRecipe.State.UNAVAILABLE]:
			should_track.append(toggled_recipe)

	for recipe in spot.get_all_recipes():
		if not recipe.state_changed.is_connected(_on_recipe_state_changed.bind(recipe)):
			recipe.state_changed.connect(_on_recipe_state_changed.bind(recipe))
		if recipe in should_track:
			if recipe not in _tracked_recipes:
				_track_recipe(recipe)
		else:
			if recipe in _tracked_recipes:
				_untrack_recipe(recipe)

	refresh()

func refresh() -> void:
	var run := Utils.get_active_run()
	if not run:
		return  # tree_exited() callbacks.

	var totals: Dictionary[BonusType, int]
	for recipe in _tracked_recipes:
		if not recipe.is_inside_tree():
			continue  # If hidden by the Show All toggle.
		for bonus_type in recipe.spot_upgrade.granted_bonuses:
			totals[bonus_type] = totals.get(bonus_type, 0) + recipe.spot_upgrade.granted_bonuses[bonus_type]
	var any_visible := false
	for listing: BonusCounter in %Counters.get_children():
		var value := totals.get(listing.bonus_type, 0) as int
		var focus := run.get_var(listing.bonus_type.focus_var)
		if focus > 0:
			value *= 2
		elif focus < 0:
			value /= 2
		listing.current_value = value
		listing.visible = value != 0
		if listing.visible:
			any_visible = true
	visible = any_visible

func _track_recipe(recipe: SpotRecipe) -> void:
	_tracked_recipes.append(recipe)
	_arrows[recipe] = _add_arrow(recipe, TutorialArrow.RelativeDirection.LEFT)
	recipe.tree_exited.connect(refresh)  # TODO: Dedupe calls.
	recipe.tree_entered.connect(refresh)  # TODO: Dedupe calls.

func _untrack_recipe(recipe: SpotRecipe) -> void:
	_arrows[recipe].queue_free()
	_arrows.erase(recipe)
	recipe.tree_exited.disconnect(refresh)
	recipe.tree_entered.disconnect(refresh)
	_tracked_recipes.erase(recipe)

func _on_recipe_state_changed(recipe: SpotRecipe) -> void:
	if recipe not in _tracked_recipes:
		return
	if recipe.state not in [SpotRecipe.State.AVAILABLE, SpotRecipe.State.UNAVAILABLE]:
		_untrack_recipe(recipe)
		refresh()

func _add_arrow(recipe: SpotRecipe, direction: TutorialArrow.RelativeDirection) -> TutorialArrow:
	var arrow := TUTORIAL_ARROW_SCENE.instantiate_loaded_scene() as TutorialArrow
	arrow.direction = direction
	arrow.target = recipe
	arrow.total_size = 80
	arrow.arrowhead_size = 30
	arrow.offset_transform_enabled = true
	arrow.offset_transform_scale = Vector2(1.0, 0.5)
	arrow.z_index = Utils.get_absolute_z_index(recipe) + UI.LAYER_SPACING - 2
	recipe.get_tree().root.add_child(arrow)
	return arrow
