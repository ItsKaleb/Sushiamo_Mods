extends IngredientRes

## Refried Beans: each Topping in the make has a 1 in 2 chance to retrigger once.
## Vanilla ingredients cannot retrigger other ingredients (only tools and a modifier on the retriggered ingredient can),
## so the beans EMULATE a retrigger from `executeOnOtherIngredient`, which vanilla calls on the beans once per scoring
## pass of every other ingredient. The first time it is asked about a Topping in a make it rolls (1 in 2, dice on the
## beans) and, on a success, returns a replay of that Topping's scoring: "Retrigger!" on the beans, a pop of the Topping
## and then (see `_replay`) its base flavour again and the additive effects the Topping, its modifiers, the tools and the
## other ingredients have on it.
## A marker on the Topping's scoring clone makes it exactly one roll per Topping per make: later passes (the Topping
## retriggered by something else) and retriggers of the beans themselves (Salty, Seasoned, tools) roll nothing, and
## nothing chains. The beans never retrigger themselves, other beans, or non-Toppings.
##
## DIFFERENCES FROM A REAL RETRIGGER (all by design): the replay goes into the Topping's ONE bubble instead of a second
## one, so the Topping's own flavour multipliers and its quality multiplier apply once to the combined total (the same
## total as two real passes); flavour multiplier / set events are therefore left out of the replay. Hype multipliers are
## replayed as they are, in the Topping's flavour phase. Not replayed: modifier `executeOnScoring` effects, retriggers of
## those outbound effects by their own sources, other Refried Beans, and the "disabled" state a boss gives tools in this
## make (the replay builds its tools from the run's tools, which cannot see that).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_REFRIED_BEANS"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/refried_beans.png"

## Font size of the name on the ingredient CARD only (scripts/common/taco_card_names.gd); the full name does not fit at the default 7.
@export var card_name_font_size: int = 6

# --- Tunables ---
const BASE_FLAVOUR := 10
const RETRIGGER_DENOMINATOR := 2 ## 1 in N chance per Topping
## With more toppings than this the dice animation is the fast one.
const FAST_DICE_ABOVE_TOPPINGS := 3
## Key (+ the beans' instance id) of the marker "this Topping already got its roll" on the Topping's scoring clone.
const STATE_ROLLED_PREFIX := "refried_rolled_"


static func register() -> void:
	TacoUtils.registerIngredient(new(), ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.BASE])


####################
# Ingredient Logic #
####################

## Vanilla hook: `me` is the beans' scoring clone, `target` the clone of the ingredient being scored (never `me`).
## Nothing at all (no dice, no events) for anything but the first pass of a Topping.
func executeOnOtherIngredient(me: Ingredient, target: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isTopping(target):
		return []
	var rolledKey: String = STATE_ROLLED_PREFIX + str(me.instanceId)
	if target.state.get(rolledKey, false):
		return []
	target.state[rolledKey] = true   # on the scoring clone only: gone with it when the make is over

	var success: bool = TacoUtils.randomChance(RETRIGGER_DENOMINATOR)
	var events: Array[Event] = [Event.shake(me.instanceId)]
	if _toppingCount(allIngredients) > FAST_DICE_ABOVE_TOPPINGS:
		events.append(Event.diceCheckFast(me.instanceId, success, RETRIGGER_DENOMINATOR))
	else:
		events.append(Event.diceCheck(me.instanceId, success, RETRIGGER_DENOMINATOR))
	if not success:
		return events

	# The same three events vanilla plays for every retrigger (minus the bubble shift: see the header).
	events.append(Event.cardTextShake(me.instanceId, Tr.tra(T.COMMON_RETRIGGER), SoundLib.Sound.RETRIGGER))
	events.append(Event.pop(target.instanceId))
	events.append(Event.pause())
	events.append_array(_replay(me, target, allIngredients))
	events.append(Event.pause())
	return events


## The second scoring pass of `target`, as events for its existing bubble: what tools do when an ingredient is
## retriggered, the base flavour again (this event also keeps the whole bundle in vanilla's first, flavour-adding phase,
## so it plays before the Topping's multipliers), then the effects of the Topping's res, its modifiers, the tools and the
## other enabled ingredients (not Refried Beans) on it, without their flavour multipliers.
func _replay(me: Ingredient, target: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	var tools: Array[Tool] = _toolClones()
	var events: Array[Event] = []
	for tool: Tool in tools:
		events.append_array(tool.executeOnIngredientRetriggered(target))
	events.append_array(EzCardEvent.addIngFlavour(int(target.getBaseFlavourWithBonus())).to(target).becauseOf(me).build())
	events.append_array(_withoutFlavourMultipliers(target.data.executeOnIngredient(target, allIngredients)))
	for mod: Modifier in target.modifiers:
		events.append_array(_withoutFlavourMultipliers(mod.executeOnIngredient(target, allIngredients)))
	for tool: Tool in tools:
		events.append_array(_withoutFlavourMultipliers(tool.executeOnIngredientScoring(target, allIngredients)))
	for other: Ingredient in allIngredients:
		if other.instanceId == target.instanceId or other.isDisabled or other.data.get_script() == get_script():
			continue
		events.append_array(_withoutFlavourMultipliers(other.data.executeOnOtherIngredient(other, target, allIngredients)))
	return events


## `events` without the ingredient-flavour multiply and set events, and without the synergy line that announces one.
static func _withoutFlavourMultipliers(events: Array[Event]) -> Array[Event]:
	var out: Array[Event] = []
	for e: Event in events:
		if e.type == Event.Type.MULT_ING_FLAVOUR or e.type == Event.Type.SET_ING_FLAVOUR:
			if not out.is_empty() and out[-1].type == Event.Type.SYNERGY_EFFECT and out[-1].args.get("target_bubble", false):
				out.pop_back()
			continue
		out.append(e)
	return out


## Fresh scoring clones of the run's tools, made like `ScoringCalculator.calculate` makes them, so that asking them for
## effects never changes the real tools.
static func _toolClones() -> Array[Tool]:
	var out: Array[Tool] = []
	for tool: Tool in RunData.getTools():
		var clone: Tool = tool.duplicate()
		clone.instanceId = tool.instanceId
		clone.realItem = tool
		clone.state = tool.state.duplicate(true)
		out.append(clone)
	return out


func _toppingCount(allIngredients: Array[Ingredient]) -> int:
	return allIngredients.filter(func(ing: Ingredient) -> bool: return not ing.isDisabled and TacoUtils.isTopping(ing)).size()
