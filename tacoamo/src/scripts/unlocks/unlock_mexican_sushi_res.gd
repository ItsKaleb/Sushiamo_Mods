extends UnlockRequirementRes

## Unlock requirement of the Taco Scroll: "Make a sushi using only Mexican ingredients".
## Listens to `HAND_PLAYED` (fired after every make with the plate in `params["ingredients"]`) and unlocks as soon as
## one make is all-Mexican. Same rules as the Taco Pantry's per-make check (`is_all_mexican_sushi`, reused): every card
## on the plate counts, the MEXICAN type may come from `additionalTypes`, an empty plate never counts.

# class_name lookup is unreliable for mod scripts in the exported game: preload it explicitly.
const UnlockMexicanService := preload("res://mods-unpacked/ItsKaleb-Tacoamo/scripts/unlocks/unlock_mexican_service_res.gd")

const ID := "UNLOCK_TACO_SCROLL"
const DESC_KEY := "UNLOCK_TACO_SCROLL_DESC"


func listenForEvents() -> Array[UnlockableEvent.Type]:
	return [UnlockableEvent.Type.HAND_PLAYED]


func evaluateUnlock(params: Dictionary = {}) -> bool:
	return UnlockMexicanService.is_all_mexican_sushi(params.get("ingredients", []))
