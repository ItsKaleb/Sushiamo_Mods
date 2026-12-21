extends TacoTest
## Text rules for everything the mod ships in strings.csv.
##   1. An ingredient's display name must FIT THE CARD in pixels (not a fixed character count):
##      the name is drawn in the card's NameLabel (49 px wide, font size 7 unless the ingredient sets a smaller
##      `card_name_font_size`, which scripts/common/taco_card_names.gd applies to the name only) and, for Stale and
##      Prime ingredients, is wrapped in two quality symbols (`[img=4]` + `[img=1]` spacer on each side = 10 px).
##      Text wider than the label is clipped on both sides (e.g. "Shredded Lettuce" showed as "hredded Lettuc", and "Refried Beans" with Stale/Prime).
##   2. No description puts two highlight-box tokens next to each other separated by a single space.
##      Each boxed run is drawn with 1px of growth on every side (HighlightablePixelRichLabel._drawRoundedHighlight),
##      so with the small UI fonts the boxes of "{mex}Mexican{} {wrap}Wrapper{}" touch and the space looks missing.
##      Vanilla never writes it that way; use a word/punctuation between them, or two spaces.

const CARD_SCENE := "res://features/common/card/ingredient/ingredient_card_v2.tscn"
## Quality symbol markup of IngredientCardV2._setupUi: imgStart + spacer + name + spacer + imgEnd, where the symbols
## are `[img=4]` (4 px wide) and the spacer is `[img=1]` (1 px wide) => 2 * (4 + 1) px on top of the name.
const QUALITY_SYMBOL_WIDTH_PX := 4
const QUALITY_SPACER_WIDTH_PX := 1
const QUALITY_OVERHEAD_PX := 2 * (QUALITY_SYMBOL_WIDTH_PX + QUALITY_SPACER_WIDTH_PX)
## Vanilla's own widest English name with quality symbols (Tamagoyaki: 40 + 10) is 1 px over the 49 px label; the game
## ships with it, so it is the sanity ceiling for vanilla names. Tacoamo names must fit strictly.
const VANILLA_WITH_SYMBOLS_CEILING_PX := 50
const CSV_PATH := "res://mods-unpacked/ItsKaleb-Tacoamo/strings.csv"

## Ingredient names that still do not fit the card WITH Stale/Prime quality symbols when measured at their configured
## card font size. The plain name must still fit the 49 px label (checked below). The test fails if an entry here
## becomes compliant, so the list can only shrink.
## Black Corn Tortilla at size 5 is 42 px plain / 52 px with symbols (limit for the symbols case: 39 + 10 = 49): it
## fits the label without symbols, and the user approved it after seeing it in game.
const KNOWN_TOO_LONG: Array[String] = [
	"INGREDIENT_BLACK_CORN_TORTILLA",
]

## Tokens that draw a filled/bordered box behind the text.
const BOX_TOKEN := "(?:\\*f|\\*h|fish|meat|veg|top|base|wrap|rfish|mex|bg:[A-Za-z_]+|st:[A-Za-z_]+|modifier|variant)"

## `{box}...{} {box}` : two boxed runs with exactly one space between them.
const PATTERN := "\\{%s\\}[^{}]*\\{\\} \\{%s\\}"


func _tacoamo_ingredient_ids() -> Array[String]:
	var out: Array[String] = []
	for res in ResourcesDB.allIngredients:
		if String(res.id).begins_with("INGREDIENT_") and res.types.any(func(t: IngredientTypeRes) -> bool: return t.id == "MEXICAN"):
			out.append(res.id)
	out.sort()
	return out


func _pattern() -> RegEx:
	return RegEx.create_from_string(PATTERN % [BOX_TOKEN, BOX_TOKEN])


func _csv_rows() -> Dictionary:
	var rows := {}
	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_not_null(f, "can open " + CSV_PATH)
	if f == null:
		return rows
	f.get_csv_line()  # header
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() >= 2 and line[0] != "":
			rows[line[0]] = line[1]
	return rows


