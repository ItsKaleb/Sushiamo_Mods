extends IngredientRes

## Jalapeno: base flavour 150. AFTER scoring (vanilla's `executeIngredientAfterScoring`, no Tacoamo hook needed) each
## ADJACENT ingredient (the one right before and the one right after it in plate order, same indexing as vanilla
## Eel/Squid/Mutated, see TacoUtils.adjacent) that holds no modifier (it never overwrites) has a 1 in 2 chance to get
## the vanilla Spicy modifier: one independent seeded roll (with a dice animation) per such neighbour. The new Spicy
## therefore first counts in the NEXT make. Destroyed after 3 makes (the spread runs before the use is counted, so the
## last make still spreads).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_JALAPENO"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/jalapeno.png"

# --- Tunables ---
const BASE_FLAVOUR := 150
const MAX_USES := 3
const STATE_USES := "USES"
const MSG_USED_UP := "INGREDIENT_JALAPENO_MSG_USED_UP"
const MODIFIER_NAME_KEY := "MODIFIER_SPICY_NAME"
const SPICY_DENOMINATOR := 2 ## 1 in N chance per eligible neighbour

## TESTS ONLY: when > 0 it replaces SPICY_DENOMINATOR (1 = every eligible neighbour always turns Spicy, no RNG used).
## Never set by the mod itself; TacoTest resets it after every test.
static var test_denominator_override: int = 0


static func register() -> void:
	TacoUtils.registerIngredient(new(), ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func getDescription(me: Ingredient) -> String:
	var used: int = int(me.getState(STATE_USES, 0))
	return tr(description).format({"USES_LEFT": maxi(MAX_USES - used, 0)})


func executeIngredientAfterScoring(me: Ingredient, all: Array[Ingredient]) -> Array[Event]:
	var events := spreadSpicy(me, all)
	events.append_array(TacoUtils.tickUses(me, MAX_USES, STATE_USES, MSG_USED_UP))
	return events


## Once per make, after scoring. Every adjacent ingredient (plate order +/- 1; a disabled neighbour still counts as
## adjacent, like Mutated) that can receive Spicy gets one 1 in 2 roll (seeded RNG, left neighbour first) and turns Spicy
## on a success. No neighbour can receive Spicy: no roll, no events.
func spreadSpicy(me: Ingredient, all: Array[Ingredient]) -> Array[Event]:
	var targets := TacoUtils.adjacent(all, me).filter(_canReceiveSpicy)
	if targets.is_empty():
		return []
	var spicy: Modifier = GetModifiers.getById(TacoUtils.SPICY_MODIFIER_ID)
	var denominator: int = test_denominator_override if test_denominator_override > 0 else SPICY_DENOMINATOR
	var events: Array[Event] = [Event.shake(me.instanceId)]
	for target: Ingredient in targets:
		var success: bool = TacoUtils.randomChance(denominator)
		events.append(Event.diceCheck(me.instanceId, success, denominator))
		if not success:
			continue
		events.append(Event.synergyEffect([me.instanceId] as Array[int], target.instanceId, spicy.color, false))
		events.append(EzChangeItem.change(target, func(i: Ingredient) -> void:
			i.addModifier(spicy)))
		var text: String = "{st:SPICY}%s!{}" % TranslationServer.translate(MODIFIER_NAME_KEY)
		events.append(Event.cardTextShake(target.instanceId, text, SoundLib.Sound.MECHANISM))
	events.append(Event.pause())
	return events


## Never overwrites another modifier (like vanilla Mutated in single-modifier decks); in multi-modifier decks Spicy
## is added alongside.
static func _canReceiveSpicy(ing: Ingredient) -> bool:
	return not TacoUtils.isSpicyOrExtraSpicy(ing) and (RunData.isMultiModifierEnabled() or not ing.hasModifier())
