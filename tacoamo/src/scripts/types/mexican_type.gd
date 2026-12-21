extends RefCounted

# Registers the MEXICAN ingredient type and the `{mex}` description token.
# Called first from mod_main.gd, before any ingredient is built.
# No class_name on purpose (mod_main loads content scripts by path).

const LOG_NAME := "ItsKaleb-Tacoamo:MexicanType"

# Plain string literal on purpose: this file must not depend on other Tacoamo scripts (== TacoUtils.MEXICAN_TYPE_ID).
const TYPE_ID := "MEXICAN"
const NAME_KEY := "TYPE_MEXICAN_NAME"
# Above every vanilla type (ANY is 80). The "most unique" type of an ingredient is the one with the LOWEST
# sortOrder, so this keeps vanilla types as the primary type and Mexican only adds a label.
const SORT_ORDER := 90

# The text token. TextParser.SPECIAL_TAGS cannot be extended (it needs a Colors.Type enum value), but COMBO_TAGS
# is a mutable static Dictionary: `bg:NAME` produces exactly the vanilla type-tag structure
# `[color=<contrast>][highlight color=<colour>]...`, same as {veg}/{fish}. Colors.WARNING (orange) is the colour,
# and the type itself uses the same colour so the label and the token match.
const TOKEN := "mex"


static func register() -> void:
	TextParser.COMBO_TAGS[TOKEN] = ["bg:WARNING"]
	var t: IngredientTypeRes = IngredientTypeRes.new()
	t.id = TYPE_ID
	t.name = NAME_KEY
	t.color = Colors.WARNING
	t.icon = _make_icon()
	t.sortOrder = SORT_ORDER
	SushiaModContent.registerIngredientType(t)
	ModLoaderLog.info("Registered the %s ingredient type" % TYPE_ID, LOG_NAME)


# White silhouette (the game tints it with the type colour and shows it at about 8x8): a taco, i.e. a
# crescent shell with filling bumps on top. Drawn procedurally, so there is no art asset to ship.
static func _make_icon() -> Texture2D:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var center := Vector2(size / 2.0, size * 0.72)
	var outer := size * 0.46
	var inner := size * 0.30
	var white := Color(1, 1, 1, 1)
	var bumps: Array[Vector2] = [Vector2(-0.22, 0.0), Vector2(0.0, -0.06), Vector2(0.22, 0.0)]
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(center)
			if p.y >= center.y:
				# shell: the lower half of a ring
				if d <= outer and d >= inner:
					img.set_pixel(x, y, white)
			elif p.y > center.y - size * 0.30:
				# filling: three bumps above the shell opening
				for bump in bumps:
					if p.distance_to(center + bump * size) <= size * 0.15:
						img.set_pixel(x, y, white)
						break
	return ImageTexture.create_from_image(img)