## The card's NameLabel as the scene defines it (never added to the tree; only its properties are read).
func _name_label() -> RichTextLabel:
	var card: Node = (load(CARD_SCENE) as PackedScene).instantiate()
	var label: RichTextLabel = card.find_child("NameLabel", true, false)
	assert_not_null(label, "NameLabel in the card scene")
	autofree(card)
	return label


## Pixels available for the name: the label's width minus its stylebox margins (none in the game's theme).
func _available_px() -> int:
	var label := _name_label()
	var margins: Vector2 = label.get_theme_stylebox("normal").get_minimum_size()
	return int(label.offset_right - label.offset_left - margins.x)


func _font_size() -> int:
	return _name_label().get_theme_font_size("normal_font_size")


## Font size the card draws this ingredient's name at: its `card_name_font_size` if set (> 0), else the label's size.
func _card_font_size(res: IngredientRes) -> int:
	var configured: Variant = res.get("card_name_font_size")
	return configured if configured is int and configured > 0 else _font_size()


func _name_width(shown: String, font_size: int = -1) -> int:
	var label := _name_label()
	var font: Font = label.get_theme_font("normal_font")
	if font_size <= 0: font_size = _font_size()
	return int(ceil(font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x))


func _tacoamo_ids_set() -> Dictionary:
	var out := {}
	for id in _tacoamo_ingredient_ids():
		out[id] = true
	return out


func test_all_14_ingredients_are_checked() -> void:
	assert_eq(_tacoamo_ingredient_ids().size(), 14)


func test_font_sizes_are_only_set_for_names_that_need_them() -> void:
	# A smaller card font size is only allowed for a name that, with Stale/Prime symbols, does not fit at the default
	# size, and it must not be smaller than needed (the next larger size would fit, or the name is the allow-listed one).
	var avail := _available_px()
	for id in _tacoamo_ingredient_ids():
		var res: IngredientRes = GetIngredients.getById(id)
		var size := _card_font_size(res)
		if size == _font_size(): continue
		var shown := tr(res.name)
		assert_lt(size, _font_size(), "%s: card font size is a shrink" % id)
		assert_gt(_name_width(shown) + QUALITY_OVERHEAD_PX, avail, "%s: '%s' fits with symbols at the default size, it needs no smaller font" % [id, shown])
		if id in KNOWN_TOO_LONG: continue
		assert_gt(_name_width(shown, size + 1) + QUALITY_OVERHEAD_PX, avail, "%s: size %d is smaller than needed, %d would fit with symbols" % [id, size, size + 1])


func test_card_name_label_geometry() -> void:
	# If a game update changes the label or its font size this fails first; update the constants and the docs.
	assert_eq(_available_px(), 49, "NameLabel width")
	assert_eq(_font_size(), 7, "NameLabel font size")
	assert_eq(QUALITY_OVERHEAD_PX, 10)


func test_ingredient_display_names_fit_the_card() -> void:
	var avail := _available_px()
	for id in _tacoamo_ingredient_ids():
		var res: IngredientRes = GetIngredients.getById(id)
		var shown := tr(res.name)
		assert_ne(shown, res.name, "%s name is translated" % id)
		var plain := _name_width(shown, _card_font_size(res))
		assert_lte(plain, avail, "%s: '%s' is %d px wide, the card fits %d" % [id, shown, plain, avail])
		if id in KNOWN_TOO_LONG:
			continue
		assert_lte(plain + QUALITY_OVERHEAD_PX, avail,
			"%s: '%s' is %d px wide with Stale/Prime quality symbols (+%d), the card fits %d" % [id, shown, plain + QUALITY_OVERHEAD_PX, QUALITY_OVERHEAD_PX, avail])


