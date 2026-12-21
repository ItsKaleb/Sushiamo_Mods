class_name TacoUnit
extends GutTest
## Base class for the Tacoamo UNIT tests (`tests/unit/`): `extends TacoUnit`.
##
## Unit tests call ONE function of ONE mod script directly and check what it returns: no ScoringCalculator, no
## proxies, no event playback (the integration tests in `tests/integration/` cover those paths). Content scripts are
## instantiated fresh with `Script.new()` instead of being looked up in the registry, and ingredients are built on a
## bare `IngredientRes` whose types come from `additionalTypes`, so a test controls every input.
##
## A minimal seeded run is started before every test (the seeded RNG and a few `RunData` reads need one) and
## dropped after it. If you override before_each()/after_each(), call `super()` first.

var _next_id: int = 1


func before_each() -> void:
	TacoFixtures.start_run()
	_next_id = 1


func after_each() -> void:
	TacoFixtures.end_run()


# --- builders ----------------------------------------------------------------------------------------------------

## An Ingredient on a bare IngredientRes (no types of its own), with `types` as additional type ids.
func ing(types: Array = [], modifier_ids: Array = []) -> Ingredient:
	return ing_of(IngredientRes.new(), types, modifier_ids)


## An Ingredient whose data is `res` (e.g. a fresh `JalapenoRes.new()`), plus extra type ids and modifiers.
## `res.initializeState` runs, as in the game.
func ing_of(res: IngredientRes, types: Array = [], modifier_ids: Array = []) -> Ingredient:
	var i := Ingredient.new(res)
	i.instanceId = _new_id()
	for t: String in types:
		i.additionalTypes.append(t)
	for m: String in modifier_ids:
		i.modifiers.append(modifier(m))
	return i


## A bare Modifier with only an id (enough for every `hasModifierId` check).
func modifier(id: String) -> Modifier:
	var m := Modifier.new()
	m.id = id
	return m


## A Tool instance for `res` with a sequential id.
func tool_of(res: ToolRes) -> Tool:
	var t := Tool.new(res)
	t.instanceId = _new_id()
	return t


## A Sauce instance for `res` (its own `createInstance()`, so the real subclass) with a sequential id.
func sauce_of(res: SauceRes) -> Sauce:
	var s: Sauce = res.createInstance()
	s.instanceId = _new_id()
	return s


## The typed array the game's hooks take.
func arr(items: Array) -> Array[Ingredient]:
	var out: Array[Ingredient] = []
	out.assign(items)
	return out


## A scoring clone of `real`, set up like ScoringCalculator does (same id, `realItem` link, copied state).
func clone(real: Ingredient) -> Ingredient:
	var c: Ingredient = real.duplicate()
	c.instanceId = real.instanceId
	c.realItem = real
	c.state = real.state.duplicate(true)
	c.modifiers = real.modifiers.duplicate()
	return c


func _new_id() -> int:
	var id := _next_id
	_next_id += 1
	return id


# --- event inspection --------------------------------------------------------------------------------------------

## The Event.Type of every event, in order.
func types_of(events: Array) -> Array:
	var out: Array = []
	for e: Event in events:
		out.append(e.type)
	return out


## The events of one type, in order.
func of_type(events: Array, type: Event.Type) -> Array[Event]:
	var out: Array[Event] = []
	for e: Event in events:
		if e.type == type: out.append(e)
	return out


## The single event of `type` (fails the test if there is not exactly one).
func one(events: Array, type: Event.Type) -> Event:
	var found := of_type(events, type)
	assert_eq(found.size(), 1, "exactly one %s event in %s" % [Event.Type.keys()[type], _names(events)])
	return found[0] if found.size() > 0 else null


## Plays the DEFERRED events in order, like the events processor would.
func play_deferred(events: Array) -> void:
	for e: Event in events:
		if e.type == Event.Type.DEFERRED:
			e.args["callable"].call()


## "SHAKE, PAUSE, ..." for assert messages.
func _names(events: Array) -> String:
	var parts: PackedStringArray = []
	for e: Event in events:
		parts.append(Event.Type.keys()[e.type])
	return ", ".join(parts)


## Asserts `events` is an ADD/MULT effect built by EzCardEvent: an optional SYNERGY_EFFECT from `from_id`, then the
## effect of `type` with `amount` on `target_id`. `from_id` < 0 means "no synergy line expected".
func assert_ez_effect(events: Array, type: Event.Type, amount: float, target_id: int, from_id: int = -1) -> void:
	var expected: Array = [type] if from_id < 0 else [Event.Type.SYNERGY_EFFECT, type]
	assert_eq(types_of(events), expected, "event shape: %s" % _names(events))
	if types_of(events) != expected: return
	var effect: Event = events[events.size() - 1]
	assert_eq(effect.args["card_id"], target_id, "effect target")
	assert_almost_eq(float(effect.args["amount"]), amount, 0.0001, "effect amount")
	if from_id >= 0:
		var syn: Event = events[0]
		assert_eq(syn.args["from_ids"], [from_id], "synergy source")
		assert_eq(syn.args["to_id"], target_id, "synergy target")
