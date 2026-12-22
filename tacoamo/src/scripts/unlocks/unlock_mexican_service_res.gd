extends UnlockRequirementRes

## Unlock requirement of the Taco Pantry: "Complete a service using only Mexican ingredients".
## A "service" is a round (`RoundData`: one target score to reach with a limited number of makes); winning it fires
## `ROUND_WON` (`UnlockableEvent.roundWon`, from the round-won screen), and every make fires `HAND_PLAYED` with the
## plate in `params["ingredients"]`.
##
## Vanilla has no requirement that tracks a whole service; the closest ones (win on last hand, max tips) read the
## live `RunData.getRound()` when `ROUND_WON` fires. Here the per-service state is kept on the `RoundData` itself as
## object metadata: `RunData.newRound` builds a fresh `RoundData` for every service (so the state resets by itself
## between services) and the run save (`ResourceSaver.save(RunData)`) stores resource metadata, so it survives a
## save & reload in the middle of a service.
##
## Rules:
##  - every sushi (make) of the service must contain only Mexican ingredients, and at least one sushi must have been made;
##  - every card on the plate counts, including disabled ones (they keep their types); the MEXICAN type may come from
##    the base types or from `additionalTypes` (that is what `Ingredient.hasType` checks); any rarity;
##  - cards that were only discarded or never played do not matter (only the plate at HAND_PLAYED is looked at);
##  - the service must be WON: a lost service never fires ROUND_WON and its `RoundData` is dropped;
##  - a one-card Mexican sushi counts.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const TacoUtils := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/common/taco_utils.gd")

const ID := "UNLOCK_TACO_PANTRY"
const DESC_KEY := "UNLOCK_TACO_PANTRY_DESC"

## Metadata keys on the active `RoundData`.
const META_HANDS := "tacoamo_service_hands"        ## int: makes of this service seen so far
const META_SPOILED := "tacoamo_service_not_mexican"  ## bool: a make with a non-Mexican ingredient was seen


## True if `ingredients` (Array of Ingredient) is not empty and every one is Mexican.
static func is_all_mexican_sushi(ingredients: Array) -> bool:
	return not ingredients.is_empty() and ingredients.all(TacoUtils.isMexican)


## True if the service `round_data` has only seen all-Mexican makes, at least one, and no make went unseen
## (a service that began before the requirement was tracking it, or any make that skipped HAND_PLAYED, is "unknown"
## and does not count).
static func is_mexican_service(round_data: RoundData) -> bool:
	if round_data == null:
		return false
	var hands: int = round_data.get_meta(META_HANDS, 0)
	if hands <= 0 or round_data.get_meta(META_SPOILED, false):
		return false
	return hands >= round_data.getHandsPlayedInRound()


## Records one make (the plate at HAND_PLAYED) on the service's round data.
static func record_hand(round_data: RoundData, ingredients: Array) -> void:
	if round_data == null or ingredients.is_empty():
		return
	round_data.set_meta(META_HANDS, int(round_data.get_meta(META_HANDS, 0)) + 1)
	if not is_all_mexican_sushi(ingredients):
		round_data.set_meta(META_SPOILED, true)


func listenForEvents() -> Array[UnlockableEvent.Type]:
	return [UnlockableEvent.Type.HAND_PLAYED, UnlockableEvent.Type.ROUND_WON]


## HAND_PLAYED (params carry the plate): record the make, never unlocks by itself.
## ROUND_WON (no plate): the service is won, so unlock if every make of it was all-Mexican.
func evaluateUnlock(params: Dictionary = {}) -> bool:
	var round_data: RoundData = RunData.getRound()
	if params.has("ingredients"):
		record_hand(round_data, params["ingredients"])
		return false
	return is_mexican_service(round_data)
