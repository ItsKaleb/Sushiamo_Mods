extends TacoUnit
## Unit tests for scripts/modifiers/extra_spicy_res.gd: executeOnIngredient and the idempotent register().

const ExtraSpicyRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/modifiers/extra_spicy_res.gd")


func test_gives_five_hype_on_its_ingredient() -> void:
	var mod: Modifier = ExtraSpicyRes.new()
	var target := ing()
	assert_ez_effect(mod.executeOnIngredient(target, arr([target])), Event.Type.ADD_HYPE, 5, target.instanceId)


func test_hype_does_not_depend_on_the_hand() -> void:
	var mod: Modifier = ExtraSpicyRes.new()
	var target := ing()
	var hand := arr([ing(["MEXICAN"]), target, ing([], ["SPICY"])])
	assert_ez_effect(mod.executeOnIngredient(target, hand), Event.Type.ADD_HYPE, 5, target.instanceId)


func test_register_again_keeps_one_modifier_and_spicy_weight() -> void:
	var before: Modifier = GetModifiers.getById(ExtraSpicyRes.ID)
	assert_not_null(before, "registered by the mod")
	ExtraSpicyRes.register()
	assert_eq(GetModifiers.getById(ExtraSpicyRes.ID), before, "not replaced (the mod API skips a duplicate id)")
	var chances: Dictionary = Config.MODIFIER_CHANCES
	assert_eq(chances[ExtraSpicyRes.ID], chances[ExtraSpicyRes.SPICY_ID])
