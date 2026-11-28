extends Control
## Playing one saved puzzle: fill every slot with its gem.
##
## Up top, the gems still to place, fully rendered (cut from one small
## GemBoard3D of single stones, so they glint too), each with its number
## and how many are left; a type goes once all its slots are filled. Pick
## one and its open slots stand out on the board (SlotOverlay); tap a slot,
## or drag across several, and each goes in with the fill_animation
## setting's style (see GemCatalog.ANIMATIONS; GemFlights moves them) and a
## tiny buzz. Power-ups (see GemCatalog.POWERS) are spent from a panel: some
## stay on for the whole puzzle, others act once. Finishing pays coins and
## maybe a free pick (see Packs). The
## row scrolls with a drag (and flings) and picks a gem with a tap. A
## drag that doesn't start on one of the selected gem's slots pans, two
## fingers pinch. When the last stone is in, the picture ripples and
## sparkles, and from then on it's only for looking at, zoomed and panned
## at will. Progress saves every few seconds and on leaving.
##
## Hint (see Hints) glides the board to the selected gem's open slot nearest
## the middle of the view and rings it; the button fills quietly as the next
## hint comes closer.
##
## The stones button up top sets how many stones one tap or drag can place:
## 1, 3, 5 or any number (see STROKE_LIMITS); it's kept in the settings.
##
## A gem can also be carried from the row: a drag that starts on a card and
## heads up or down (rather than sideways, which scrolls) picks that gem and
## lifts it off the row; let go over one of its open slots and it goes in
## there (a gold ring shows which). Let go anywhere else and it stays picked.
## Fingers, a mouse and a stylus such as the S Pen all work (see App).
##
## A picture that keeps lines as drawn outlines (see LinePaint) has them
## empty to start, in groups each painted at once like a gem: the row ends
## with a paint card for each of their colors, and tapping, dragging over
## or dropping a paint on one of its lines fills the whole group, the color
## running along the lines from there. The lines are grouped on a worker
## thread the first time a puzzle is played and kept (SaveStore); painted
## ones take the line_finish setting's look (GemCatalog.LINE_FINISHES).

signal back_requested
signal collection_requested

const GameTheme := preload("res://scenes/game/game_theme.gd")
const UI := preload("res://scenes/game/ui_widgets.gd")
const HintButton := preload("res://scenes/game/hint_button.gd")
const SettingsDialog := preload("res://scenes/game/settings_dialog.gd")
## A hint: how long the board takes to get there, how long the ring around
## the slot lasts (it pulses twice), and how much around the slot shows.
const HINT_GLIDE := 0.55
const HINT_RING := 1.8
const HINT_VIEW := 8.0
## The icon board: px per icon, its cells in board units, and icons per row.
const ICON_PX := 150
const ICON_CELL := 100.0
const ICON_COLUMNS := 8
const ITEM_SIZE := Vector2(168, 236)
const SAVE_EVERY := 2.0
## The buzz for each placed stone, and the least time between buzzes.
const BUZZ_MS := 18
const BUZZ_AMPLITUDE := 0.45
const BUZZ_GAP_MS := 35
## How far off a slot a touch may land and still fill it (screen px):
## more for a tap, less while dragging so a stroke doesn't sweep in neighbors.
const TAP_SLOP := 12.0
const DRAG_SLOP := 4.0
## Big brush: how far around the finger it fills (screen px).
const BRUSH_PX := 46.0
## Tidy up finishes gems with fewer than this many slots left; Sprinkle
## places this many.
const TIDY_BELOW := 10
const SPRINKLE := 40
## The gem row: how far a finger moves before a touch scrolls instead of
## picking a gem, and how fast a fling slows (per second).
const ROW_DEADZONE := 20.0
const FLING_DECAY := 4.0
## A gem carried from the row: how far off a slot it may be let go and still
## go in (screen px), how big it's drawn, and how far above the point it
## floats so the slot underneath stays in sight.
const DROP_SLOP := 22.0
## Paints share the row with gem types: a paint's key there is PAINT + its
## number. How big a paint's sparkle burst is (board units).
const PAINT := 100000
const PAINT_BURST := 14.0
const CARRY_PX := 130.0
const CARRY_LIFT := 0.75
## Placement styles and power-ups this screen knows: GemCatalog.ANIMATIONS
## and POWERS must be among them (an unknown style pops in).
const FILL_STYLES := ["pop", "fly", "drop", "spin", "twinkle", "bounce", "comet", "firework", "beam", "halo"]
const POWER_EFFECTS := ["big_brush", "auto_finish", "free_hand", "double_coins", "finish_gem", "sweep", "finder",
		"sprinkle"]
## How many stones one gesture may place, in the order the stones button
## steps through them; 0 is no limit.
const STROKE_LIMITS := [1, 3, 5, 0]
## The finished bar's words once the finale is over.
const DONE_TEXT := "Beautifully finished. Pinch and pan to admire your work."
## Holding the progress line this long (seconds) shows or hides the
## performance readout.
const READOUT_PRESS := 0.8
## The picture's name under the board: its font size, and the room (px)
## it needs below the picture to show.
const NAME_FONT_SIZE := 30
const NAME_ROOM := 56.0

## Set before adding to the tree.
var puzzle_id := ""
var profile: Dictionary = {}
## Debug builds: Power-ups also offers to complete the puzzle at once.
var show_debug_tools := OS.is_debug_build()

