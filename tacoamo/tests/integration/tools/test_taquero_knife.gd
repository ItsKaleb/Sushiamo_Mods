extends TacoTest
## Taquero Knife. A KnifeTool that gives each Mexican ingredient a permanent +10 flavour per Sharpness
## at the vanilla knives' timing (executeBeforeScoring + EzChangeItem).

const ID := "TOOL_TAQUERO_KNIFE"
const POP_TEXT_KEY := "TOOL_KNIFE_MSG_FLAVOUR_BONUS"


func _knife(sharpness: int = 2) -> Tool:
	var t := TacoFixtures.tool (ID)
	t.setState(KnifeTool.SHARPNESS, sharpness)
	return t


func _mex(res_id: String = "CUCUMBER") -> Ingredient:
	return TacoFixtures.ingredient(res_id, {"types": ["MEXICAN"]})


## Runs every DEFERRED event so EzChangeItem applies the change to the real (deck) items.
func _play_deferred(score: TacoScore) -> void:
	for e in score.events_of(Event.Type.DEFERRED):
		(e.args["callable"] as Callable).call()


# ---------------------------------------------------------------- registration


func test_is_recognised_as_a_knife() -> void:
	var res: ToolRes = GetTools.getById(ID)
	assert_true(res is KnifeTool, "KnifeTool class check (Whetstone, Sandy Sauce, unlocks, Knives Pack)")
	# the exact predicate the Knives Pack uses for both canShow() and generateBoxSelection()
	var in_pack: bool = res is KnifeTool or res is WhetstoneTool
	assert_true(in_pack, "Knives Pack filter")
	var picked := GetTools.getSomeFiltered(500, true, func(t: ToolRes) -> bool: return t is KnifeTool or t is WhetstoneTool)
	var ids: Array[String] = []
	for t in picked: ids.append(t.data.id)
	assert_has(ids, ID, "Knives Pack pool contains the Taquero Knife")
	var tool := TacoFixtures.tool (ID)
	assert_true(tool.data is KnifeTool, "toool.data is KnifeTool")
	assert_eq(tool.getState(KnifeTool.SHARPNESS, -1), 1, "starts at sharpness 1 like other knives")


func test_description_has_no_raw_key_and_no_placeholders() -> void:
	var tool := TacoFixtures.tool (ID)
	var raw: String = tool.data.description
	var text: String = tool.data.getDescription(tool )
	assert_false(text.contains(ID + "_DESC"), "no raw key: " + text)
	assert_false(text.contains("{SHARPNESS}") or text.contains("{TOTAL}"), "no unformatted placeholders: " + text)
	assert_true(tr(raw).contains("10"), "mentions the +10: " + tr(raw))
	# the game appends the Sharpness line itself
	var sharp_line: String = tr(T.TOOL_KNIFE_SHARPNESS_DESC).format({"SHARPNESS": "1"})
	assert_true(text.ends_with(sharp_line), "sharpness line appended by KnifeTool.getDescription: " + text)
	assert_eq(text, tr(raw) + "\n\n" + sharp_line, "getDescription is not overridden")


# ---------------------------------------------------------------- effect

func test_sharpness_2_gives_each_mexican_ingredient_plus_20_permanent() -> void:
	var knife := _knife(2)
	var m1 := _mex("CUCUMBER")
	var m2 := _mex("LETTUCE")
	var plain := TacoFixtures.ingredient("AVOCADO")
	var plain_before: float = plain.bonusScore

	var score := TacoFixtures.score([m1, m2, plain], [knife])

	# the knife's own events: pop on each Mexican ingredient with the +20 text, nothing for the vanilla one
	var pops := score.events_of(Event.Type.CARD_TEXT_POP)
	var expected_text := tr(POP_TEXT_KEY).format({"BONUS": UtilsNumbers.formatNumber(20)})
	var targets: Array = []
	for e in pops:
		if e.args["text"] == expected_text: targets.append(e.args["card_id"])
	targets.sort()
	var want: Array = [m1.instanceId, m2.instanceId]
	want.sort()
	assert_eq(targets, want, "+20 flavour pop on exactly the Mexican ingredients\n" + score.dump())
	assert_eq(score.events_for(Event.Type.CARD_TEXT_POP, plain).size(), 0, "nothing on the vanilla ingredient")
	assert_eq(score.events_of(Event.Type.SHAKE).size(), 2, "the knife shakes once per ingredient it affects")

	# not applied to the real items until the deferred events are played
	assert_eq(m1.bonusScore, 0.0)
	_play_deferred(score)
	assert_eq(m1.bonusScore, 20.0, "persisted on the real deck item")
	assert_eq(m2.bonusScore, 20.0, "persisted on the real deck item")
	assert_eq(plain.bonusScore, plain_before, "vanilla ingredient unchanged")


func test_bonus_counts_in_the_same_make() -> void:
	var m := _mex("CUCUMBER")
	var with_knife := TacoFixtures.score([m], [_knife(2)])
	var bubble_with := with_knife.bubble_value(m)
	TacoFixtures.start_run()
	var m2 := _mex("CUCUMBER")
	var without := TacoFixtures.score([m2])
	assert_eq(bubble_with - without.bubble_value(m2), 20.0, "the +20 shows in this make's bubble\n" + with_knife.dump())


func test_second_make_stacks_permanently() -> void:
	var m := _mex()
	var knife := _knife(2)
	_play_deferred(TacoFixtures.score([m], [knife]))
	_play_deferred(TacoFixtures.score([m], [knife]))
	assert_eq(m.bonusScore, 40.0)


func test_timing_before_any_ingredient_is_scored() -> void:
	var m := _mex()
	var score := TacoFixtures.score([m], [_knife(2)])
	var pop_index := -1
	var first_ing_effect := -1
	for i in score.events.size():
		var e: Event = score.events[i]
		if pop_index == -1 and e.type == Event.Type.CARD_TEXT_POP: pop_index = i
		if first_ing_effect == -1 and e.type == Event.Type.SHOW_SCORE_BUBBLE: first_ing_effect = i
	assert_gt(pop_index, -1)
	assert_gt(first_ing_effect, -1)
	assert_lt(pop_index, first_ing_effect, "same slot as vanilla knives: before ingredients are scored")


# ---------------------------------------------------------------- Whetstone

func test_whetstone_increases_sharpness() -> void:
	var knife := _knife(1)
	var stone := TacoFixtures.tool ("WHETSTONE")
	RunData.getData()._tools.assign([stone, knife] as Array[Tool])
	var events: Array[Event] = stone.data.executeOnRoundEnd(stone)
	assert_gt(events.size(), 0)
	assert_eq(knife.getState(KnifeTool.SHARPNESS, -1), 2, "Whetstone (+1) sharpened the Taquero Knife\n")


func test_fine_whetstone_increases_sharpness_by_2() -> void:
	var knife := _knife(1)
	var stone := TacoFixtures.tool ("FINE_WHETSTONE")
	RunData.getData()._tools.assign([stone, knife] as Array[Tool])
	stone.data.executeOnRoundEnd(stone)
	assert_eq(knife.getState(KnifeTool.SHARPNESS, -1), 3)


func test_sharpen_then_score_uses_the_new_sharpness() -> void:
	var knife := _knife(1)
	var stone := TacoFixtures.tool ("WHETSTONE")
	RunData.getData()._tools.assign([stone, knife] as Array[Tool])
	stone.data.executeOnRoundEnd(stone)
	var m := _mex()
	_play_deferred(TacoFixtures.score([m], [knife]))
	assert_eq(m.bonusScore, 20.0, "sharpness 2 after one Whetstone round")
