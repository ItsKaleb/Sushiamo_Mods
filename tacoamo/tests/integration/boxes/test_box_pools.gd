extends TacoTest
## Box and reward-box pools are driven by vanilla rarity/class rules. The mod ships NO box extensions; these tests run the
## real vanilla box logic (`BoxRes.generateBoxSelection()` / `RewardBoxRes.generateChoices()`) with many
## seeded RNG states and record where the Tacoamo items can and cannot show up.
##
## Recorded behaviour (all asserted below):
##   Tool Box (TOOL_BOX)            every unlocked tool: Sombrero, Tortilla Press, Sour Cream, Taquero Knife
##   Rare Tool Box (RARE_TOOL_BOX)  RARE+ only: Tortilla Press, Sour Cream. Never Sombrero / Taquero Knife
##   Knives Pack (KNIVES_PACK)      KnifeTool / Whetstone only: Taquero Knife, never another Tacoamo tool
##   Ingredient boxes               Tacoamo ingredients appear exactly where their types/rarity allow
##   Sauce Crate / Rare Sauce Crate Roja, Verde and Guacamole (all UNCOMMON) only in the former, none in the latter

const SEEDS := 400

const SOMBRERO := "TOOL_SOMBRERO"
const PRESS := "TOOL_TORTILLA_PRESS"
const SOUR_CREAM := "TOOL_SOUR_CREAM"
const KNIFE := "TOOL_TAQUERO_KNIFE"
const TACO_TOOLS: Array[String] = [SOMBRERO, PRESS, SOUR_CREAM, KNIFE]

const ROJA := "SAUCE_SALSA_ROJA"
const VERDE := "SAUCE_SALSA_VERDE"
const GUAC := "SAUCE_GUACAMOLE"
const TACO_SAUCES: Array[String] = [ROJA, VERDE, GUAC]


## Minimal seeded run, plus the deck/notebook config the real box getters read (rarity weights, duplicate-sauce rule).
func _run(seed_string: String) -> void:
	var data := TacoFixtures.start_run(seed_string)
	data._config = RunConfig.new(ResourcesDB.allDecks[0].id, ResourcesDB.allNotebooks[0].id, ResourcesDB.allDifficulties[0].id, seed_string, true)


## Item ids seen over `SEEDS` freshly seeded runs. `maker` is a Callable returning an Array of item
## instances (Tool/Sauce/Ingredient, each with `.data.id`). Returns {id: times seen}.
func _collect(maker: Callable) -> Dictionary:
	var seen := {}
	for i in SEEDS:
		_run("BOXPOOL%d" % i)
		for item in maker.call():
			var id: String = item.data.id
			seen[id] = int(seen.get(id, 0)) + 1
	return seen


func _box(id: String) -> BoxRes:
	var box := GetBoxes.getById(id)
	assert_not_null(box, "box %s registered" % id)
	return box


func after_each() -> void:
	await TacoUnlocks.settle()
	if TacoUnlocks.end():
		await TacoUnlocks.pause()
	super()


## Salsa Roja is locked until 3 Extra Spicy ingredients are in the pantry: complete that unlock (sandboxed save).
func _unlock_roja() -> void:
	TacoUnlocks.begin()
	assert_true(TacoUnlocks.complete("UNLOCK_SALSA_ROJA"))


func _from_box(id: String) -> Dictionary:
	var box := _box(id)
	return _collect(func() -> Array: return box.generateBoxSelection())


func _from_reward_box(id: String) -> Dictionary:
	var box := GetRewardBoxes.getById(id)
	assert_not_null(box, "reward box %s registered" % id)
	return _collect(func() -> Array: return box.generateChoices())


