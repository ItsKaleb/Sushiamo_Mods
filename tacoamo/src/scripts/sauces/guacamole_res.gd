extends ReusableSauceRes

## Guacamole: reusable (once per service). The next make gives +50 global flavour per Mexican ingredient (one addition from the sauce, no per-ingredient bubbles).

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const LOG_NAME := "ItsKaleb-Tacoamo:Guacamole"
const ID := "SAUCE_GUACAMOLE"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/guacamole_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/sauces/guacamole.png"

# --- Tunables ---
const PRICE := 6
const MEXICAN_BONUS := 50
const COOLDOWN := 1

static func register() -> void:
	var res: ReusableSauceRes = load(RES_PATH).new()
	res.id = ID
	res.name = ID + "_NAME"
	res.description = ID + "_DESC"
	res.basePrice = PRICE
	res.rarity = Rarity.Type.UNCOMMON
	res.alreadyUnlocked = true
	res.targetType = SauceRes.TargetCategory.ROUND
	res.cooldown = COOLDOWN
	res.icon = TacoUtils.loadIcon(ICON_PATH)
	SushiaModContent.registerSauce(res)
	ModLoaderLog.info("Registered the %s sauce." % ID, LOG_NAME)

###############
# Sauce Logic #
###############

func requiresSelection() -> bool:
	return false

func usesPendingScoringEffect() -> bool:
	return true

# Vanilla pending-flag pattern (Soy Sauce, Mayo): arm the effect; Sauce.executeOnScoring clears it after the make.
func executeUse(me: Sauce, _ingredients: Array[Ingredient] = [], _selected: Array[Ingredient] = []) -> Array[Event]:
	me.hasPendingScoringEffect = true
	return [Event.cardTextPop(me.instanceId, tr(T.SAUCE_MSG_ACTIVATED), SoundLib.Sound.MECHANISM)]

# Like Mayo and the Polished edition: one global flavour addition from the sauce, +50 per Mexican ingredient in the make.
# Sauce.executeOnScoring calls this twice (and clears the pending flag afterwards) when the sauce is Bottomless.
func executeOnScoring(me: Sauce, all_ingredients: Array[Ingredient]) -> Array[Event]:
	if not me.hasPendingScoringEffect:
		return []
	var count := 0
	for ingredient in all_ingredients:
		if not ingredient.isDisabled and TacoUtils.isMexican(ingredient):
			count += 1
	if count == 0:
		return []
	return EzCardEvent.addGlobalFlavour(MEXICAN_BONUS * count).to(me).build()
