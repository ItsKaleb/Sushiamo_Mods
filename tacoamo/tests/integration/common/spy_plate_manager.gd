extends PlateManager
## Test double for PlateManager: `PlateManager.getEz()` finds it by node name and casts it, so the real
## EventsProcessor.processScoring can run without cards or scenes. See test_scoring_hooks.gd.

var plate_ingredients: Array[Ingredient] = []


func getIngredientCards() -> Array[Ingredient]:
	return plate_ingredients
