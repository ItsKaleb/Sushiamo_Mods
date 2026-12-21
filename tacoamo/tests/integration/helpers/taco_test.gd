class_name TacoTest
extends GutTest
## Optional base class for Tacoamo tests: `extends TacoTest` instead of `extends GutTest`.
## Adds a fresh seeded run before every test and a few assertions on `TacoScore`.
## If you override before_each()/after_each(), call `super()` first.

const _JalapenoRes := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/jalapeno_res.gd")


func before_each() -> void:
	TacoFixtures.start_run()


func after_each() -> void:
	TacoFixtures.end_run()
	_JalapenoRes.test_denominator_override = 0


## Makes every Jalapeno roll succeed (1 in 1, no RNG) until the end of the test, for tests that need a sure Spicy spread.
func force_jalapeno_spread() -> void:
	_JalapenoRes.test_denominator_override = 1


## Asserts that `score` has at least one effect matching the filters (see TacoScore.effects).
func assert_effect(score: TacoScore, type: int, amount: float = NAN, target: Variant = null, cause: Variant = null, msg: String = "") -> void:
	var n := score.count(type, amount, target, cause)
	if n > 0:
		pass_test("effect found" + (": " + msg if msg != "" else ""))
	else:
		fail_test("no %s effect (amount=%s, target=%s, cause=%s) %s\n%s" % [
			Event.Type.keys()[type], amount, _fmt(target), _fmt(cause), msg, score.dump()])


## Asserts that NO effect matches the filters.
func assert_no_effect(score: TacoScore, type: int, amount: float = NAN, target: Variant = null, cause: Variant = null, msg: String = "") -> void:
	var found := score.effects(type, amount, target, cause)
	if found.is_empty():
		pass_test("no such effect" + (": " + msg if msg != "" else ""))
	else:
		fail_test("unexpected %d %s effect(s) (amount=%s, target=%s, cause=%s) %s\n%s" % [
			found.size(), Event.Type.keys()[type], amount, _fmt(target), _fmt(cause), msg, score.dump()])


## Asserts exactly `expected` matching effects.
func assert_effect_count(score: TacoScore, expected: int, type: int, amount: float = NAN, target: Variant = null, cause: Variant = null, msg: String = "") -> void:
	var n := score.count(type, amount, target, cause)
	if n == expected:
		pass_test("effect count %d" % n)
	else:
		fail_test("expected %d %s effect(s) (amount=%s, target=%s, cause=%s) but found %d %s\n%s" % [
			expected, Event.Type.keys()[type], amount, _fmt(target), _fmt(cause), n, msg, score.dump()])


func _fmt(v: Variant) -> String:
	if v == null: return "any"
	if v is int: return str(v)
	return "#%d" % v.instanceId


## Puts `ings` plus `extra` Rice fillers in the master deck, so the pantry is above its minimum size and an
## ingredient that is used up can really be destroyed.
func fill_deck(ings: Array, extra: int = 8) -> void:
	var deck := RunData.getMasterDeck()
	for ing: Ingredient in ings:
		deck.append(ing)
	for i in extra:
		deck.append(TacoFixtures.ingredient("RICE"))


## Plays the DEFERRED events of `score` in order, like the events processor would (persistent changes, removals).
func play_deferred(score: TacoScore) -> void:
	for e in score.events_of(Event.Type.DEFERRED):
		e.args["callable"].call()


## The name and the shown description of ingredient `id` are translated: no raw key, every `{token}` parses.
func assert_ingredient_text_translated(id: String) -> void:
	var res: IngredientRes = GetIngredients.getById(id)
	assert_ne(tr(res.name), res.name, "%s name key is translated" % id)
	var desc: String = res.getDescription(TacoFixtures.ingredient(id))
	assert_ne(tr(res.description), res.description, "%s description key is translated" % id)
	assert_false(desc.contains(id), "%s: no raw key in %s" % [id, desc])
	assert_false(TextParser.parse(desc).contains("{"), "%s: all tokens parsed in %s" % [id, desc])
