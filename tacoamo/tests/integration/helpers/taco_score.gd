class_name TacoScore
extends RefCounted
## Result of `TacoFixtures.score(...)` with a small query API over the `Event`s that
## `ScoringCalculator.calculate` produced. See .github/TEST.md.
##
## Terminology: an *effect* is an event that carries an amount for a card: ADD_ING_FLAVOUR,
## MULT_ING_FLAVOUR, SET_ING_FLAVOUR, ADD_GLOBAL_FLAVOUR, MULT_GLOBAL_FLAVOUR, ADD_HYPE, MULT_HYPE,
## ADD_MONEY_FROM_CARD, SHOW_SCORE_BUBBLE (the start value of an ingredient bubble).
## Its *target* is the event's `card_id` (the card the effect is shown on, the `.to(me)` of EzCardEvent).
## Its *causes* are the `from_ids` of the SYNERGY_EFFECT event that directly precedes it
## (the `.becauseOf(other)` of EzCardEvent); empty if there was none.
##
## Filter arguments (all optional, `null`/default = "any"):
##   type:   Event.Type value (int); -1 = any effect type
##   amount: float, compared with is_equal_approx; NAN = any
##   target: instanceId (int) or an Ingredient/Tool/Sauce
##   cause:  instanceId (int) or an Ingredient/Tool/Sauce; matches if it is one of the causes

var result: ScoreResult
var events: Array[Event]
## The (original, not cloned) items that were scored.
var ingredients: Array[Ingredient]
var tools: Array[Tool]
var sauces: Array[Sauce]

const _EFFECT_TYPES: Array = [
	Event.Type.ADD_ING_FLAVOUR, Event.Type.MULT_ING_FLAVOUR, Event.Type.SET_ING_FLAVOUR,
	Event.Type.ADD_GLOBAL_FLAVOUR, Event.Type.MULT_GLOBAL_FLAVOUR,
	Event.Type.ADD_HYPE, Event.Type.MULT_HYPE,
	Event.Type.ADD_MONEY_FROM_CARD, Event.Type.SHOW_SCORE_BUBBLE,
]


func _init(p_result: ScoreResult, p_ings: Array[Ingredient] = [], p_tools: Array[Tool] = [], p_sauces: Array[Sauce] = []) -> void:
	result = p_result
	events = p_result.scoringEvents
	ingredients = p_ings
	tools = p_tools
	sauces = p_sauces


## All effects matching the filters, in event order. Each entry is a Dictionary:
## `{event: Event, index: int, type: int, amount: float, target: int, causes: Array[int]}`.
func effects(type: int = -1, amount: float = NAN, target: Variant = null, cause: Variant = null) -> Array[Dictionary]:
	var want_target: Variant = _id_of(target)
	var want_cause: Variant = _id_of(cause)
	var out: Array[Dictionary] = []
	for i in events.size():
		var e := events[i]
		if not _EFFECT_TYPES.has(e.type): continue
		if type != -1 and e.type != type: continue
		var amt := float(e.args.get("amount", 0.0))
		if not is_nan(amount) and not is_equal_approx(amt, amount): continue
		var tgt := int(e.args.get("card_id", -1))
		if want_target != null and tgt != want_target: continue
		var causes := _causes_of(i, tgt)
		if want_cause != null and not causes.has(want_cause): continue
		out.append({"event": e, "index": i, "type": e.type, "amount": amt, "target": tgt, "causes": causes})
	return out


## Number of matching effects.
func count(type: int = -1, amount: float = NAN, target: Variant = null, cause: Variant = null) -> int:
	return effects(type, amount, target, cause).size()


## True if at least one effect matches.
func has(type: int = -1, amount: float = NAN, target: Variant = null, cause: Variant = null) -> bool:
	return count(type, amount, target, cause) > 0


## Sum of the `amount` of the matching effects (for ADD_* types; meaningless for MULT_*).
func total(type: int, target: Variant = null, cause: Variant = null) -> float:
	var sum := 0.0
	for fx in effects(type, NAN, target, cause):
		sum += fx["amount"]
	return sum


## Amounts of the matching effects, in event order.
func amounts(type: int = -1, target: Variant = null, cause: Variant = null) -> Array[float]:
	var out: Array[float] = []
	for fx in effects(type, NAN, target, cause):
		out.append(fx["amount"])
	return out


