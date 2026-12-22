extends TacoUnit
## Unit tests for scripts/common/taco_card_names.gd: the pure name-wrapping helper and the early exits of apply().
## (tests/integration/common/test_ingredient_card_font_size.gd covers real cards in the scene tree.)

const TacoCardNames := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_card_names.gd")


func test_wrap_plain_name() -> void:
	assert_eq(TacoCardNames.wrap_name_font_size("Habanero", "Habanero", 6), "[font_size=6]Habanero[/font_size]")


func test_wrap_keeps_the_text_around_the_name() -> void:
	var text := "[img=4]q.png[/img]Brisket[img=4]q.png[/img]"
	assert_eq(TacoCardNames.wrap_name_font_size(text, "Brisket", 5),
		"[img=4]q.png[/img][font_size=5]Brisket[/font_size][img=4]q.png[/img]")


func test_wrap_only_the_first_occurrence() -> void:
	assert_eq(TacoCardNames.wrap_name_font_size("Lime Lime", "Lime", 6), "[font_size=6]Lime[/font_size] Lime")


func test_wrap_returns_text_unchanged_when_not_applicable() -> void:
	assert_eq(TacoCardNames.wrap_name_font_size("Mince", "", 6), "Mince", "empty shown name")
	assert_eq(TacoCardNames.wrap_name_font_size("Mince", "Brisket", 6), "Mince", "name not in the text")
	assert_eq(TacoCardNames.wrap_name_font_size("", "Mince", 6), "", "empty text")


func test_wrap_is_case_sensitive() -> void:
	assert_eq(TacoCardNames.wrap_name_font_size("mince", "Mince", 6), "mince")


func test_apply_ignores_a_null_card() -> void:
	TacoCardNames.apply(null)
	pass_test("no crash on a null card")


func test_apply_ignores_a_card_outside_the_tree() -> void:
	var card: IngredientCardV2 = autofree(IngredientCardV2.new())
	TacoCardNames.apply(card)
	pass_test("no crash on a card that is not in the tree")


func test_on_node_added_ignores_other_nodes() -> void:
	var names: Node = autofree(TacoCardNames.new())
	var other: Node = autofree(Node.new())
	names._on_node_added(other)
	assert_false(other.has_meta(TacoCardNames.HOOKED_META), "only ingredient cards are hooked")