var _meta: Dictionary = {}
var _picture: Dictionary = {}
## Gem types, numbered from 1 in this order: [{shape, cut, gem, color, count, left, ratio}].
var _types: Array[Dictionary] = []
var _type_of := PackedInt32Array()
var _filled := 0
var _board: GemBoard3D
var _overlay: SlotOverlay
var _icons: GemBoard3D
var _palette: ScrollContainer
var _row: HBoxContainer
## Gem row cards by gem type, their icons and "left" labels.
var _items := {}
var _item_icons := {}
var _left_labels := {}
var _card_style: StyleBoxFlat
var _picked_style: StyleBoxFlat
## The finger on the gem row (-1 none), where it went down and last was,
## whether it has scrolled, the row's scroll and its fling speed (px/s).
var _row_touch := -1
var _row_start := Vector2.ZERO
var _row_last := Vector2.ZERO
var _row_last_ms := 0
var _row_moved := false
var _scroll_x := 0.0
var _fling := 0.0
## The gem type being carried from the row (-1 none), where it is on screen,
## and the slot it would go into if let go now (-1 none).
var _carry := -1
var _carry_at := Vector2.ZERO
var _carry_slot := -1
var _carry_layer: Control
## A carried gem is going in: it pops into place where it was let go.
var _carry_drop := false
## The line group a carried paint would go into (-1 none).
var _carry_line := -1
## Painted lines: whether the picture keeps lines, the grouping job (-1
## none running) and its result, LinePaint's groups (empty until ready), the
## paints ([{color, count, left}]), each group's paint and whether it's painted.
var _has_lines := false
var _lines_task := -1
var _lines_built := {}
var _lines := {}
var _paints: Array[Dictionary] = []
var _paint_of := PackedInt32Array()
var _painted := PackedByteArray()
var _painted_count := 0
var _flights: GemFlights
## "fly" or "pop" (see SaveStore.DEFAULT_SETTINGS).
var _fill_animation := "fly"
## The last stone is placed and the finale waits for gems still flying.
var _finish_pending := false
## Whole-puzzle power-ups on for this puzzle (kept in its meta).
var _powers_on: Array = []
var _powers_panel: GameDialog
var _settings_panel: SettingsDialog
var _powers_list: VBoxContainer
var _done_label: Label
## What the picture shows ("Horse, galloping"): in the finished bar, and
## while playing under the board when the whole picture leaves room there.
var _subject := ""
var _done_name: Label
var _board_name: Label
## Tidy up places stones itself; it doesn't start again inside itself.
var _tidying := false
var _progress: Label
var _progress_track: ProgressBar
var _palette_caption: Control
var _reward_dialog: CompletionRewards
var _completion_reward: Dictionary = {}
var _done_bar: Control
## The finished bar's button: ends a finale still playing, or reopens the rewards.
var _rewards_button: Button
var _area: Control
var _selected := -1
## The gem type the current stroke fills.
var _stroke_type := -1
## Stones the current stroke may place (0: any number), and has placed.
var _stroke_limit := 0
var _stroke_placed := 0
var _stroke_button: Button
var _done := false
var _dirty := false
var _since_save := 0.0
var _last_buzz := -BUZZ_GAP_MS
var _hint: HintButton
## Play time not yet counted toward the next hint (ms), the hinted slot
## (-1: none) and how long its ring has shown.
var _hint_carry := 0.0
var _ring: Control
var _ring_slot := -1
var _ring_time := 0.0
var _perf: PerfReadout
var _perf_press: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(root)
	SafeArea.apply(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	_button(top, "Menu", _leave).theme_type_variation = "QuietButton"
	var heading := UI.label("YOUR CREATIVE STUDIO", 28, GameTheme.MINT, true)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(heading)
	_stroke_limit = int(profile.get("settings", {}).get("stroke_limit", 0))
	if not _stroke_limit in STROKE_LIMITS:
		_stroke_limit = 0
	_stroke_button = _button(top, "", _next_stroke_limit)
	_stroke_button.theme_type_variation = "QuietButton"
	_stroke_button.icon = GameTheme.icon("gem")
	_show_stroke_limit()
	_button(top, "Fit", func() -> void: _board.reset_view()).theme_type_variation = "QuietButton"
	var settings := _button(top, "", _open_settings)
	settings.name = "SettingsButton"
	settings.icon = GameTheme.icon("settings")
	settings.tooltip_text = "Settings"
	settings.custom_minimum_size.x = GameTheme.TAP_HEIGHT
	settings.theme_type_variation = "QuietButton"
	var toolbar := UI.panel(false, 20)
	root.add_child(toolbar)
	var controls := HBoxContainer.new()
	toolbar.add_child(controls)
	var progress_copy := VBoxContainer.new()
	progress_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_copy.add_theme_constant_override("separation", 14)
	controls.add_child(progress_copy)
	_progress = UI.label("", 30, GameTheme.TEXT)
	progress_copy.add_child(_progress)
	_progress.mouse_filter = Control.MOUSE_FILTER_STOP
	_perf_press = Timer.new()
	_perf_press.one_shot = true
	_perf_press.wait_time = READOUT_PRESS
	_perf_press.timeout.connect(func() -> void:
		_perf.toggle()
		profile["settings"][PerfReadout.SHOWN_KEY] = PerfReadout.shown
		SaveStore.save_profile(profile))
	add_child(_perf_press)
	_progress.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_perf_press.start()
			else:
				_perf_press.stop())
	_progress_track = UI.progress(0)
	progress_copy.add_child(_progress_track)
	_hint = HintButton.new()
	_hint.custom_minimum_size.y = GameTheme.TAP_HEIGHT
	_hint.pressed.connect(_use_hint)
	controls.add_child(_hint)
	_button(controls, "Power-ups", _toggle_powers)
	_palette_caption = UI.label("CHOOSE A GEM   ·   SWIPE TO BROWSE", 24, GameTheme.TEXT_DIM)
	root.add_child(_palette_caption)

	# The gem row scrolls by hand (see _input): its cards ignore touches, so
	# a drag that starts on one scrolls rather than getting stuck on it.
	_palette = ScrollContainer.new()
	_palette.custom_minimum_size.y = ITEM_SIZE.y + 24
	_palette.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_palette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_palette)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 14)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palette.add_child(_row)
	_card_style = _card(GameTheme.FIELD, Color.TRANSPARENT)
	_picked_style = _card(GameTheme.FIELD_PRESSED, GameTheme.GOLD)
	_apply_settings()
	_settings_panel = SettingsDialog.new()
	_settings_panel.profile = profile
	_settings_panel.done_text = "Back to my picture"
	_settings_panel.settings_changed.connect(_apply_settings)
	_settings_panel.visibility_changed.connect(_update_board_input)
	add_child(_settings_panel)

	_powers_panel = GameDialog.new("A little helping hand", "Choose a boost. Keep your creative flow.", "power")
	_powers_panel.preferred_height = 1660
	_powers_panel.hide()
	add_child(_powers_panel)
	_powers_panel.closed.connect(_update_board_input)
	_powers_list = _powers_panel.body
	_button(_powers_panel.actions, "Back to my picture", _powers_panel.close).theme_type_variation = "PrimaryButton"
	if show_debug_tools:
		_button(_powers_panel.actions, "Complete puzzle (debug)", _debug_complete).theme_type_variation = "QuietButton"
	_done_bar = UI.panel(true, 24)
	_done_bar.visible = false
	root.add_child(_done_bar)
	var done_row := HBoxContainer.new()
	_done_bar.add_child(done_row)
	done_row.add_child(UI.icon("trophy", 80))
	var done_copy := VBoxContainer.new()
	done_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done_copy.alignment = BoxContainer.ALIGNMENT_CENTER
	done_row.add_child(done_copy)
	_done_name = UI.label("", 40, GameTheme.GOLD, true)
	_done_name.name = "DoneName"
	_done_name.visible = false
	done_copy.add_child(_done_name)
	_done_label = UI.label(DONE_TEXT, 34, GameTheme.GOLD)
	done_copy.add_child(_done_label)
	_rewards_button = _button(done_row, "Rewards", _show_rewards)

	_area = Control.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.clip_contents = true
	root.add_child(_area)
	_board = GemBoard3D.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.add_child(_board)
	_overlay = SlotOverlay.new()
	_overlay.board = _board
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.add_child(_overlay)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.draw.connect(_draw_ring)
	_area.add_child(_ring)
	_board_name = UI.label("", NAME_FONT_SIZE, GameTheme.TEXT)
	# Outlined, to read on any board backdrop.
	_board_name.add_theme_color_override("font_outline_color", Color(GameTheme.BG, 0.85))
	_board_name.add_theme_constant_override("outline_size", 10)
	_board_name.name = "BoardName"
	_board_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_board_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_board_name.clip_text = true
	_board_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_board_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_name.visible = false
	_area.add_child(_board_name)
	_board.view_changed.connect(_place_board_name)
	_area.resized.connect(_place_board_name)
	_perf = PerfReadout.new()
	_perf.board = _board
	_perf.position = Vector2(16.0, 16.0)
	_area.add_child(_perf)
	_board.stroke_filter = _can_stroke
	_board.fit_filter = _can_fit
	_board.stroke_started.connect(_on_stroke_started)
	_board.stroke_moved.connect(_on_stroke_moved)
	_board.stroke_ended.connect(func() -> void: _stroke_type = -1)
	# Over everything, so gems fly from the row down onto the board.
	_flights = GemFlights.new()
	_flights.board = _board
	_flights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flights.landed.connect(_on_landed)
	add_child(_flights)
	_carry_layer = Control.new()
	_carry_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carry_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_carry_layer.draw.connect(_draw_carry)
	add_child(_carry_layer)

	_load()