## All raw events of one `Event.Type` (any kind, e.g. DESTROY_CARD, DEFERRED, DICE_ROLL_CHECK ...).
func events_of(type: int) -> Array[Event]:
	var out: Array[Event] = []
	for e in events:
		if e.type == type: out.append(e)
	return out


## Raw events of `type` whose `args.card_id` is `target`.
func events_for(type: int, target: Variant) -> Array[Event]:
	var want: Variant = _id_of(target)
	var out: Array[Event] = []
	for e in events:
		if e.type == type and e.args.get("card_id", -1) == want: out.append(e)
	return out


## Index of the first matching effect in `events`, -1 if none. Handy for ordering assertions.
func first_index(type: int = -1, amount: float = NAN, target: Variant = null, cause: Variant = null) -> int:
	var found := effects(type, amount, target, cause)
	return -1 if found.is_empty() else found[0]["index"]


## The ingredient bubble value after each scoring pass (the first pass, then one per retrigger) of
## `target`: starts from SHOW_SCORE_BUBBLE and applies SET/ADD/MULT_ING_FLAVOUR events for that card.
## The standard-quality multiplier event is applied like any other MULT.
func bubble_values(target: Variant) -> Array[float]:
	var id: Variant = _id_of(target)
	var out: Array[float] = []
	var current := NAN
	for e in events:
		if e.args.get("card_id", -1) != id: continue
		match e.type:
			Event.Type.SHOW_SCORE_BUBBLE:
				if not is_nan(current): out.append(current)
				current = float(e.args["amount"])
			Event.Type.SET_ING_FLAVOUR:
				current = float(e.args["amount"])
			Event.Type.ADD_ING_FLAVOUR:
				current += float(e.args["amount"])
			Event.Type.MULT_ING_FLAVOUR:
				current *= float(e.args["amount"])
	if not is_nan(current): out.append(current)
	return out


## Final bubble value of `target` (last scoring pass), NAN if it was never scored.
func bubble_value(target: Variant) -> float:
	var vals := bubble_values(target)
	return NAN if vals.is_empty() else vals[vals.size() - 1]


## Retriggers: each entry `{source: int, target: int, index: int}` for a "Retrigger" card text on
## `source` followed by a POP of `target`. Filters accept ids or items; null = any.
func retriggers(target: Variant = null, source: Variant = null) -> Array[Dictionary]:
	var want_t: Variant = _id_of(target)
	var want_s: Variant = _id_of(source)
	var text := Tr.tra(T.COMMON_RETRIGGER)
	var out: Array[Dictionary] = []
	for i in events.size():
		var e := events[i]
		if e.type != Event.Type.CARD_TEXT_SHAKE or e.args.get("text", "") != text: continue
		# The POP of the retriggered ingredient follows (possibly after the shake only).
		for j in range(i + 1, mini(i + 3, events.size())):
			if events[j].type == Event.Type.POP:
				var src: int = e.args["card_id"]
				var tgt: int = events[j].args["card_id"]
				if (want_t == null or tgt == want_t) and (want_s == null or src == want_s):
					out.append({"source": src, "target": tgt, "index": i})
				break
	return out


## Multi-line human readable dump of the events (pauses and sound events omitted). Use it in assert
## messages: `assert_true(score.has(...), score.dump())`.
func dump() -> String:
	var lines: PackedStringArray = []
	for i in events.size():
		var e := events[i]
		if e.type == Event.Type.PAUSE or e.type == Event.Type.PAUSE_MS or e.type == Event.Type.PLAY_SOUND: continue
		var parts: PackedStringArray = []
		for k in e.args:
			if k == "text" or k == "sound" or k == "callable": continue
			parts.append("%s=%s" % [k, e.args[k]])
		lines.append("  [%d] %s %s" % [i, Event.Type.keys()[e.type], " ".join(parts)])
	return "events:\n" + "\n".join(lines)


func _causes_of(index: int, target_id: int) -> Array[int]:
	var causes: Array[int] = []
	if index > 0:
		var prev := events[index - 1]
		if prev.type == Event.Type.SYNERGY_EFFECT and prev.args.get("to_id", -2) == target_id:
			for id: int in prev.args.get("from_ids", []):
				causes.append(id)
	return causes


static func _id_of(v: Variant) -> Variant:
	if v == null: return null
	if v is int: return v
	return v.instanceId
