extends TacoTest
## Salsa Verde (single use, +60 permanent flavour to exactly 1 selected ingredient).

const ID := "SAUCE_SALSA_VERDE"


## The real instance class (`createInstance`), unlike `TacoFixtures.sauce` which builds a plain `Sauce`.
func _make() -> Sauce:
	var res: SauceRes = GetSauces.getById(ID)
	var s: Sauce = res.createInstance()
	s.instanceId = 900
	return s


func _selected(ings: Array) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	out.assign(ings)
	return out


## Plays the deferred events of an executeUse result (the test harness does not run an events processor).
func _play_deferred(events: Array[Event]) -> void:
	for e in events:
		if e.type == Event.Type.DEFERRED:
			e.args["callable"].call()


func test_description_is_translated() -> void:
	var sauce := _make()
	var text: String = tr(sauce.data.description)
	assert_ne(text, ID + "_DESC", "no raw key")
	assert_string_contains(text, "60")
	assert_eq(text, "{f}+60{} flavour to 1 {u}selected ingredient{}", "wording, no Permanent prefix (vanilla Unagi Sauce style)")
	assert_string_contains(tr(sauce.data.name), "Salsa Verde")
	assert_eq(sauce.getDescription(), ID + "_DESC", "getDescription returns the key; the tooltip translates it")


func test_use_adds_60_permanent_flavour_to_the_real_ingredient() -> void:
	var sauce := _make()
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var other := TacoFixtures.ingredient("RADISH")
	var before := cuc.bonusScore
	var events: Array[Event] = sauce.executeUse([cuc, other], _selected([cuc]))
	assert_eq(cuc.bonusScore, before, "nothing changes until the deferred event is played")
	_play_deferred(events)
	assert_eq(cuc.bonusScore, before + 60.0)
	assert_eq(other.bonusScore, 0.0, "other ingredients untouched")
	var texts := events.filter(func(e: Event) -> bool: return e.type == Event.Type.CARD_TEXT_POP and e.args["card_id"] == cuc.instanceId)
	assert_eq(texts.size(), 1, "card text on the target")
	assert_string_contains(texts[0].args["text"], "60")


func test_flavour_persists_to_a_later_make() -> void:
	var sauce := _make()
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var fresh := TacoFixtures.ingredient("CUCUMBER")
	_play_deferred(sauce.executeUse([cuc, fresh], _selected([cuc])))
	var score := TacoFixtures.score([cuc, TacoFixtures.ingredient("RADISH")])
	var score_fresh := TacoFixtures.score([fresh, TacoFixtures.ingredient("RADISH")])
	assert_eq(score.bubble_value(cuc) - score_fresh.bubble_value(fresh), 60.0, "the buffed copy scores exactly 60 more")


func test_sauce_is_consumed() -> void:
	var sauce := _make()
	var cuc := TacoFixtures.ingredient("CUCUMBER")
	var events: Array[Event] = sauce.executeUse([cuc], _selected([cuc]))
	assert_true(sauce is DisposableSauce)
	assert_true(events.any(func(e: Event) -> bool: return e.type == Event.Type.CONSUME_SAUCE_CARD), "consumed after use")
	assert_true((sauce as DisposableSauce).wasConsumed)
	assert_false(events.any(func(e: Event) -> bool: return e.type == Event.Type.SAUCE_USE_ABORTED))


## Vanilla generic sachet art (no custom PNG): the card then prints the sauce name and tints the icon.
func test_uses_vanilla_generic_sachet_icon() -> void:
	var res: SauceRes = GetSauces.getById(ID)
	assert_string_contains(res.icon.resource_path, "sachet_blank", "the card's generic-sachet check looks for this")
	assert_ne(res.helperTint, Color.WHITE, "tint set, otherwise the sachet is plain white")
	assert_true(res.helperTint.g > res.helperTint.r and res.helperTint.g > res.helperTint.b, "green")

func test_no_custom_png_is_left() -> void:
	assert_false(FileAccess.file_exists("res://mods-unpacked/ItsKaleb-Tacoamo/assets/sauces/salsa_verde.png"), "custom placeholder art removed")
	var src := FileAccess.get_file_as_string("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_verde_res.gd")
	assert_false(src.contains("salsa_verde.png"), "script does not reference the removed PNG")
	assert_false(src.contains("create_from_image"), "icon is a loaded game texture, not an in-memory image")


## Real sauce card scene: name text visible on the sachet, translated, icon tinted.
func test_sauce_card_shows_name_on_tinted_sachet() -> void:
	var sauce := _make()
	# Real cards connect to RunData.getEventsProcessor() signals in _ready; give the run a bare one.
	if RunData.getEventsProcessor() == null:
		RunData.setEventsProcessor(add_child_autofree(EventsProcessor.new()))
	var card := SauceCardV2.create(sauce)
	add_child_autofree(card)
	await get_tree().process_frame
	var helper: Node = card.get_node("%HelperText")
	assert_true(helper.visible, "HelperText shown for a generic sachet")
	assert_eq(helper.rawText, "Salsa Verde", "translated name, no raw key")
	assert_eq(card.get_node("%Sprite").modulate, sauce.data.helperTint, "icon tinted with helperTint")
