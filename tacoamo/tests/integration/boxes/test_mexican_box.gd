extends TacoTest
## The Mexican Box: a shop ingredient box that offers 3 random Mexican-type ingredients, the player keeps 1.

const ID := "BOX_MEXICAN_BOX"
const SEEDS := 200


func _box() -> BoxRes:
	return GetBoxes.getById(ID)


## Minimal seeded run, plus the deck config the ingredient getter reads (rarity weights).
func _run(seed_string: String) -> void:
	var data := TacoFixtures.start_run(seed_string)
	data._config = RunConfig.new(ResourcesDB.allDecks[0].id, ResourcesDB.allNotebooks[0].id, ResourcesDB.allDifficulties[0].id, seed_string, true)


func _is_mexican(res: IngredientRes) -> bool:
	return res.types.any(func(t: IngredientTypeRes) -> bool: return t.id == "MEXICAN")


func _mexican_ids() -> Array[String]:
	var out: Array[String] = []
	for res: IngredientRes in GetIngredients.getAll(true, false):
		if _is_mexican(res):
			out.append(res.id)
	return out


# ---------------------------------------------------------------- registration

func test_registered_once() -> void:
	assert_not_null(_box())
	assert_eq(ResourcesDB.allBoxes.filter(func(b: BoxRes) -> bool: return b.id == ID).size(), 1, "registered once")


func test_can_be_sold_in_the_shop() -> void:
	assert_true(GetBoxes.getAll(true, false).has(_box()), "in the shop's box pool")
	assert_true(_box().canShow())


# ---------------------------------------------------------------- selection


func test_can_offer_every_mexican_ingredient() -> void:
	var seen := {}
	for i in SEEDS:
		_run("MEXBOX%d" % i)
		for ing: Ingredient in _box().generateBoxSelection():
			seen[ing.data.id] = true
	var ids := _mexican_ids()
	assert_eq(ids.size(), 14, str(ids))
	for id in ids:
		assert_true(seen.has(id), "%s appears in the Mexican Box" % id)
