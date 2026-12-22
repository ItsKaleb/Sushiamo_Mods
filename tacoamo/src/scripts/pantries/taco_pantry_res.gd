extends DeckRes

## Taco Pantry: a starting pantry made only of Tacoamo's Common Mexican ingredients. Locked until the
## player wins a service in which every sushi had only Mexican ingredients (scripts/unlocks/unlock_mexican_service_res.gd).
## `SushiaModContent.registerDeck` + `registerUnlockRequirement`, no script extension.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:TacoPantry"
const ID := "DECK_TACO_PANTRY"
const NAME_KEY := "DECK_TACO_PANTRY_NAME"       # "Taco Pantry" (11 characters)
const DESC_KEY := "DECK_TACO_PANTRY_DESC"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/pantries/taco_pantry.png"
const UnlockMexicanService := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_service_res.gd")

# --- Tunables ---
# Vanilla starter pantries hold 24 (Vegetarian) to 44 (Meat) cards, the Apprentice Pantry 38, and are about a
# quarter Bases, a quarter Wrappers and the rest Toppings, all Common. 36 cards, 9 / 9 / 18, Common only.
const POSITION := 6                              # vanilla: 0 Apprentice, 1 Daily, 2 Veg, 3 Meat, 4 Fish, 5 Quantum
const TINT := Color(0.84, 0.47, 0.24, 1.0)
const CONTENTS: Array = [                        # [ingredient id, count]
	["INGREDIENT_BLACK_BEANS", 6],               # Base (Common)
	["INGREDIENT_PINTO_BEANS", 3],
	["INGREDIENT_FLOUR_TORTILLA", 6],            # Wrapper (Common)
	["INGREDIENT_CORN_TORTILLA", 3],
	["INGREDIENT_PICO_DE_GALLO", 4],             # Vegetarian Topping (Common)
	["INGREDIENT_TOMATILLO", 7],                 # Vegetarian Topping (Common)
	["INGREDIENT_MINCE", 7],                     # Meat Topping (Common)
]


static func register() -> void:
	var deck: DeckRes = new()
	deck.id = ID
	deck.name = NAME_KEY
	deck.description = DESC_KEY
	deck.position = POSITION
	deck.tintColor = TINT
	deck.alreadyUnlocked = false           # locked until the requirement below is completed
	deck.notInDemo = true                  # like the vanilla unlockable pantries
	deck.icon = TacoUtils.loadIcon(ICON_PATH)
	SushiaModContent.registerDeck(deck)
	ModLoaderLog.info("Registered the %s pantry." % ID, LOG_NAME)
	# Sort order 10: the vanilla pantry requirements use 10 to 13.
	TacoUtils.registerUnlock(UnlockMexicanService.new(), UnlockMexicanService.ID, deck, NAME_KEY, UnlockMexicanService.DESC_KEY, 10, false)


func _getItemsConfig() -> Array:
	var items: Array = []
	for entry: Array in CONTENTS:
		items.append([entry[0], ResourcesDB.standardQualityRes, entry[1]])
	return items


## Keeps the start choice (pick 1 of 3 ingredients at the start of a run) Mexican too, the same way the vanilla
## Vegetarian Pantry bans meat and fish there: every ingredient without the MEXICAN type is banned.
func getBannedIngredientsForStartChoice() -> Array[IngredientRes]:
	var banned: Array[IngredientRes] = []
	# includeUndiscovered/includeLocked: ban robustly, whatever the player has discovered so far.
	for ing: IngredientRes in GetIngredients.getAll(true, true):
		var mexican := ing.types.any(func(t: IngredientTypeRes) -> bool: return t.id == TacoUtils.MEXICAN_TYPE_ID)
		if not mexican:
			banned.append(ing)
	return banned
