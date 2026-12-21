extends DisposableSauceRes

## Salsa Verde: single-use sauce, gives +60 permanent flavour to exactly 1 selected deck ingredient.

const LOG_NAME := "ItsKaleb-Tacoamo:SalsaVerde"
const ID := "SAUCE_SALSA_VERDE"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/sauces/salsa_verde_res.gd"
# Vanilla generic sachet art: the card prints the sauce name on it and tints it with helperTint.
# load() of the game's own imported texture keeps its resource_path, which is what the card checks for "sachet_blank".
const SACHET_PATH := "res://resources/sauces/assets/sachet_blank.png"

# --- Tunables ---
const PRICE := 7
const PERMANENT_FLAVOUR := 60
const HELPER_TINT := Color(0.3, 0.62, 0.22, 1.0)

static func register() -> void:
	var res: SauceRes = load(RES_PATH).new()
	res.id = ID
	res.name = ID + "_NAME"
	res.description = ID + "_DESC"
	res.basePrice = PRICE
	res.rarity = Rarity.Type.UNCOMMON
	res.alreadyUnlocked = true
	res.targetType = SauceRes.TargetCategory.INGREDIENTS
	res.helperTint = HELPER_TINT
	res.icon = load(SACHET_PATH)
	SushiaModContent.registerSauce(res)
	ModLoaderLog.info("Registered the %s sauce." % ID, LOG_NAME)

###############
# Sauce Logic #
###############

func requiresSelection() -> bool:
	return true

func canUse(_me: Sauce, _ingredients: Array[Ingredient] = [], selected: Array[Ingredient] = []) -> bool:
	return selected.size() == 1

func executeUse(me: Sauce, _ingredients: Array[Ingredient] = [], selected: Array[Ingredient] = []) -> Array[Event]:
	if selected.size() != 1:
		return [Event.sauceUseAborted()]
	# Sauces act on the real deck ingredients (no clone), like vanilla Unagi Sauce.
	var target: Ingredient = selected[0]
	var events: Array[Event] = []
	events.append(Event.pop(me.instanceId))
	events.append(Event.pause())
	events.append(Event.deferred(func() -> void:
		target.bonusScore += PERMANENT_FLAVOUR
	))
	events.append(Event.cardTextPop(target.instanceId, tr(T.TOOL_KNIFE_MSG_FLAVOUR_BONUS).format({"BONUS": UtilsNumbers.formatNumber(PERMANENT_FLAVOUR)}), SoundLib.Sound.FLAVOUR_ADD))
	return events
