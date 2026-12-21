extends IngredientRes

## Habanero: base flavour 250. At the start of scoring (the same hook and timing as the Jalapeno) it changes every
## ADJACENT ingredient (plate order +/- 1, see TacoUtils.adjacent) that holds the vanilla Spicy modifier into this mod's
## Extra Spicy. Ingredients without Spicy (including ones that already have Extra Spicy) are untouched. The change is
## permanent (EzChangeItem) and applies to the make's clones at once, so Extra Spicy's +5 hype (instead of Spicy's +3)
## counts in the same make. Destroyed after 5 makes.
## ORDER DEPENDENCE: the hooks of one make run in plate order (left to right). A Jalapeno LEFT of the Habanero gives a
## shared neighbour Spicy first, and the Habanero then upgrades it in the same make. A Jalapeno RIGHT of the Habanero
## acts later, so the neighbour only becomes Spicy this make and is upgraded in the next make.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")
const ID := "INGREDIENT_HABANERO"
const RES_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/scripts/ingredients/habanero_res.gd"
const ICON_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/assets/ingredients/habanero.png"

# --- Tunables ---
const BASE_FLAVOUR := 250
const MAX_USES := 5
const STATE_USES := "USES"
const MSG_USED_UP := "INGREDIENT_HABANERO_MSG_USED_UP"
const MODIFIER_NAME_KEY := "MODIFIER_EXTRA_SPICY_NAME"


static func register() -> void:
	TacoUtils.registerIngredient(RES_PATH, ID, BASE_FLAVOUR, Rarity.Type.RARE, ICON_PATH, [IdDB.IngredientTypeID.VEGETARIAN, IdDB.IngredientTypeID.TOPPING])


####################
# Ingredient Logic #
####################

func initializeState(me: Ingredient) -> void:
	me.state[STATE_USES] = 0


func getDescription(me: Ingredient) -> String:
	var used: int = int(me.getState(STATE_USES, 0))
	return tr(description).format({"USES_LEFT": maxi(MAX_USES - used, 0)})


func executeIngredientAfterScoring(me: Ingredient, _all: Array[Ingredient]) -> Array[Event]:
	return TacoUtils.tickUses(me, MAX_USES, STATE_USES, MSG_USED_UP)


## Tacoamo hook: once per make, before any ingredient is scored.
func tacoBeforeScoring(me: Ingredient, all: Array[Ingredient]) -> Array[Event]:
	var extra: Modifier = GetModifiers.getById(TacoUtils.EXTRA_SPICY_MODIFIER_ID)
	if extra == null:
		return []
	var events: Array[Event] = []
	for target: Ingredient in TacoUtils.adjacent(all, me):
		if not target.hasModifierId(TacoUtils.SPICY_MODIFIER_ID):
			continue
		events.append(Event.synergyEffect([me.instanceId] as Array[int], target.instanceId, extra.color, false))
		events.append(EzChangeItem.change(target, func(i: Ingredient) -> void:
			_upgrade(i, extra)))
		var text: String = "{c:SPICY}%s!{}" % TranslationServer.translate(MODIFIER_NAME_KEY)
		events.append(Event.cardTextShake(target.instanceId, text, SoundLib.Sound.MECHANISM))
	if events.is_empty():
		return events
	events.append(Event.shake(me.instanceId))
	events.append(Event.pause())
	return events


## Replaces Spicy by Extra Spicy on `ing` and keeps its other modifiers (relevant in multi-modifier decks only).
## Runs on the clone now and on the real deck item when the change event is played.
static func _upgrade(ing: Ingredient, extra: Modifier) -> void:
	var spicy_mods: Array[Modifier] = []
	for m: Modifier in ing.modifiers:
		if m.id == TacoUtils.SPICY_MODIFIER_ID:
			spicy_mods.append(m)
	for m: Modifier in spicy_mods:
		ing.removeModifier(m)
	ing.addModifier(extra)
