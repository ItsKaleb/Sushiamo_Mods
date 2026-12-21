extends TacoTest
## Black Beans, +1 hype per Base in the make, itself included ("(this included)").

const ID := "INGREDIENT_BLACK_BEANS"


func _beans() -> Ingredient:
	return TacoFixtures.ingredient(ID)


func test_description_is_translated() -> void:
	var res: IngredientRes = GetIngredients.getById(ID)
	var text := tr(res.description)
	assert_ne(text, res.description, "raw key leaked")
	assert_string_contains(text, "+1")
	assert_string_contains(text, "hype")
	assert_eq(text, "{h}+1{} hype per {base}Base{} in the sushi (this included)")
	assert_eq(tr(res.name), "Black Beans")
	var shown := res.getDescription(_beans())
	assert_eq(shown, text)
	assert_false(ID in shown)


func test_hype_per_base_including_itself() -> void:
	var beans := _beans()
	var rice := TacoFixtures.ingredient("RICE")
	var brown := TacoFixtures.ingredient("BROWN_RICE")
	var wild := TacoFixtures.ingredient("WILD_RICE")
	var score := TacoFixtures.score([beans, rice, brown, wild])
	assert_eq(score.total(Event.Type.ADD_HYPE, beans), 4.0, score.dump())
	for b in [beans, rice, brown, wild]:
		assert_effect_count(score, 1, Event.Type.ADD_HYPE, 1, beans, b)


func test_two_black_beans_each_count_both() -> void:
	var a := _beans()
	var b := _beans()
	var score := TacoFixtures.score([a, b])
	for src in [a, b]:
		assert_effect_count(score, 1, Event.Type.ADD_HYPE, 1, src, a)
		assert_effect_count(score, 1, Event.Type.ADD_HYPE, 1, src, b)
	assert_eq(score.total(Event.Type.ADD_HYPE), 4.0)


func test_a_non_base_with_extra_base_type_counts() -> void:
	var beans := _beans()
	var cuc := TacoFixtures.ingredient("CUCUMBER", {"types": ["BASE"]})
	var score := TacoFixtures.score([beans, cuc])
	assert_effect(score, Event.Type.ADD_HYPE, 1, beans, cuc)
	assert_eq(score.total(Event.Type.ADD_HYPE, beans), 2.0)
