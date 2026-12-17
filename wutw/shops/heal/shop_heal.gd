@tool
class_name ShopHeal
extends ShopBase

const HEAL_PERCENT: int = 25

func _on_action_pressed() -> void:
	var run := Utils.get_active_run()
	var heal_amount := ceili(HEAL_PERCENT / 100.0 * run.get_var(RunVars.Var.MAX_INSPIRATION))
	run.modify_inspiration(heal_amount, Run.InspirationChangeReason.SHOP)
	_pay_cost()
	_update_action_availability()

func _get_action_button_tooltip() -> String:
	var run := Utils.get_active_run()
	var heal_amount := ceili(HEAL_PERCENT / 100.0 * run.get_var(RunVars.Var.MAX_INSPIRATION)) if run else 25
	return tr('Restore %d%% of maximum <term:inspiration> (%d points).') % [HEAL_PERCENT, heal_amount]
