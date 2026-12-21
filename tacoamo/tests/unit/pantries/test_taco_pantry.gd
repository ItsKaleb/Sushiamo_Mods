extends TacoUnit
## Unit tests for scripts/pantries/taco_pantry_res.gd: the contents table, _getItemsConfig and the start-choice ban list,
## called on a fresh (unregistered) DeckRes.

const TacoPantryRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/pantries/taco_pantry_res.gd")

var _res: TacoPantryRes


func before_each() -> void:
	super()
	_res = TacoPantryRes.new()


func _is_mexican(res: IngredientRes) -> bool:
	return res.types.any(func(t: IngredientTypeRes) -> bool: return t.id == "MEXICAN")


func test_contents_are_registered_common_mexican_ingredients() -> void:
	for entry: Array in TacoPantryRes.CONTENTS:
		var res: IngredientRes = GetIngredients.getById(entry[0])
		assert_not_null(res, "%s exists" % entry[0])
		if res == null: continue
		assert_true(_is_mexican(res), "%s is Mexican" % entry[0])
		assert_true(res.rarity in [Rarity.Type.COMMON, Rarity.Type.UNCOMMON], "%s is Common or Uncommon" % entry[0])


func test_items_config_mirrors_the_contents_with_standard_quality() -> void:
	var items: Array = _res._getItemsConfig()
	assert_eq(items.size(), TacoPantryRes.CONTENTS.size())
	for i in items.size():
		var item: Array = items[i]
		var entry: Array = TacoPantryRes.CONTENTS[i]
		assert_eq(item, [entry[0], ResourcesDB.standardQualityRes, entry[1]], "entry %d" % i)


func test_items_config_returns_a_new_array_each_time() -> void:
	var a: Array = _res._getItemsConfig()
	a.clear()
	assert_eq(_res._getItemsConfig().size(), TacoPantryRes.CONTENTS.size())


func test_start_choice_bans_exactly_the_non_mexican_ingredients() -> void:
	var banned := _res.getBannedIngredientsForStartChoice()
	assert_gt(banned.size(), 0)
	for res: IngredientRes in banned:
		assert_false(_is_mexican(res), "%s is banned and not Mexican" % res.id)
	for res: IngredientRes in GetIngredients.getAll(true, true):
		assert_eq(banned.has(res), not _is_mexican(res), "%s banned iff not Mexican" % res.id)