func _load() -> void:
	_meta = SaveStore.find(profile, puzzle_id)
	_picture = SaveStore.load_picture(puzzle_id)
	if _picture.is_empty() or _meta.is_empty():
		_progress.text = "This puzzle couldn't be loaded."
		_palette.visible = false
		return
	var slots: Array = _picture["slots"]
	var placed := SaveStore.load_progress(puzzle_id, slots.size())
	# Puzzles saved before gem types kept one shape get it now (a no-op for
	# newer ones).
	GemVariety.even_aspects(slots)
	_number_types(slots)
	var colors := PackedColorArray()
	for t in _types:
		colors.append(t["color"])
	_filled = 0
	for i in slots.size():
		if placed[i] != 0:
			_filled += 1
			_types[_type_of[i]]["left"] -= 1
	_powers_on = _meta.get("powers", [])
	Hints.upgrade(_meta)
	_subject = GemCatalog.picture_subject(_picture)
	if _subject != "" and _meta.get("subject", "") != _subject:
		_meta["subject"] = _subject
		SaveStore.save_profile(profile)
	_done_name.text = _subject
	_done_name.visible = _subject != ""
	_board_name.text = _subject
	_update_hint()
	_overlay.setup(_picture, _type_of, colors, placed)
	_board.show_collage(_picture, placed)
	_apply_settings()
	_build_icons()
	_build_palette()
	_start_lines()
	_update_progress()
	_place_board_name()
	# A finished picture shows finished; one whose stones are all in but
	# whose lines wait for paint carries on (once the lines are grouped).
	if _filled >= slots.size() and (not _has_lines or _meta.get("done", false)):
		_finish(false)
	else:
		_select(_next_open(-1))
		_tidy_all()


## Shows the picture's name just under it, while playing,
## if the view (zoomed out, or a wide picture) leaves enough room there.
func _place_board_name() -> void:
	if _board_name == null:
		return
	var room := 0.0
	if not _picture.is_empty() and not _done and _subject != "":
		var bottom: float = (_board.view_transform() * Vector2(0.0, float(_picture["height"]))).y
		room = _area.size.y - bottom
	_board_name.visible = room >= NAME_ROOM
	if _board_name.visible:
		_board_name.position = Vector2(0.0, _area.size.y - room)
		_board_name.size = Vector2(_area.size.x, NAME_ROOM)


## Gives each gem type (shape, cut and color) a number, the most used first.
func _number_types(slots: Array) -> void:
	var by_key := {}
	for s: Dictionary in slots:
		var key := _type_key(s)
		if not by_key.has(key):
			by_key[key] = {"key": key, "shape": s["shape"], "cut": s.get("cut", ""), "gem": s.get("target_gem"),
					"color": s["target_color"], "count": 0, "ratios": []}
		by_key[key]["count"] += 1
		by_key[key]["ratios"].append(float(s["width"]) / maxf(float(s["size"]), 0.001))
	var list := by_key.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["count"] > b["count"] or (a["count"] == b["count"] and a["key"] < b["key"]))
	_types.clear()
	var index := {}
	for t: Dictionary in list:
		var ratios: Array = t["ratios"]
		ratios.sort()
		t["ratio"] = ratios[ratios.size() / 2]
		t["left"] = t["count"]
		t.erase("ratios")
		index[t["key"]] = _types.size()
		_types.append(t)
	_type_of.resize(slots.size())
	for i in slots.size():
		_type_of[i] = index[_type_key(slots[i])]


static func _type_key(s: Dictionary) -> String:
	return GemVariety.type_key(s)


## One stone of every gem type on a small board of its own, kept off screen;
## the palette shows its cells, so the icons are real lit gems.
func _build_icons() -> void:
	var n := _types.size()
	var cols := maxi(1, mini(n, ICON_COLUMNS))
	var rows := maxi(1, ceili(float(n) / cols))
	var stones := []
	for t in n:
		var ty := _types[t]
		stones.append(GemIcons.stone(ty["shape"], ty["cut"], ty["color"], ty["gem"], ty["ratio"], ICON_CELL,
				Vector2(t % cols + 0.5, t / cols + 0.5) * ICON_CELL))
	_icons = GemBoard3D.new()
	_icons.margin = 0.0
	_icons.input_enabled = false
	_icons.shadows = false
	_icons.set_transparent()
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons.position = Vector2(-100000.0, 0.0)
	_icons.size = Vector2(cols, rows) * ICON_PX
	add_child(_icons)
	_icons.set_always_render(GemIcons.FPS)
	_icons.show_collage({"width": cols * ICON_CELL, "height": rows * ICON_CELL, "slots": stones})
	for t in n:
		var icon := AtlasTexture.new()
		icon.atlas = _icons.get_view_texture()
		icon.region = Rect2(Vector2(t % cols, t / cols) * ICON_PX, Vector2(ICON_PX, ICON_PX))
		_types[t]["icon"] = icon
		_types[t]["icon_share"] = stones[t]["size"] / ICON_CELL
		_types[t]["icon_rotation"] = stones[t]["rotation"]


func _build_palette() -> void:
	for t in _types.size():
		if _types[t]["left"] > 0:
			_row.add_child(_make_item(t))