func test_known_too_long_list_is_accurate() -> void:
	# Keeps the allow-list honest: remove an entry as soon as the ingredient is renamed (or otherwise fits).
	var avail := _available_px()
	for id in KNOWN_TOO_LONG:
		var res: IngredientRes = GetIngredients.getById(id)
		assert_not_null(res, id)
		if res == null: continue
		var shown := tr(res.name)
		var width := _name_width(shown, _card_font_size(res)) + QUALITY_OVERHEAD_PX
		assert_gt(width, avail, "%s now fits (%s, %d px with symbols): remove it from KNOWN_TOO_LONG" % [id, shown, width])
		assert_lte(width - QUALITY_OVERHEAD_PX, avail, "%s: even without symbols '%s' does not fit" % [id, shown])
		if id == "INGREDIENT_BLACK_CORN_TORTILLA":
			assert_eq(width, 52, "Black Corn Tortilla at size 5: 42 px plain, 52 with symbols (see the KNOWN_TOO_LONG comment)")


func test_vanilla_names_fit_the_card_sanity() -> void:
	# Sanity check of the measuring method: every vanilla English ingredient name fits plain, and with quality symbols
	# none is more than 1 px wider than the label (Tamagoyaki, the widest).
	var avail := _available_px()
	var mine := _tacoamo_ids_set()
	var widest := 0
	var widest_name := ""
	var count := 0
	for res in ResourcesDB.allIngredients:
		if mine.has(res.id): continue
		var shown := tr(res.name)
		var plain := _name_width(shown)
		count += 1
		assert_lte(plain, avail, "vanilla %s '%s' plain %d px" % [res.id, shown, plain])
		assert_lte(plain + QUALITY_OVERHEAD_PX, VANILLA_WITH_SYMBOLS_CEILING_PX, "vanilla %s '%s' with symbols" % [res.id, shown])
		if plain > widest:
			widest = plain
			widest_name = shown
	assert_gt(count, 25, "vanilla ingredients were measured")
	assert_eq(widest_name, "Tamagoyaki")
	assert_eq(widest, 40, "widest vanilla name (plain)")


func test_measurement_matches_a_real_rich_text_label() -> void:
	# The Font measurement above must equal what the card's RichTextLabel lays out, and the quality markup must add
	# exactly QUALITY_OVERHEAD_PX (markup copied from IngredientCardV2._setupUi).
	for shown in ["Refried Beans", "Pico de Gallo", "Mince", "Tamagoyaki"]:
		var plain := _label_with(shown)
		add_child_autofree(plain)
		var sym := "[img=4]%s[/img]" % "res://assets/images/common/quality_prime.svg"
		var spacer := "[img=1]%s[/img]" % "res://assets/images/common/empty_1x1.png"
		var wrapped := _label_with(sym + spacer + shown + spacer + sym)
		add_child_autofree(wrapped)
		await get_tree().process_frame
		assert_eq(plain.get_content_width(), _name_width(shown), "%s: label content width == font measurement" % shown)
		assert_eq(wrapped.get_content_width(), _name_width(shown) + QUALITY_OVERHEAD_PX, "%s: with symbols" % shown)


func _label_with(text: String) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("normal_font_size", _font_size())
	l.size = Vector2(_available_px(), 9)
	l.text = text
	return l


func test_no_two_box_tokens_separated_by_a_single_space() -> void:
	var re := _pattern()
	var rows := _csv_rows()
	assert_gt(rows.size(), 30, "csv parsed")
	for key: String in rows:
		var m := re.search(rows[key])
		assert_null(m, "%s has two boxed tokens separated by one space (%s); use two spaces or a word between them" % [key, m.get_string() if m else ""])


func test_the_check_catches_the_original_tortilla_press_string() -> void:
	var re := _pattern()
	assert_not_null(re.search("a {mex}Mexican{} {wrap}Wrapper{}"))
	assert_null(re.search("a {mex}Mexican{}  {wrap}Wrapper{}"))
	assert_null(re.search("{wrap}Wrapper{} and {rfish}Special Fish{}"))
	assert_null(re.search("{f}+10{} {h}hype{}"), "plain colour tokens have no box")
