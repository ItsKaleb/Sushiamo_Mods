extends IngredientRes

## Lime Wedge: base flavour 150 and +2 hype every time it is scored; destroyed after 5 makes.
## Uses are counted once per make (executeIngredientAfterScoring is not re-run on retrigger).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_LIME_WEDGE"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/lime_wedge_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/lime_wedge.png"

## Font size of the name on the ingredient CARD only (scripts/common/taco_card_names.gd); the full name does not fit at the default 7.
@export var card_name_font_size: int = 6

# --- Tunables ---
const BASE_FLAVOUR := 150
const HYPE_BONUS := 2
const MAX_USES := 5
const STATE_USES := "USES"
const MSG_USED_UP := "INGREDIENT_LIME_WEDGE_MSG_USED_UP"


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.UNCOMMON, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func initializeState(me: Ingredient) -> void:
	me.state[STATE_USES] = 0


func getDescription(me: Ingredient) -> String:
	var used: int = int(me.getState(STATE_USES, 0))
	return tr(description).format({"USES_LEFT": maxi(MAX_USES - used, 0)})


func executeOnIngredient(me: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
	return EzCardEvent.addGlobalHype(HYPE_BONUS).to(me).build()


func executeIngredientAfterScoring(me: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
	return TacoUtils.tickUses(me, MAX_USES, STATE_USES, MSG_USED_UP)
