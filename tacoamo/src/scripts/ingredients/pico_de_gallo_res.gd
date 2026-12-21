extends IngredientRes

## Pico de Gallo: +10 flavour (to self) and +1 hype per other Vegetarian ingredient in the make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_PICO_DE_GALLO"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/pico_de_gallo_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/pico_de_gallo.png"

## Font size of the name on the ingredient CARD only (scripts/common/taco_card_names.gd); the full name does not fit at the default 7.
@export var card_name_font_size: int = 6

# --- Tunables ---
const BASE_FLAVOUR := 12
const FLAVOUR_PER_VEGETARIAN := 10
const HYPE_PER_VEGETARIAN := 1


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.COMMON, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func executeOnIngredient(me: Ingredient, allIngredients: Array[Ingredient]) -> Array[Event]:
	var events: Array[Event] = []
	for veg: Ingredient in TacoUtils.filterOthers(allIngredients, me, TacoUtils.isVegetarian):
		events.append_array(EzCardEvent.addIngFlavour(FLAVOUR_PER_VEGETARIAN).to(me).becauseOf(veg).build())
		events.append_array(EzCardEvent.addGlobalHype(HYPE_PER_VEGETARIAN).to(me).becauseOf(veg).build())
	return events
