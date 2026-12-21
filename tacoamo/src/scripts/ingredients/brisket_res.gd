extends IngredientRes

## Brisket: x2.5 flavour to every other Meat ingredient in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_BRISKET"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/brisket_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/brisket.png"

# --- Tunables ---
const BASE_FLAVOUR := 25
const MEAT_MULT := 2.5


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.MEAT, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func executeOnOtherIngredient(me: Ingredient, target: Ingredient, _allIngredients: Array[Ingredient]) -> Array[Event]:
	if target.instanceId == me.instanceId or not TacoUtils.isMeat(target):
		return []
	return EzCardEvent.multIngFlavour(MEAT_MULT).to(target).becauseOf(me).build()
