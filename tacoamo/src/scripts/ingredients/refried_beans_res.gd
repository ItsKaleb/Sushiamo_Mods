extends IngredientRes

## Refried Beans: each Topping in the make has a 1 in 2 chance to retrigger once.
## Uses the Tacoamo scoring hook `tacoShouldRetrigger`, because vanilla ingredients cannot retrigger other
## ingredients. The hook is asked once per (topping, retrigger count) per make, so there is exactly one roll per
## topping; it only rolls for count 0, so retriggered toppings (and the beans themselves being retriggered by
## Salty, Seasoned or tools) never add rolls and nothing chains. The beans never retrigger themselves, other
## beans, or non-Toppings.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_REFRIED_BEANS"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/refried_beans_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/refried_beans.png"

## Font size of the name on the ingredient CARD only (scripts/common/taco_card_names.gd); the full name does not fit at the default 7.
@export var card_name_font_size: int = 6

# --- Tunables ---
const BASE_FLAVOUR := 10
const RETRIGGER_DENOMINATOR := 2 ## 1 in N chance per Topping
## With more toppings than this the dice animation is the fast one.
const FAST_DICE_ABOVE_TOPPINGS := 3


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.BASE])


####################
# Ingredient Logic #
####################

## Tacoamo hook (not a vanilla one): called by the scoring extension through a hidden proxy tool.
## One roll per Topping (count 0 only); the beans shake before it. No dice, no events, for anything else.
func tacoShouldRetrigger(me: Ingredient, ingredient: Ingredient, retriggerCount: int, allIngredients: Array[Ingredient]) -> ShouldRetrigger:
	if retriggerCount > 0 or ingredient.instanceId == me.instanceId or ingredient.isDisabled:
		return ShouldRetrigger.no()
	if not TacoUtils.isTopping(ingredient):
		return ShouldRetrigger.no()

	var success: bool = TacoUtils.randomChance(RETRIGGER_DENOMINATOR)
	var events: Array[Event] = [Event.shake(me.instanceId)]
	if _toppingCount(allIngredients) > FAST_DICE_ABOVE_TOPPINGS:
		events.append(Event.diceCheckFast(me.instanceId, success, RETRIGGER_DENOMINATOR))
	else:
		events.append(Event.diceCheck(me.instanceId, success, RETRIGGER_DENOMINATOR))
	return ShouldRetrigger.yesWith(events) if success else ShouldRetrigger.noWith(events)


func _toppingCount(allIngredients: Array[Ingredient]) -> int:
	var n: int = 0
	for ing: Ingredient in allIngredients:
		if not ing.isDisabled and TacoUtils.isTopping(ing):
			n += 1
	return n
