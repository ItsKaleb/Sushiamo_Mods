extends TacoUnit
## Unit tests for scripts/boxes/mexican_box_res.gd: getDescription and generateBoxSelection on a fresh (unregistered)
## box set up like register() does.

const MexicanBoxRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/boxes/mexican_box_res.gd")

var _box: MexicanBoxRes


func before_each() -> void:
	super()
	_box = MexicanBoxRes.new()
	_box.description = MexicanBoxRes.DESC_KEY
	_box.itemsToPick = MexicanBoxRes.ITEMS_TO_PICK
	_box.maxSelectable = MexicanBoxRes.MAX_SELECTABLE


func test_description_is_the_vanilla_choose_format() -> void:
	var expected := tr(T.SELECTION_CHOOSE_FORMAT).format({"CHOOSE": 1, "TOTAL": 3, "ITEMS": tr(MexicanBoxRes.DESC_KEY)})
	assert_eq(_box.getDescription(), expected)
	assert_false(_box.getDescription().contains(MexicanBoxRes.DESC_KEY), "the items key is translated")


func test_description_follows_the_fields() -> void:
	_box.itemsToPick = 5
	_box.maxSelectable = 2
	var expected := tr(T.SELECTION_CHOOSE_FORMAT).format({"CHOOSE": 2, "TOTAL": 5, "ITEMS": tr(MexicanBoxRes.DESC_KEY)})
	assert_eq(_box.getDescription(), expected)


## The vanilla ingredient picker reads rarity weights from the run's deck, so give the minimal run a real config.
func _configured_run(seed_string: String) -> void:
	var data := TacoFixtures.start_run(seed_string)
	data._config = RunConfig.new(ResourcesDB.allDecks[0].id, ResourcesDB.allNotebooks[0].id, ResourcesDB.allDifficulties[0].id, seed_string, true)


func test_selection_is_three_distinct_mexican_ingredients() -> void:
	for i in 30:
		_configured_run("MEXBOX%d" % i)
		var items: Array = _box.generateBoxSelection()
		assert_eq(items.size(), 3, "seed %d" % i)
		var ids: Array = []
		for item: Ingredient in items:
			assert_true(item.hasType("MEXICAN"), "%s is Mexican" % item.data.id)
			ids.append(item.data.id)
		for id: String in ids:
			assert_eq(ids.count(id), 1, "%s offered once" % id)


func test_selection_size_follows_items_to_pick() -> void:
	_box.itemsToPick = 1
	_configured_run("MEXBOX")
	assert_eq(_box.generateBoxSelection().size(), 1)