func _taco_ids(seen: Dictionary, prefix: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in seen:
		if id.begins_with(prefix) and id != "TOOL_" and _is_taco(id): out.append(id)
	out.sort()
	return out


func _is_taco(id: String) -> bool:
	return id in TACO_TOOLS or id in TACO_SAUCES or id.begins_with("INGREDIENT_")


# --- Registration sanity: the premises of the rarity-driven pools -------------------------------------

func test_premises_rarities_and_classes() -> void:
	assert_eq(GetTools.getById(SOMBRERO).rarity, Rarity.Type.UNCOMMON)
	assert_eq(GetTools.getById(PRESS).rarity, Rarity.Type.RARE)
	assert_eq(GetTools.getById(SOUR_CREAM).rarity, Rarity.Type.RARE)
	assert_true(GetTools.getById(KNIFE) is KnifeTool, "Taquero Knife is a vanilla KnifeTool")
	assert_false(GetTools.getById(SOMBRERO) is KnifeTool)
	assert_false(GetTools.getById(PRESS) is KnifeTool)
	assert_false(GetTools.getById(SOUR_CREAM) is KnifeTool)
	for id in TACO_TOOLS:
		var res := GetTools.getById(id)
		assert_false(res.disabled, id + " not disabled")
		assert_false(res.inDevelopment, id + " not in development")
		assert_true(PlayerUnlockSaveManager.getUnlockData().isUnlocked(res), id + " unlocked from the start")
	assert_eq(GetSauces.getById(ROJA).rarity, Rarity.Type.UNCOMMON)
	assert_eq(GetSauces.getById(GUAC).rarity, Rarity.Type.UNCOMMON)
	assert_eq(GetSauces.getById(VERDE).rarity, Rarity.Type.UNCOMMON, "Salsa Verde is UNCOMMON")


func test_vanilla_pools_are_big_enough_for_the_assertions_below() -> void:
	_run("BOXDEFAULT")
	assert_gte(ToolUtils.getAvailableCountForRarity(Rarity.Type.RARE), 3, "Rare Tool Box can show")
	assert_gte(SaucesUtils.getAvailableCountForRarity(Rarity.Type.RARE), 3, "Rare Sauce Crate can show")
	assert_true(_box("RARE_TOOL_BOX").canShow())
	assert_true(_box("KNIVES_PACK").canShow())


# --- Tool Box ---------------------------------------------------------------------------------------

func test_tool_box_can_offer_every_tacoamo_tool() -> void:
	var seen := _from_box("TOOL_BOX")
	assert_gt(int(seen.get(SOMBRERO, 0)), 0, "Sombrero appears in the Tool Box: %s" % [seen])
	# The plain Tool Box takes tools of any rarity, so the RARE tools and the knife also show up here (as vanilla ones do).
	assert_gt(int(seen.get(PRESS, 0)), 0, "Tortilla Press also appears in the Tool Box (accepted)")
	assert_gt(int(seen.get(SOUR_CREAM, 0)), 0, "Sour Cream also appears in the Tool Box (accepted)")
	assert_gt(int(seen.get(KNIFE, 0)), 0, "Taquero Knife also appears in the Tool Box (vanilla knives do too)")


func test_tool_box_returns_only_tools() -> void:
	_run("TOOLBOXTYPES")
	for item in _box("TOOL_BOX").generateBoxSelection():
		assert_true(item is Tool, "Tool Box item is a Tool")


# --- Rare Tool Box ----------------------------------------------------------------------------------

func test_rare_tool_box_offers_press_and_sour_cream() -> void:
	var seen := _from_box("RARE_TOOL_BOX")
	assert_gt(int(seen.get(PRESS, 0)), 0, "Tortilla Press appears in the Rare Tool Box: %s" % [seen])
	assert_gt(int(seen.get(SOUR_CREAM, 0)), 0, "Sour Cream appears in the Rare Tool Box")


func test_rare_tool_box_never_offers_sombrero_or_knife() -> void:
	var seen := _from_box("RARE_TOOL_BOX")
	assert_false(seen.has(SOMBRERO), "Sombrero (UNCOMMON) is never in the Rare Tool Box")
	assert_false(seen.has(KNIFE), "Taquero Knife (UNCOMMON) is never in the Rare Tool Box")


func test_rare_tool_box_only_contains_rare_or_better_tools() -> void:
	for i in 60:
		_run("RAREONLY%d" % i)
		for item in _box("RARE_TOOL_BOX").generateBoxSelection():
			assert_gte(item.data.rarity, Rarity.Type.RARE, "%s is RARE or better" % item.data.id)


# --- Knives Pack ------------------------------------------------------------------------------------

func test_knives_pack_offers_taquero_knife_and_no_other_tacoamo_tool() -> void:
	var seen := _from_box("KNIVES_PACK")
	assert_gt(int(seen.get(KNIFE, 0)), 0, "Taquero Knife appears in the Knives Pack: %s" % [seen])
	assert_false(seen.has(SOMBRERO), "Sombrero never in the Knives Pack")
	assert_false(seen.has(PRESS), "Tortilla Press never in the Knives Pack")
	assert_false(seen.has(SOUR_CREAM), "Sour Cream never in the Knives Pack")


func test_knives_pack_only_contains_knives_and_whetstones() -> void:
	for i in 60:
		_run("KNIVES%d" % i)
		for item in _box("KNIVES_PACK").generateBoxSelection():
			assert_true(item.data is KnifeTool or item.data is WhetstoneTool, "%s is a knife/whetstone" % item.data.id)


# --- Boxes that must not contain Tacoamo tools -------------------------------------------------------

func test_ingredient_and_sauce_boxes_contain_no_tools() -> void:
	for box_id in ["INGREDIENT_BOX", "VEG_BOX", "TOPPING_BOX", "RICE_BAG", "SAUCE_CRATE", "RARE_SAUCE_CRATE", "SAUCE_CRATE_STARTER", "SALTY_BOX", "SEASONED_BOX", "STALE_BOX", "PRIME_SELECTION"]:
		var box := GetBoxes.getById(box_id)
		if box == null or not box.canShow(): continue
		for i in 60:
			_run("NOTOOLS%d" % i)
			for item in box.generateBoxSelection():
				assert_false(item is Tool, "%s offers no tool (%s)" % [box_id, item.data.id])
				assert_false(String(item.data.id).begins_with("TOOL_"), "%s offers no tool id" % box_id)


func test_legendary_tool_box_has_no_tacoamo_tool() -> void:
	var box := _box("LEGENDARY_TOOL_BOX") if GetBoxes.getById("LEGENDARY_TOOL_BOX") != null else null
	if box == null or not box.canShow():
		pass_test("no Legendary Tool Box available/showable in this build; Tacoamo has no LEGENDARY tools")
		return
	var seen := _collect(func() -> Array: return box.generateBoxSelection())
	for id in TACO_TOOLS: assert_false(seen.has(id), id + " not in the Legendary Tool Box")


func test_chefs_surprise_mixes_in_any_tool_as_vanilla() -> void:
	# Chef's Surprise is a mixed box built from GetTools.getSome: Tacoamo tools may show up there exactly like vanilla ones.
	var seen := _from_box("CHEFS_SURPRISE")
	assert_gt(seen.size(), 0)
	var tool_ids := 0
	for id: String in seen:
		if id in TACO_TOOLS: tool_ids += 1
	assert_gt(tool_ids, 0, "Tacoamo tools can appear in Chef's Surprise (vanilla mixed box)")


# --- Ingredients ------------------------------------------------------------------------------------

func _tacoamo_ingredient_ids() -> Array[String]:
	var out: Array[String] = []
	for res in ResourcesDB.allIngredients:
		if String(res.id).begins_with("INGREDIENT_") and res.types.any(func(t: IngredientTypeRes) -> bool: return t.id == "MEXICAN"):
			out.append(res.id)
	out.sort()
	return out


func test_there_are_14_tacoamo_ingredients() -> void:
	assert_eq(_tacoamo_ingredient_ids().size(), 14, str(_tacoamo_ingredient_ids()))


func test_ingredient_box_can_offer_every_tacoamo_ingredient() -> void:
	var seen := _from_box("INGREDIENT_BOX")
	for id in _tacoamo_ingredient_ids():
		assert_gt(int(seen.get(id, 0)), 0, "%s appears in the Ingredient Box" % id)


func _assert_typed_box(box_id: String, type_id: String) -> void:
	var seen := _from_box(box_id)
	for id in _tacoamo_ingredient_ids():
		var has_type: bool = GetIngredients.getById(id).types.any(func(t: IngredientTypeRes) -> bool: return t.id == type_id)
		if has_type:
			assert_gt(int(seen.get(id, 0)), 0, "%s (%s) appears in %s" % [id, type_id, box_id])
		else:
			assert_false(seen.has(id), "%s (no %s type) never appears in %s" % [id, type_id, box_id])


func test_veg_box_pool_follows_the_vegetarian_type() -> void:
	_assert_typed_box("VEG_BOX", "VEGETARIAN")


func test_topping_box_pool_follows_the_topping_type() -> void:
	_assert_typed_box("TOPPING_BOX", "TOPPING")


func test_ingredient_reward_boxes() -> void:
	var seen := _from_reward_box("REWARD_INGREDIENT")
	for id in _tacoamo_ingredient_ids():
		assert_gt(int(seen.get(id, 0)), 0, "%s appears in the Ingredient reward box" % id)
	# Rare ingredient reward: only RARE+ Tacoamo ingredients (Brisket, Jalapeno, Habanero, Refried Beans).
	var rare := _from_reward_box("REWARD_RARE_INGREDIENT")
	for id in _tacoamo_ingredient_ids():
		var r: int = GetIngredients.getById(id).rarity
		if r >= Rarity.Type.RARE:
			assert_gt(int(rare.get(id, 0)), 0, "%s (RARE) appears in the Rare Ingredient reward box" % id)
		else:
			assert_false(rare.has(id), "%s (below RARE) never in the Rare Ingredient reward box" % id)


# --- Sauces -----------------------------------------------------------------------------------------

func test_sauce_crate_offers_all_tacoamo_sauces() -> void:
	_unlock_roja()
	var seen := _from_box("SAUCE_CRATE")
	for id in TACO_SAUCES:
		assert_gt(int(seen.get(id, 0)), 0, "%s appears in the Sauce Crate: %s" % [id, seen])


func test_rare_sauce_crate_offers_no_tacoamo_sauce() -> void:
	# Every Tacoamo sauce is UNCOMMON, so none can show in the Rare Sauce Crate.
	var seen := _from_box("RARE_SAUCE_CRATE")
	assert_false(seen.has(VERDE), "Salsa Verde (UNCOMMON) never in the Rare Sauce Crate")
	assert_false(seen.has(ROJA), "Salsa Roja (UNCOMMON) never in the Rare Sauce Crate")
	assert_false(seen.has(GUAC), "Guacamole (UNCOMMON) never in the Rare Sauce Crate")


func test_locked_salsa_roja_is_in_no_sauce_box() -> void:
	TacoUnlocks.begin()
	var crate := _from_box("SAUCE_CRATE")
	assert_false(crate.has(ROJA), "locked Salsa Roja never in the Sauce Crate")
	assert_gt(int(crate.get(VERDE, 0)), 0, "the other Tacoamo sauces still appear")
	assert_false(_from_reward_box("REWARD_SAUCE").has(ROJA), "locked Salsa Roja never in the Sauce reward box")


# --- Reward boxes (same getters) -----------------------------------------------------------------

func test_tool_reward_box_matches_tool_box() -> void:
	var seen := _from_reward_box("REWARD_TOOL")
	for id in TACO_TOOLS:
		assert_gt(int(seen.get(id, 0)), 0, "%s appears in the Tool reward box" % id)


func test_rare_tool_reward_box_matches_rare_tool_box() -> void:
	var seen := _from_reward_box("REWARD_RARE_TOOL")
	assert_gt(int(seen.get(PRESS, 0)), 0)
	assert_gt(int(seen.get(SOUR_CREAM, 0)), 0)
	assert_false(seen.has(SOMBRERO), "Sombrero never in the Rare Tool reward box")
	assert_false(seen.has(KNIFE), "Taquero Knife never in the Rare Tool reward box")


func test_legendary_tool_reward_box_has_no_tacoamo_tool() -> void:
	var box := GetRewardBoxes.getById("REWARD_LEGENDARY_TOOL")
	_run("BOXDEFAULT")
	if box == null or not box.canShow():
		pass_test("Legendary Tool reward box cannot show; Tacoamo has no LEGENDARY tools")
		return
	var seen := _from_reward_box("REWARD_LEGENDARY_TOOL")
	for id in TACO_TOOLS: assert_false(seen.has(id), id + " not in the Legendary Tool reward box")


func test_sauce_reward_boxes() -> void:
	_unlock_roja()
	var seen := _from_reward_box("REWARD_SAUCE")
	for id in TACO_SAUCES:
		assert_gt(int(seen.get(id, 0)), 0, "%s appears in the Sauce reward box" % id)
	var rare := _from_reward_box("REWARD_RARE_SAUCE")
	assert_false(rare.has(VERDE), "Salsa Verde (UNCOMMON) never in the Rare Sauce reward box")
	assert_false(rare.has(ROJA))
	assert_false(rare.has(GUAC))


func test_sauce_and_ingredient_reward_boxes_contain_no_tools() -> void:
	for id in ["REWARD_SAUCE", "REWARD_RARE_SAUCE", "REWARD_INGREDIENT", "REWARD_RARE_INGREDIENT"]:
		var seen := _from_reward_box(id)
		for item_id: String in seen:
			assert_false(item_id.begins_with("TOOL_"), "%s offers no tool (%s)" % [id, item_id])