## A gem row card: the rendered gem, its number and how many are left.
func _make_item(t: int) -> PanelContainer:
	var b := PanelContainer.new()
	b.custom_minimum_size = ITEM_SIZE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("panel", _card_style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	b.add_child(box)
	var icon := TextureRect.new()
	icon.texture = _types[t]["icon"]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var number := Label.new()
	number.text = str(t + 1)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(number)
	var left := Label.new()
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_font_size_override("font_size", GameTheme.SMALL_FONT_SIZE - 4)
	left.add_theme_color_override("font_color", GameTheme.TEXT_DIM)
	box.add_child(left)
	_items[t] = b
	_item_icons[t] = icon
	_left_labels[t] = left
	_update_left(t)
	return b


static func _card(color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(24)
	box.set_content_margin_all(12)
	box.border_color = Color("#53647d")
	box.set_border_width_all(2)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(5)
	return box


func _update_left(t: int) -> void:
	if _left_labels.has(t):
		(_left_labels[t] as Label).text = "× %d" % _left_of(t)


static func _is_paint(t: int) -> bool:
	return t >= PAINT


## Gems, or line groups, left for row key t (a gem type or PAINT + a paint).
func _left_of(t: int) -> int:
	if t < 0:
		return 0
	if _is_paint(t):
		return _paints[t - PAINT]["left"] if t - PAINT < _paints.size() else 0
	return _types[t]["left"] if t < _types.size() else 0


## Every row key: gem types, then paints.
func _all_keys() -> Array:
	var keys := range(_types.size())
	for k in _paints.size():
		keys.append(PAINT + k)
	return keys


## The open slots of gem type t (none for a paint).
func _open_slots(t: int) -> Array:
	return [] if t < 0 or _is_paint(t) else _overlay.open_of_type(t)


## Groups the picture's kept lines on a worker thread (picked up in
## _process by _finish_lines), the lines showing as empty outlines meanwhile.
func _start_lines() -> void:
	_has_lines = LinePaint.has_lines(_picture)
	if not _has_lines:
		return
	_board.show_lines_waiting()
	var picture := _picture
	var id := puzzle_id
	var saved: Array = _meta.get("lines_painted", []).duplicate()
	var saved_groups := int(_meta.get("lines_groups", -1))
	var finished := bool(_meta.get("done", false)) and _filled >= _type_of.size()
	_lines_task = WorkerThreadPool.add_task(func() -> void:
		_lines_built = _prepare_lines(picture, id, saved, saved_groups, finished), false, "Group the picture's lines")


## Everything the lines need, worked out off the main thread: the groups
## (from the cache, or built and cached), their colors, one paint per color
## (in the order of the biggest group of each), which are painted already
## (`saved` lists them, if it was kept for `saved_groups` groups; all of
## them on a `finished` picture), and the board's pixel data.
static func _prepare_lines(picture: Dictionary, id: String, saved: Array, saved_groups: int,
		finished: bool) -> Dictionary:
	var lines := SaveStore.load_line_groups(id)
	if lines.is_empty() or int(lines.get("width", 0)) != int(picture["width"]) \
			or int(lines.get("height", 0)) != int(picture["height"]):
		lines = LinePaint.build(picture)
		if lines.is_empty():
			return {}
		SaveStore.save_line_groups(id, lines)
	LinePaint.recolor(lines, picture)
	var groups: Array = lines["groups"]
	var paints: Array[Dictionary] = []
	var paint_of := PackedInt32Array()
	paint_of.resize(groups.size())
	var painted := PackedByteArray()
	painted.resize(groups.size())
	var by_color := {}
	var colors := PackedColorArray()
	for g in groups.size():
		var c: Color = groups[g]["color"]
		colors.append(c)
		if not by_color.has(c):
			by_color[c] = paints.size()
			paints.append({"color": c, "count": 0, "left": 0})
		paint_of[g] = by_color[c]
		paints[by_color[c]]["count"] += 1
	if finished:
		painted.fill(1)
	elif saved_groups == groups.size():
		for g: Variant in saved:
			if int(g) >= 0 and int(g) < groups.size():
				painted[int(g)] = 1
	for g in groups.size():
		if painted[g] == 0:
			paints[paint_of[g]]["left"] += 1
	return {"lines": lines, "paints": paints, "paint_of": paint_of, "painted": painted,
			"board": GemBoard3D.prepare_line_paint(lines, colors, paint_of, painted)}


## Waits for the grouping job if it's still running, and uses its groups.
func finish_loading_lines() -> void:
	if _lines_task >= 0:
		_finish_lines()


func _finish_lines() -> void:
	WorkerThreadPool.wait_for_task_completion(_lines_task)
	_lines_task = -1
	if _lines_built.is_empty() or not is_inside_tree():
		return
	_apply_lines(_lines_built)


## The line groups are known: the board paints them and the row gets a card
## per paint.
func _apply_lines(ready: Dictionary) -> void:
	_lines = ready["lines"]
	_paints = ready["paints"]
	_paint_of = ready["paint_of"]
	_painted = ready["painted"]
	_painted_count = _painted.size() - _painted.count(0)
	_board.apply_line_paint(ready["board"])
	_apply_settings()
	if not _done:
		for k in _paints.size():
			if _paints[k]["left"] > 0:
				_row.add_child(_make_paint_item(k))
		if _selected < 0 or _left_of(_selected) <= 0:
			_select(_next_open(-1))
		else:
			_select(_selected)
		if _all_placed():
			_finish_pending = true
			_try_finish()
	_update_progress()


## The open line group of paint row key t (-1: any paint) nearest board
## point `at`, within `slop` screen px; -1 if none.
func _line_target(at: Vector2, t: int, slop: float) -> int:
	if _lines.is_empty() or _done:
		return -1
	var k := t - PAINT
	return LinePaint.group_at(_lines, at, slop / _board.scale_px() + 1.5, func(g: int) -> bool:
		return _painted[g] == 0 and (t < 0 or _paint_of[g] == k))


## Paints line group g, the color running out from board point `at`
## (`instant`: all at once, no fuss).
func _paint(g: int, at: Vector2, instant := false) -> void:
	if g < 0 or g >= _painted.size() or _painted[g] != 0:
		return
	_painted[g] = 1
	_painted_count += 1
	var k := _paint_of[g]
	_paints[k]["left"] -= 1
	_update_left(PAINT + k)
	_board.paint_line(g, at, instant)
	if not instant:
		_flights.burst(at, PAINT_BURST, _paints[k]["color"])
		_buzz()
	_update_progress()
	_dirty = true
	if _paints[k]["left"] <= 0:
		_retire(PAINT + k)
	if _all_placed():
		_finish_pending = true
		_try_finish()


## A paint's card in the row: a swatch of its color, and how many line
## groups it has left to paint.
func _make_paint_item(k: int) -> PanelContainer:
	var t := PAINT + k
	var b := PanelContainer.new()
	b.custom_minimum_size = ITEM_SIZE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("panel", _card_style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	b.add_child(box)
	var swatch := Control.new()
	swatch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.draw.connect(func() -> void:
		var side := minf(swatch.size.x, swatch.size.y)
		_draw_swatch(swatch, Rect2((swatch.size - Vector2(side, side)) / 2.0, Vector2(side, side)), _paints[k]["color"]))
	box.add_child(swatch)
	var name_label := Label.new()
	name_label.text = "Lines"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var left := Label.new()
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_font_size_override("font_size", GameTheme.SMALL_FONT_SIZE - 4)
	left.add_theme_color_override("font_color", GameTheme.TEXT_DIM)
	box.add_child(left)
	_items[t] = b
	_left_labels[t] = left
	_update_left(t)
	return b


## A paint swatch in `rect`: a looping stroke of the color with a highlight.
static func _draw_swatch(on: CanvasItem, rect: Rect2, color: Color, alpha := 1.0) -> void:
	var c := rect.get_center()
	var r := rect.size.x * 0.3
	var points := PackedVector2Array()
	for i in 41:
		var a := -PI * 0.85 + i / 40.0 * PI * 1.7
		points.append(c + Vector2(cos(a), sin(a)) * r * Vector2(1.0, 0.85) + Vector2(0.0, sin(a * 3.0) * r * 0.08))
	on.draw_polyline(points, Color(color.darkened(0.35), alpha), rect.size.x * 0.17, true)
	on.draw_polyline(points, Color(color, alpha), rect.size.x * 0.12, true)
	var shine := points.slice(6, 16)
	on.draw_polyline(shine, Color(color.lightened(0.6), 0.75 * alpha), rect.size.x * 0.03, true)


## Selects a gem type (-1 for none): its slots stand out on the board.
func _select(t: int) -> void:
	if _items.has(_selected):
		(_items[_selected] as Control).add_theme_stylebox_override("panel", _card_style)
	_selected = t
	_overlay.selected = -1 if _is_paint(t) else t
	if is_instance_valid(_board):
		_board.set_selected_paint(t - PAINT if _is_paint(t) else -1)
	if _items.has(t):
		(_items[t] as Control).add_theme_stylebox_override("panel", _picked_style)


func _apply_scroll() -> void:
	var most := maxf(0.0, _row.size.x - _palette.size.x)
	_scroll_x = clampf(_scroll_x, 0.0, most)
	_palette.scroll_horizontal = int(_scroll_x)


## The gem row's touches: a drag scrolls it (and flings on letting go), a
## tap picks the gem under the finger (or lets go of the picked one).
func _input(event: InputEvent) -> void:
	if _modal_open():
		return
	if not _palette.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var p := _row_point(event.position)
		if event.pressed and _row_touch < 0 and Rect2(Vector2.ZERO, _palette.size).has_point(p):
			_row_touch = event.index
			_scroll_x = float(_palette.scroll_horizontal)
			_row_start = event.position
			_row_last = event.position
			_row_last_ms = Time.get_ticks_msec()
			_row_moved = false
			_fling = 0.0
		elif not event.pressed and event.index == _row_touch:
			_row_touch = -1
			if _carry >= 0:
				_drop_carry(event.position)
			elif not _row_moved:
				_tap_row(event.position)
	elif event is InputEventScreenDrag and event.index == _row_touch:
		var dx: float = event.position.x - _row_last.x
		if not _row_moved and _carry < 0:
			var travel: Vector2 = event.position - _row_start
			if absf(travel.y) > ROW_DEADZONE and absf(travel.y) > absf(travel.x):
				_row_moved = true
				_lift(_card_at(_row_start), event.position)
			elif absf(travel.x) > ROW_DEADZONE:
				_row_moved = true
		if _carry >= 0:
			_move_carry(event.position)
		elif _row_moved:
			_scroll_x -= dx / _row_scale()
			_apply_scroll()
			var now := Time.get_ticks_msec()
			var dt := maxf((now - _row_last_ms) / 1000.0, 0.004)
			_fling = lerpf(_fling, -dx / _row_scale() / dt, 0.5)
			_row_last_ms = now
		_row_last = event.position
	elif event is InputEventMouseButton and event.pressed:
		if Rect2(Vector2.ZERO, _palette.size).has_point(_row_point(event.position)):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
				_scroll_x -= ITEM_SIZE.x
				_apply_scroll()
			elif event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
				_scroll_x += ITEM_SIZE.x
				_apply_scroll()


## A point on screen in the row's px, and the row's px per screen px.
func _row_point(at: Vector2) -> Vector2:
	return _palette.get_global_transform_with_canvas().affine_inverse() * at


func _row_scale() -> float:
	return _palette.get_global_transform_with_canvas().get_scale().x


## Picks the card under screen point `at` (or lets go of it if picked).
func _tap_row(at: Vector2) -> void:
	var t := _card_at(at)
	if t >= 0:
		_select(-1 if t == _selected else t)


## The gem type whose card is under screen point `at`, or -1, by where the
## cards really are (the row's scroll can move under it when a card goes).
func _card_at(at: Vector2) -> int:
	for t: int in _items:
		var b: Control = _items[t]
		if b.get_global_rect().has_point(at):
			return t
	return -1


## Lifts gem type t (if any) off the row to be carried, picking it.
func _lift(t: int, at: Vector2) -> void:
	if t < 0 or _done or _left_of(t) <= 0:
		return
	_carry = t
	_fling = 0.0
	if _selected != t:
		_select(t)
	_move_carry(at)


func _move_carry(at: Vector2) -> void:
	_carry_at = at
	var slot := -1
	var line := -1
	var p := _board_point(at)
	if Rect2(Vector2.ZERO, _board.size).has_point(_board.get_global_transform_with_canvas().affine_inverse() * at):
		if _is_paint(_carry):
			line = _line_target(p, _carry, DROP_SLOP)
		else:
			slot = _overlay.slot_at(p, _carry, DROP_SLOP / _board.scale_px())
	_carry_slot = slot
	_carry_line = line
	_carry_layer.queue_redraw()


## Lets go of the carried gem at screen point `at`: it goes into the open
## slot there, as a tap would place it (so Big brush and the stones limit
## count), else it just stays picked.
func _drop_carry(at: Vector2) -> void:
	_move_carry(at)
	var t := _carry
	var slot := _carry_slot if not _is_paint(t) else _carry_line
	_end_carry()
	if slot < 0 or _done:
		return
	_stroke_type = t
	_stroke_placed = 0
	_carry_drop = true
	_fill_at(_board_point(at), DROP_SLOP)
	_carry_drop = false
	_stroke_type = -1


func _end_carry() -> void:
	_carry = -1
	_carry_slot = -1
	_carry_line = -1
	_carry_layer.queue_redraw()


## A screen point in board units.
func _board_point(at: Vector2) -> Vector2:
	return _board.screen_to_board(_board.get_global_transform_with_canvas().affine_inverse() * at)


## The carried gem, floating just above the finger or pen, and a gold ring
## round the slot it would go into.
func _draw_carry() -> void:
	if _carry < 0:
		return
	var to_layer := _carry_layer.get_global_transform_with_canvas().affine_inverse()
	if _carry_slot >= 0:
		var s: Dictionary = _overlay.slots[_carry_slot]
		var at := to_layer * (_board.get_global_transform_with_canvas() * (_board.view_transform()
				* Vector2(s["x"], s["y"])))
		var r := maxf(maxf(float(s["size"]), float(s["width"])) / 2.0 * _board.scale_px() * 1.2, 14.0)
		_carry_layer.draw_arc(at, r, 0.0, TAU, 48, GameTheme.GOLD, 5.0, true)
	if _carry_line >= 0:
		_carry_layer.draw_arc(to_layer * _carry_at, 30.0, 0.0, TAU, 40, GameTheme.GOLD, 5.0, true)
	var center := to_layer * _carry_at - Vector2(0.0, CARRY_PX * CARRY_LIFT)
	var rect := Rect2(center - Vector2(CARRY_PX, CARRY_PX) / 2.0, Vector2(CARRY_PX, CARRY_PX))
	var on := _carry_slot >= 0 or _carry_line >= 0
	if _is_paint(_carry):
		_draw_swatch(_carry_layer, rect, _paints[_carry - PAINT]["color"], 0.95 if on else 0.75)
		return
	var icon: Texture2D = _types[_carry].get("icon")
	if icon == null:
		return
	_carry_layer.draw_texture_rect(icon, rect, false, Color(1, 1, 1, 0.92 if on else 0.7))


## The first gem type after `t` with slots left (wrapping round), or -1.
func _next_open(t: int) -> int:
	var keys := _all_keys()
	var start := keys.find(t)
	for k in keys.size():
		var u: int = keys[(start + 1 + k) % keys.size()]
		if _left_of(u) > 0:
			return u
	return -1


func _has_power(power: String) -> bool:
	return power in _powers_on


## The gem a stroke starting at `at` would place: the picked one when one of
## its slots is there; with Free hand, whatever open slot is there; else -1.
func _stroke_gem(at: Vector2) -> int:
	if _done:
		return -1
	var reach := (BRUSH_PX if _has_power("big_brush") else TAP_SLOP) / _board.scale_px()
	if _is_paint(_selected):
		if _line_target(at, _selected, BRUSH_PX if _has_power("big_brush") else TAP_SLOP) >= 0:
			return _selected
	elif _selected >= 0 and _overlay.slot_at(at, _selected, reach) >= 0:
		return _selected
	if _has_power("free_hand"):
		var i := _overlay.slot_at(at, -1, TAP_SLOP / _board.scale_px())
		if i >= 0:
			return _type_of[i]
		var g := _line_target(at, -1, TAP_SLOP)
		if g >= 0:
			return PAINT + _paint_of[g]
	return -1


func _can_stroke(at: Vector2) -> bool:
	return _stroke_gem(at) >= 0


## Whether a tap at board point `at` may count toward a double tap to fit:
## never unless she turned it on in Settings (`double_tap_fit`); then, while
## playing, only off the stones (filled or not), so quick taps placing
## stones, landing on filled ones or just missing never zoom out. The Fit
## button always does.
func _can_fit(at: Vector2) -> bool:
	if profile.get("settings", {}).get("double_tap_fit", false) != true:
		return false
	return _done or _overlay.slot_at(at, -1, TAP_SLOP / _board.scale_px(), true) < 0


func _on_stroke_started(at: Vector2) -> void:
	_stroke_type = _stroke_gem(at)
	_stroke_placed = 0
	_fill_at(at, TAP_SLOP)


## Fills every slot the finger passed over, sampling the way in short steps.
func _on_stroke_moved(from: Vector2, to: Vector2) -> void:
	var step := maxf(float(_picture.get("unit", 6.0)) * 0.5, 0.5)
	var n := maxi(1, ceili(from.distance_to(to) / step))
	for k in range(1, n + 1):
		_fill_at(from.lerp(to, float(k) / n), DRAG_SLOP)


## Fills the stroke's gem at `at`: the slot under it, or with Big brush every
## one of its slots under the brush.
func _fill_at(at: Vector2, slop: float) -> void:
	if _stroke_type < 0 or _done:
		return
	if _is_paint(_stroke_type):
		var g := _line_target(at, _stroke_type, BRUSH_PX if _has_power("big_brush") else slop)
		if g >= 0 and not (_stroke_limit > 0 and _stroke_placed >= _stroke_limit):
			_stroke_placed += 1
			_paint(g, at)
		return
	if _has_power("big_brush"):
		for i: int in _overlay.slots_near(at, _stroke_type, BRUSH_PX / _board.scale_px()):
			_stroke_fill(i)
		return
	var i := _overlay.slot_at(at, _stroke_type, slop / _board.scale_px())
	if i >= 0:
		_stroke_fill(i)


## Fills slot i for the current stroke, unless it has placed all it may.
func _stroke_fill(i: int) -> void:
	if _overlay.placed[i] != 0 or (_stroke_limit > 0 and _stroke_placed >= _stroke_limit):
		return
	_stroke_placed += 1
	_fill(i)


## The stones button: steps to the next limit and keeps it.
func _next_stroke_limit() -> void:
	_stroke_limit = STROKE_LIMITS[(STROKE_LIMITS.find(_stroke_limit) + 1) % STROKE_LIMITS.size()]
	_show_stroke_limit()
	profile["settings"]["stroke_limit"] = _stroke_limit
	SaveStore.save_profile(profile)


func _show_stroke_limit() -> void:
	_stroke_button.text = "%s×" % _stroke_limit if _stroke_limit > 0 else "∞"
	_stroke_button.tooltip_text = "Stones per tap or drag"


func _fill(i: int) -> void:
	if _overlay.placed[i] != 0:
		return
	var t := _type_of[i]
	_overlay.place(i)
	var s: Dictionary = _overlay.slots[i]
	var moved := false
	# Only the carried stone itself pops; any others it sets off go as usual.
	var dropped := _carry_drop
	_carry_drop = false
	match "pop" if dropped else _fill_animation:
		"fly", "drop", "spin", "bounce", "comet", "firework", "beam", "halo":
			moved = _send(i, t, _fill_animation)
		"twinkle":
			_board.fill_slot(i)
			_flights.burst(Vector2(s["x"], s["y"]), s["size"], _types[t]["color"])
	if not moved:
		if dropped or _fill_animation != "twinkle":
			_board.fill_slot(i)
			_flights.burst(Vector2(s["x"], s["y"]), s["size"], _types[t]["color"])
		_buzz()
	_filled += 1
	_types[t]["left"] -= 1
	_update_left(t)
	_update_progress()
	_dirty = true
	if _types[t]["left"] <= 0:
		_retire(t)
	else:
		_tidy(t)
	if _all_placed():
		_finish_pending = true
		_try_finish()


## Sends the gem into slot i in `style`: flying from its card (from wherever
## the card is, scrolled out of view or not), dropping or spinning in.
## False if it couldn't go.
func _send(i: int, t: int, style: String) -> bool:
	var ty := _types[t]
	if not ty.has("icon") or (style in ["fly", "bounce"] and not _item_icons.has(t)):
		return false
	var from := Vector2.ZERO
	var size := 0.0
	if _item_icons.has(t):
		var icon: Control = _item_icons[t]
		from = _flights.get_global_transform_with_canvas().affine_inverse() * icon.get_global_rect().get_center()
		size = minf(icon.size.x, icon.size.y)
	var s: Dictionary = _overlay.slots[i]
	return _flights.send(style, i, ty["icon"], ty["icon_share"], from, size, Vector2(s["x"], s["y"]), s["size"],
			s["rotation"], ty["icon_rotation"], ty["color"])


## Tidy up: a gem with few slots left finishes itself.
func _tidy(t: int) -> void:
	if not _has_power("auto_finish") or _tidying or _types[t]["left"] <= 0 or _types[t]["left"] >= TIDY_BELOW:
		return
	_tidying = true
	for i: int in _overlay.open_of_type(t):
		_fill(i)
	_tidying = false


func _tidy_all() -> void:
	for t in _types.size():
		_tidy(t)


func _toggle_powers() -> void:
	if _done:
		return
	if _powers_panel.visible:
		_powers_panel.close()
	else:
		_refresh_powers()
		_powers_panel.open()
		_update_board_input()


func _apply_settings() -> void:
	_fill_animation = profile.get("settings", {}).get("fill_animation", "fly")
	if not _fill_animation in profile["unlocks"].get("animations", ["pop"]):
		_fill_animation = "pop"
	if is_instance_valid(_board):
		var finish: String = profile.get("settings", {}).get("line_finish", GemCatalog.STARTING_LINE_FINISHES[0])
		if not finish in profile["unlocks"].get("line_finishes", GemCatalog.STARTING_LINE_FINISHES):
			finish = GemCatalog.STARTING_LINE_FINISHES[0]
		_board.set_line_finish(finish)


func _open_settings() -> void:
	_settings_panel.open()


func _modal_open() -> bool:
	return (_settings_panel.visible or _powers_panel.visible
			or (is_instance_valid(_reward_dialog) and _reward_dialog.visible))


func _update_board_input() -> void:
	if not is_instance_valid(_board):
		return
	_board.input_enabled = not _modal_open()
	_stroke_type = -1
	_row_touch = -1
	_fling = 0.0
	if is_instance_valid(_carry_layer):
		_end_carry()


## The power-ups she has charges of (or has on), each with a button.
func _refresh_powers() -> void:
	for child in _powers_list.get_children():
		_powers_list.remove_child(child)
		child.queue_free()
	var any := false
	for power: String in GemCatalog.POWERS:
		var info: Dictionary = GemCatalog.POWERS[power]
		var n := Packs.charges(profile, power)
		var on := _has_power(power)
		if n <= 0 and not on:
			continue
		any = true
		var text := UI.item(_powers_list, "%s  ×%s" % [info["name"], Packs.charges_text(profile, power)],
			info["about"] + (" · For this whole picture" if info["kind"] == "puzzle" else ""), "power")
		var about := text.get_child(1) as Label
		var use := _button(text.get_parent(), "Active" if on else "Use", func() -> void: _use_power(power))
		use.icon = GameTheme.icon("check" if on else "power")
		use.theme_type_variation = "QuietButton" if on else "PrimaryButton"
		var needs_gem: bool = power in ["finish_gem", "sweep", "finder"]
		use.disabled = on or (needs_gem and _selected < 0)
		if needs_gem and _selected < 0 and not on:
			about.text += " Pick a gem first."
	if not any:
		UI.item(_powers_list, "A little magic for later", "Discover useful boosts in power-up packs.", "pack")
		var packs := _button(_powers_list, "Explore collection & packs", _open_collection)
		packs.theme_type_variation = "PrimaryButton"


## Spends a charge and uses the power-up: a whole-puzzle one stays on (and
## is saved with the puzzle), the rest act now.
func _use_power(power: String) -> void:
	if _done or not Packs.spend(profile, power):
		return
	_powers_panel.close()
	if GemCatalog.POWERS[power]["kind"] == "puzzle":
		_powers_on.append(power)
		_meta["powers"] = _powers_on
		if power == "auto_finish":
			_tidy_all()
	else:
		match power:
			"finish_gem" when _is_paint(_selected):
				for g in _painted.size():
					if _painted[g] == 0 and PAINT + _paint_of[g] == _selected:
						_paint(g, _lines["groups"][g]["at"])
			"sweep" when _is_paint(_selected):
				var view := Rect2(Vector2.ZERO, _board.size)
				var xf := _board.view_transform()
				for g in _painted.size():
					if _painted[g] == 0 and PAINT + _paint_of[g] == _selected and view.has_point(xf * _lines["groups"][g]["at"]):
						_paint(g, _lines["groups"][g]["at"])
			"finder" when _is_paint(_selected):
				var area := Rect2()
				for g in _painted.size():
					if _painted[g] == 0 and PAINT + _paint_of[g] == _selected:
						var rect: Rect2 = _lines["groups"][g]["rect"]
						area = rect if area.size == Vector2.ZERO else area.merge(rect)
				if area.size != Vector2.ZERO:
					_board.focus_on(area)
			"finish_gem":
				for i: int in _overlay.open_of_type(_selected):
					_fill(i)
			"sweep":
				var view := Rect2(Vector2.ZERO, _board.size)
				var xf := _board.view_transform()
				for i: int in _overlay.open_of_type(_selected):
					var s: Dictionary = _overlay.slots[i]
					if view.has_point(xf * Vector2(s["x"], s["y"])):
						_fill(i)
			"finder":
				var open := _overlay.open_of_type(_selected)
				if not open.is_empty():
					var s0: Dictionary = _overlay.slots[open[0]]
					var area := Rect2(Vector2(s0["x"], s0["y"]), Vector2.ZERO)
					for i: int in open:
						area = area.expand(Vector2(_overlay.slots[i]["x"], _overlay.slots[i]["y"]))
					_board.focus_on(area)
			"sprinkle":
				var open := []
				for i in _overlay.placed.size():
					if _overlay.placed[i] == 0:
						open.append(i)
				open.shuffle()
				for i: int in open.slice(0, SPRINKLE):
					_fill(i)
	_dirty = true
	_save(false)


## Debug builds: places every open stone at once, as if she had, and plays
## the finale (rewards and all) over the whole picture, for testing finales.
func _debug_complete() -> void:
	_powers_panel.close()
	_flights.land_all()
	if _done:
		return
	_board.reset_view()
	for i in _overlay.placed.size():
		if _overlay.placed[i] == 0:
			_overlay.place(i)
			_board.set_slot_shown(i, true)
			_filled += 1
			_types[_type_of[i]]["left"] -= 1
	if _lines_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_lines_task)
		_finish_lines()
	for g in _painted.size():
		if _painted[g] == 0:
			_paint(g, _lines["groups"][g]["at"], true)
	_update_progress()
	_dirty = true
	_finish(true)


## Spends a hint: picks a gem if none is picked, then glides to its open
## slot nearest the middle of the view and rings it.
func _use_hint() -> void:
	if _done:
		return
	var t := _selected
	if t < 0 or _left_of(t) <= 0:
		t = _next_open(-1)
		if t < 0:
			return
		_select(t)
	var middle := _board.screen_to_board(_board.size / 2.0)
	if _is_paint(t):
		var near := -1
		for g in _painted.size():
			if _painted[g] == 0 and PAINT + _paint_of[g] == t and (near < 0
					or middle.distance_squared_to(_lines["groups"][g]["at"])
						< middle.distance_squared_to(_lines["groups"][near]["at"])):
				near = g
		if near < 0 or not Hints.spend(_meta):
			return
		var rect: Rect2 = _lines["groups"][near]["rect"]
		_board.glide_to(rect.grow(maxf(rect.size.x, rect.size.y) * 0.1), HINT_GLIDE)
		_dirty = true
		_update_hint()
		return
	var best := -1
	var best_d := INF
	for i: int in _overlay.open_of_type(t):
		var d := middle.distance_squared_to(Vector2(_overlay.slots[i]["x"], _overlay.slots[i]["y"]))
		if d < best_d:
			best_d = d
			best = i
	if best < 0 or not Hints.spend(_meta):
		return
	var s: Dictionary = _overlay.slots[best]
	var reach := maxf(float(s["size"]), float(s["width"])) * HINT_VIEW
	_board.glide_to(Rect2(Vector2(s["x"], s["y"]) - Vector2(reach, reach) / 2.0, Vector2(reach, reach)), HINT_GLIDE)
	_ring_slot = best
	_ring_time = 0.0
	_dirty = true
	_update_hint()


func _update_hint() -> void:
	var left := int(_meta.get("hints", 0))
	_hint.text = "Hint %d" % left
	_hint.disabled = left <= 0
	_hint.progress = Hints.progress(_meta)


## The hinted slot's ring: it pulses out twice once the board gets there,
## fading away.
func _draw_ring() -> void:
	if _ring_slot < 0 or _ring_time < HINT_GLIDE * 0.6:
		return
	var s: Dictionary = _overlay.slots[_ring_slot]
	if _overlay.placed[_ring_slot] != 0:
		_ring_slot = -1
		return
	var u := clampf((_ring_time - HINT_GLIDE * 0.6) / HINT_RING, 0.0, 1.0)
	var at := _board.view_transform() * Vector2(s["x"], s["y"])
	var r := maxf(float(s["size"]), float(s["width"])) / 2.0 * _board.scale_px()
	var pulse := fmod(u * 2.0, 1.0)
	var fade := 1.0 - u
	_ring.draw_arc(at, r * (1.15 + pulse * 0.9), 0.0, TAU, 48, Color(GameTheme.GOLD, fade * (1.0 - pulse)), 6.0, true)
	_ring.draw_arc(at, r * 1.15, 0.0, TAU, 48, Color(GameTheme.GOLD, fade), 4.0, true)


func _on_landed(i: int) -> void:
	_board.land_slot(i)
	_buzz()
	_try_finish()


## The finale, once the last stone is in and nothing is still flying.
func _try_finish() -> void:
	if _finish_pending and _flights.flying() == 0 and not _done:
		_finish_pending = false
		_finish(true)


## A gem type with nothing left to place leaves the palette; the next one
## is picked up, so she can carry on.
func _retire(t: int) -> void:
	var b: Control = _items.get(t)
	_items.erase(t)
	_item_icons.erase(t)
	_left_labels.erase(t)
	if b != null:
		var fade := create_tween()
		fade.tween_property(b, "modulate:a", 0.0, 0.25)
		fade.tween_callback(b.queue_free)
	if _selected == t:
		_select(_next_open(t))


func _buzz() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_buzz < BUZZ_GAP_MS:
		return
	_last_buzz = now
	Input.vibrate_handheld(BUZZ_MS, BUZZ_AMPLITUDE)


func _update_progress() -> void:
	var total := _type_of.size()
	var lines: int = _painted.size()
	if lines > 0 and not _all_placed():
		_progress.text = "%d / %d gems · %d / %d lines" % [_filled, total, _painted_count, lines]
	else:
		_progress.text = "%d / %d gems" % [_filled, total] if _filled < total else "All %d gems placed" % total
	_progress_track.value = 100.0 * (_filled + _painted_count) / maxi(1, total + lines)


## Every stone is in, and every line painted (once they're known).
func _all_placed() -> bool:
	return _filled >= _type_of.size() and (not _has_lines or (not _lines.is_empty() and _painted_count >= _painted.size()))


## The picture is done: from now on it's only for looking at. `celebrate`
## plays the finale (not when reopening a finished picture).
func _finish(celebrate: bool) -> void:
	if _done:
		return
	_done = true
	_stroke_type = -1
	_powers_panel.close()
	_hint.visible = false
	_ring_slot = -1
	_select(-1)
	_board.stroke_filter = Callable()
	_overlay.visible = false
	_palette.visible = false
	_palette_caption.hide()
	_done_bar.visible = true
	_place_board_name()
	if not celebrate:
		_completion_reward = _meta.get("completion_reward", {})
		return
	_completion_reward = Packs.puzzle_finished(profile, _meta, _has_power("double_coins"))
	if int(_completion_reward["coins"]) > 0 or _completion_reward["pick"]:
		_meta["completion_reward"] = _completion_reward.duplicate()
	# Reward and progress are durable before any dialog or animation appears.
	_save(true)
	var center := Vector2(_picture["width"], _picture["height"]) / 2.0
	var finale: String = profile["settings"].get("finale", GemCatalog.STARTING_FINALES[0])
	if not finale in profile["unlocks"].get("finales", GemCatalog.STARTING_FINALES):
		finale = GemCatalog.STARTING_FINALES[0]
	_board.celebrate(center, finale)
	_done_label.text = "Your finale plays on. Pinch and pan to admire it."
	_rewards_button.text = "End finale"
	Input.vibrate_handheld(70, 0.7)


## Ends the finale, if it's still playing, and shows the rewards.
func _show_rewards() -> void:
	if not _done:
		return
	_board.end_celebration()
	_done_label.text = DONE_TEXT
	_rewards_button.text = "Rewards"
	if not is_instance_valid(_reward_dialog):
		_reward_dialog = CompletionRewards.new()
		_reward_dialog.reward = _completion_reward.duplicate()
		_reward_dialog.profile = profile
		_reward_dialog.picture = SaveStore.load_thumbnail(puzzle_id)
		_reward_dialog.puzzle_name = GemCatalog.puzzle_title(_meta)
		_reward_dialog.menu_requested.connect(_leave)
		_reward_dialog.packs_requested.connect(_open_collection)
		_reward_dialog.closed.connect(_update_board_input)
		_reward_dialog.hide()
		add_child(_reward_dialog)
	if not _reward_dialog.visible:
		_reward_dialog.open()
	else:
		_reward_dialog.contain_focus()
	_update_board_input()


func _open_collection() -> void:
	_flights.land_all()
	_save(true)
	collection_requested.emit()


func _process(delta: float) -> void:
	if _lines_task >= 0 and WorkerThreadPool.is_task_completed(_lines_task):
		_finish_lines()
	if _row_touch < 0 and absf(_fling) > 10.0:
		_scroll_x += _fling * delta
		_fling *= exp(-delta * FLING_DECAY)
		_apply_scroll()
		if _scroll_x <= 0.0 or _scroll_x >= _row.size.x - _palette.size.x:
			_fling = 0.0
	elif _row_touch < 0:
		# Idle: follow the row's real scroll (it moves back when a card at the end goes).
		_scroll_x = float(_palette.scroll_horizontal)
	if not _done and not _meta.is_empty():
		_hint_carry += delta * 1000.0
		var ms := int(_hint_carry)
		_hint_carry -= ms
		if Hints.tick(_meta, ms):
			_dirty = true
		_update_hint()
	if _ring_slot >= 0:
		_ring_time += delta
		if _ring_time > HINT_GLIDE + HINT_RING:
			_ring_slot = -1
		_ring.queue_redraw()
	if not _dirty:
		return
	_since_save += delta
	if _since_save >= SAVE_EVERY:
		_save(false)


## Writes progress and the profile; `thumbnail` redraws the menu's picture too.
func _save(thumbnail: bool) -> void:
	if _picture.is_empty() or _meta.is_empty():
		return
	_dirty = false
	_since_save = 0.0
	SaveStore.save_progress(puzzle_id, _overlay.placed)
	_meta["filled"] = _filled
	_meta["done"] = _done
	if not _lines.is_empty():
		var painted := []
		for g in _painted.size():
			if _painted[g] != 0:
				painted.append(g)
		_meta["lines_painted"] = painted
		_meta["lines_groups"] = _painted.size()
	_meta["updated"] = int(Time.get_unix_time_from_system())
	SaveStore.save_profile(profile)
	if thumbnail:
		SaveStore.save_thumbnail(puzzle_id, Thumbnail.render(_picture, _overlay.placed))


func _leave() -> void:
	_flights.land_all()
	_save(true)
	back_requested.emit()


## Android's back button.
func go_back() -> void:
	if _settings_panel.visible:
		_settings_panel.close()
	elif _board.is_celebrating():
		_show_rewards()
	elif is_instance_valid(_reward_dialog) and _reward_dialog.visible:
		_reward_dialog.close()
	elif _powers_panel.visible:
		_powers_panel.close()
	else:
		_leave()


func _exit_tree() -> void:
	if _lines_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_lines_task)
		_lines_task = -1


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if _dirty:
			_save(true)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := GameTheme.button(text)
	b.custom_minimum_size.y = GameTheme.TAP_HEIGHT
	b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", 32)
	parent.add_child(b)
	return b
