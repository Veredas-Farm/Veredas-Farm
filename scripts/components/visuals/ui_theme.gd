class_name UITheme
extends RefCounted

## Shared Cerrado wood & buriti-scale pixel-art UI theme helper for VeredasFarm.
## Used across HUD (InventoryUI, StorageUI, RelogioUI, interaction prompts) and CelularUI.

const FONT_CANDIDATES: Array[String] = [
	"res://assets/fonts/rainyhearts.ttf",
	"res://assets/fonts/Tiny5.ttf",
	"res://assets/fonts/PixelifySans.ttf",
	"res://assets/fonts/pixel_ui.ttf",
	"res://assets/fonts/VeredasPixel.ttf",
]

# Cerrado wood & buriti-scale palette (aligned with assets/sprites/Items/Foraging/buriti.png)
const COLOR_INK := Color("#10141f")
const COLOR_WOOD_DARK := Color("#341c27")
const COLOR_WOOD_MID := Color("#4d2b32")
const COLOR_WOOD_LIGHT := Color("#7a4841")
const COLOR_WOOD_TRIM := Color("#c09473")
const COLOR_BURITI_RED := Color("#752438")
const COLOR_BURITI_EMBER := Color("#cf573c")
const COLOR_BURITI_AMBER := Color("#da863e")
const COLOR_GOLD := Color("#e8c170")
const COLOR_TEXT := Color("#f5ead6")
const COLOR_TEXT_SUB := Color("#a4dddb")
const COLOR_TEXT_MUTED := Color("#c09473")
const COLOR_LEAF := Color("#a8ca58")
const COLOR_WATER := Color("#73bed3")
const COLOR_SCREEN_BG := Color("#172038")
const COLOR_OVERLAY := Color(0.04, 0.05, 0.09, 0.72)

# Registry of UI textures under res://assets/sprites/UI/ and their exact 9-patch pixel margins.
# Margins are Vector4i(left, top, right, bottom) verified by @pixel-artist.
static var _asset_specs: Dictionary = {
	&"wood": {
		"candidates": ["res://assets/sprites/UI/panel_wood_buriti.png"],
		"margins": Vector4i(64, 64, 64, 64),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_GOLD,
	},
	&"card": {
		"candidates": ["res://assets/sprites/UI/panel_card.png"],
		"margins": Vector4i(16, 16, 16, 16),
		"tile": false,
		"bg": COLOR_WOOD_MID,
		"border": COLOR_WOOD_TRIM,
	},
	&"header": {
		"candidates": ["res://assets/sprites/UI/panel_header.png"],
		"margins": Vector4i(20, 16, 20, 16),
		"tile": false,
		"bg": COLOR_BURITI_RED,
		"border": COLOR_WOOD_TRIM,
	},
	&"plaque": {
		"candidates": ["res://assets/sprites/UI/hud_clock_plaque.png"],
		"margins": Vector4i(14, 12, 14, 12),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_WOOD_TRIM,
	},
	&"screen": {
		"candidates": ["res://assets/sprites/UI/device_screen_bg.png"],
		"margins": Vector4i(16, 16, 12, 12),
		"tile": false,
		"bg": COLOR_SCREEN_BG,
		"border": Color("#3c5e8b"),
	},
	&"device_frame": {
		"candidates": ["res://assets/sprites/UI/device_frame.png"],
		"margins": Vector4i(52, 52, 52, 52),
		"tile": true,
		"bg": COLOR_WOOD_MID,
		"border": COLOR_WOOD_TRIM,
	},
	&"device_home_normal": {
		"candidates": ["res://assets/sprites/UI/device_home_btn_normal.png"],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": COLOR_BURITI_RED,
		"border": COLOR_GOLD,
	},
	&"device_home_hover": {
		"candidates": ["res://assets/sprites/UI/device_home_btn_hover.png"],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": COLOR_BURITI_AMBER,
		"border": COLOR_GOLD,
	},
	&"device_home_pressed": {
		"candidates": ["res://assets/sprites/UI/device_home_btn_pressed.png"],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_TEXT,
	},
	&"device_home_disabled": {
		"candidates": ["res://assets/sprites/UI/device_home_btn_disabled.png"],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_WOOD_LIGHT,
	},
	&"device_speaker_cam": {
		"candidates": ["res://assets/sprites/UI/device_speaker_cam.png"],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_WOOD_TRIM,
	},
	&"btn_wood_normal": {
		"candidates": ["res://assets/sprites/UI/btn_wood_normal.png"],
		"margins": Vector4i(14, 13, 14, 13),
		"tile": false,
		"bg": COLOR_WOOD_MID,
		"border": COLOR_WOOD_TRIM,
	},
	&"btn_wood_hover": {
		"candidates": ["res://assets/sprites/UI/btn_wood_hover.png"],
		"margins": Vector4i(14, 13, 14, 13),
		"tile": false,
		"bg": COLOR_WOOD_LIGHT,
		"border": COLOR_GOLD,
	},
	&"btn_wood_pressed": {
		"candidates": ["res://assets/sprites/UI/btn_wood_pressed.png"],
		"margins": Vector4i(14, 13, 14, 13),
		"tile": false,
		"bg": COLOR_WOOD_DARK,
		"border": COLOR_TEXT,
	},
	&"btn_wood_disabled": {
		"candidates": ["res://assets/sprites/UI/btn_wood_disabled.png"],
		"margins": Vector4i(14, 13, 14, 13),
		"tile": false,
		"bg": Color("#2a1a1f"),
		"border": Color("#5c443c"),
	},
	&"btn_buriti_normal": {
		"candidates": ["res://assets/sprites/UI/btn_buriti_normal.png"],
		"margins": Vector4i(18, 15, 18, 15),
		"tile": false,
		"bg": COLOR_BURITI_RED,
		"border": COLOR_GOLD,
	},
	&"btn_buriti_hover": {
		"candidates": ["res://assets/sprites/UI/btn_buriti_hover.png"],
		"margins": Vector4i(18, 15, 18, 15),
		"tile": false,
		"bg": COLOR_BURITI_EMBER,
		"border": COLOR_GOLD,
	},
	&"btn_buriti_pressed": {
		"candidates": ["res://assets/sprites/UI/btn_buriti_pressed.png"],
		"margins": Vector4i(18, 15, 18, 15),
		"tile": false,
		"bg": Color("#571a29"),
		"border": COLOR_TEXT,
	},
	&"btn_buriti_disabled": {
		"candidates": ["res://assets/sprites/UI/btn_buriti_disabled.png"],
		"margins": Vector4i(18, 15, 18, 15),
		"tile": false,
		"bg": Color("#3a1f26"),
		"border": Color("#6e4d45"),
	},
	&"slot_normal": {
		"candidates": ["res://assets/sprites/UI/slot_normal.png"],
		"margins": Vector4i(16, 16, 16, 16),
		"tile": false,
		"bg": Color("#341c27e6"),
		"border": COLOR_WOOD_LIGHT,
	},
	&"slot_selected": {
		"candidates": ["res://assets/sprites/UI/slot_selected.png"],
		"margins": Vector4i(16, 16, 16, 16),
		"tile": false,
		"bg": Color("#5d332bf2"),
		"border": COLOR_GOLD,
	},
	&"slot_hover": {
		"candidates": ["res://assets/sprites/UI/slot_hover.png"],
		"margins": Vector4i(16, 16, 16, 16),
		"tile": false,
		"bg": Color("#602c2ce6"),
		"border": COLOR_GOLD,
	},
	&"progress_track": {
		"candidates": ["res://assets/sprites/UI/hud_clock_plaque.png"],
		"margins": Vector4i(14, 12, 14, 12),
		"tile": false,
		"bg": COLOR_INK,
		"border": COLOR_WOOD_LIGHT,
	},
	&"progress_fill": {
		"candidates": [],
		"margins": Vector4i(0, 0, 0, 0),
		"tile": false,
		"bg": Color("#468232"),
		"border": COLOR_LEAF,
	},
	&"icon_coin": {"candidates": ["res://assets/sprites/UI/icon_coin.png"]},
	&"icon_device": {"candidates": ["res://assets/sprites/UI/icon_device.png"]},
	&"icon_home": {"candidates": ["res://assets/sprites/UI/icon_home.png"]},
	&"icon_back": {"candidates": ["res://assets/sprites/UI/icon_back.png"]},
	&"icon_close": {"candidates": ["res://assets/sprites/UI/icon_close.png"]},
	&"icon_sleep": {"candidates": ["res://assets/sprites/UI/icon_sleep.png"]},
	&"icon_signal": {"candidates": ["res://assets/sprites/UI/icon_signal.png"]},
	&"icon_energy": {"candidates": ["res://assets/sprites/UI/icon_energy.png"]},
	&"app_inventario": {"candidates": ["res://assets/sprites/UI/app_inventario.png"]},
	&"app_financas": {"candidates": ["res://assets/sprites/UI/app_financas.png"]},
	&"app_mercado": {"candidates": ["res://assets/sprites/UI/app_mercado.png"]},
	&"app_encomendas": {"candidates": ["res://assets/sprites/UI/app_encomendas.png"]},
	&"app_artesanal": {"candidates": ["res://assets/sprites/UI/app_artesanal.png"]},
	&"app_clima": {"candidates": ["res://assets/sprites/UI/app_clima.png"]},
}

static var _cached_font: Font = null
static var _cached_font_bold: Font = null
static var _tex_cache: Dictionary = {}
static var _font_antialiasing: int = TextServer.FONT_ANTIALIASING_GRAY
static var _font_hinting: int = TextServer.HINTING_NONE
static var _font_subpixel: int = TextServer.SUBPIXEL_POSITIONING_DISABLED

## Clears cached fonts and textures (useful if assets are regenerated).
static func reload_theme_caches() -> void:
	_cached_font = null
	_cached_font_bold = null
	_tex_cache.clear()

## Updates pixel font rendering parameters globally.
static func set_font_rendering(antialiasing: int, hinting: int, subpixel: int) -> void:
	_font_antialiasing = antialiasing
	_font_hinting = hinting
	_font_subpixel = subpixel
	if _cached_font != null:
		configure_font_file(_cached_font)
	_cached_font_bold = null

## Registers exact path and 9-patch margins for a UI asset key at runtime or init.
static func register_asset_spec(key: StringName, path: String, margins: Vector4i = Vector4i.ZERO, tile_edges: bool = false) -> void:
	var entry: Dictionary = _asset_specs.get(key, {}).duplicate(true)
	entry["candidates"] = [path]
	if margins != Vector4i.ZERO or not entry.has("margins"):
		entry["margins"] = margins
	entry["tile"] = tile_edges
	_asset_specs[key] = entry
	_tex_cache.erase(key)

## Returns the shared PT-BR pixel-art font configured for crisp pixel rendering.
static func get_font(bold: bool = false) -> Font:
	if _cached_font == null:
		for candidate in FONT_CANDIDATES:
			if ResourceLoader.exists(candidate):
				var loaded := load(candidate) as Font
				if loaded != null:
					_cached_font = configure_font_file(loaded)
					break
	if _cached_font == null:
		return ThemeDB.fallback_font
	if bold:
		if _cached_font_bold == null:
			var fv := FontVariation.new()
			fv.base_font = _cached_font
			fv.variation_opentype = {"wght": 700}
			_cached_font_bold = fv
		return _cached_font_bold
	return _cached_font

## Configures a FontFile for crisp pixel rendering without blurry filtering.
static func configure_font_file(font: Font) -> Font:
	if font is FontFile:
		var ff := font as FontFile
		ff.antialiasing = _font_antialiasing as TextServer.FontAntialiasing
		ff.generate_mipmaps = false
		ff.hinting = _font_hinting as TextServer.Hinting
		ff.subpixel_positioning = _font_subpixel as TextServer.SubpixelPositioning
		ff.oversampling = 0.0
		if ff.resource_path.ends_with("rainyhearts.ttf") and ResourceLoader.exists("res://assets/fonts/Tiny5.ttf"):
			var fb := load("res://assets/fonts/Tiny5.ttf") as FontFile
			if fb != null and fb != ff:
				fb.antialiasing = _font_antialiasing as TextServer.FontAntialiasing
				fb.generate_mipmaps = false
				fb.hinting = _font_hinting as TextServer.Hinting
				fb.subpixel_positioning = _font_subpixel as TextServer.SubpixelPositioning
				fb.oversampling = 0.0
				ff.fallbacks = [fb]
	return font

## Loads and caches a UI texture by asset key (returns null if not yet available).
static func get_texture(key: StringName) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var spec: Dictionary = _asset_specs.get(key, {})
	var candidates: Array = spec.get("candidates", [])
	for path_var in candidates:
		var path := str(path_var)
		if path != "" and ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				_tex_cache[key] = tex
				return tex
	_tex_cache[key] = null
	return null

## Returns the configured 9-patch pixel margins Vector4i(left, top, right, bottom).
static func get_patch_margins(key: StringName) -> Vector4i:
	var spec: Dictionary = _asset_specs.get(key, {})
	var m: Variant = spec.get("margins", Vector4i(8, 8, 8, 8))
	return m if m is Vector4i else Vector4i(8, 8, 8, 8)

## Ensures any CanvasItem (TextureRect, NinePatchRect, etc.) renders with Nearest pixel filtering.
static func set_pixel_crisp(item: CanvasItem) -> void:
	if item != null:
		item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## Applies shared pixel font, color, and crisp outline to an existing Label.
static func style_label(
	lbl: Label,
	font_size: int = 14,
	color: Color = COLOR_TEXT,
	outline_size: int = 1,
	outline_color: Color = COLOR_INK,
	bold: bool = false
) -> Label:
	if lbl == null:
		return null
	var f := get_font(bold)
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", outline_color)
	lbl.add_theme_constant_override("outline_size", outline_size)
	return lbl

## Creates a styled Label using the shared PT-BR pixel font.
static func create_label(
	text_str: String,
	font_size: int = 14,
	color: Color = COLOR_TEXT,
	outline_size: int = 1,
	outline_color: Color = COLOR_INK,
	bold: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	return style_label(lbl, font_size, color, outline_size, outline_color, bold)

## Styles world-space interaction prompt Labels (e.g. DicaInteracao) with a wood/buriti plaque.
static func style_world_prompt_label(lbl: Label, font_size: int = 16) -> Label:
	if lbl == null:
		return null
	style_label(lbl, font_size, COLOR_GOLD, 1, COLOR_INK, true)
	lbl.uppercase = false
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_stylebox_override("normal", make_panel_style(&"plaque", Vector4i(16, 10, 16, 10)))
	set_pixel_crisp(lbl)
	return lbl

## Builds a 9-patch StyleBoxTexture for a registered asset key, falling back cleanly if missing.
static func make_nine_patch_style(
	key: StringName,
	content_margins: Vector4i = Vector4i(-1, -1, -1, -1),
	modulate: Color = Color.WHITE
) -> StyleBox:
	var spec: Dictionary = _asset_specs.get(key, {})
	var tex := get_texture(key)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		var pm: Vector4i = get_patch_margins(key)
		sb.texture_margin_left = float(pm.x)
		sb.texture_margin_top = float(pm.y)
		sb.texture_margin_right = float(pm.z)
		sb.texture_margin_bottom = float(pm.w)
		var stretch_mode := StyleBoxTexture.AXIS_STRETCH_MODE_TILE if bool(spec.get("tile", false)) else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_horizontal = stretch_mode
		sb.axis_stretch_vertical = stretch_mode
		sb.modulate_color = modulate
		sb.draw_center = true
		if content_margins.x >= 0:
			sb.content_margin_left = float(content_margins.x)
			sb.content_margin_top = float(content_margins.y)
			sb.content_margin_right = float(content_margins.z)
			sb.content_margin_bottom = float(content_margins.w)
		return sb

	var fb_bg: Color = spec.get("bg", COLOR_WOOD_DARK)
	var fb_border: Color = spec.get("border", COLOR_WOOD_TRIM)
	if modulate != Color.WHITE:
		fb_bg = fb_bg * modulate
	var cm := content_margins if content_margins.x >= 0 else Vector4i(10, 8, 10, 8)
	return make_flat_fallback(fb_bg, fb_border, 2, 4, cm)

## Returns a 9-patch StyleBox for panel variants: &"wood", &"card", &"header", &"plaque", &"screen".
static func make_panel_style(
	variant: StringName = &"wood",
	content_margins: Vector4i = Vector4i(12, 10, 12, 10),
	modulate: Color = Color.WHITE
) -> StyleBox:
	return make_nine_patch_style(variant, content_margins, modulate)

## Applies a panel stylebox override to a Panel or PanelContainer.
static func style_panel(
	panel: Control,
	variant: StringName = &"wood",
	content_margins: Vector4i = Vector4i(12, 10, 12, 10),
	modulate: Color = Color.WHITE
) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", make_panel_style(variant, content_margins, modulate))
	set_pixel_crisp(panel)

## Returns a 9-patch StyleBox for item slots (normal, selected, or hover).
static func make_slot_style(
	selected: bool = false,
	hover: bool = false,
	content_margins: Vector4i = Vector4i(4, 4, 4, 4),
	modulate: Color = Color.WHITE
) -> StyleBox:
	var key := &"slot_selected" if selected else (&"slot_hover" if hover else &"slot_normal")
	return make_nine_patch_style(key, content_margins, modulate)

## Applies item slot 9-patch styling to a slot PanelContainer.
static func style_slot(
	panel: Control,
	selected: bool = false,
	content_margins: Vector4i = Vector4i(4, 4, 4, 4),
	modulate: Color = Color.WHITE
) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", make_slot_style(selected, false, content_margins, modulate))
	set_pixel_crisp(panel)

## Applies wood or buriti-accent 9-patch button textures, font, and colors to a Button.
## Variants: &"wood", &"buriti".
static func apply_button_theme(
	btn: Button,
	variant: StringName = &"wood",
	font_size: int = 16,
	content_margins: Vector4i = Vector4i(-1, -1, -1, -1),
	modulate: Color = Color.WHITE,
	icon_max_size: int = 0,
	bold: bool = false
) -> Button:
	if btn == null:
		return null
	var is_buriti := (variant == &"buriti")
	var prefix := "btn_buriti_" if is_buriti else "btn_wood_"
	var effective_margins := content_margins
	if effective_margins.x < 0:
		effective_margins = Vector4i(22, 15, 22, 15) if is_buriti else Vector4i(16, 11, 16, 11)
	if is_buriti:
		btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 48.0)
	else:
		btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 40.0)

	var f := get_font(bold)
	if f != null:
		btn.add_theme_font_override("font", f)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_GOLD)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color("#8a7970"))
	btn.add_theme_color_override("font_outline_color", COLOR_INK)
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_constant_override("h_separation", 6)
	if icon_max_size > 0 and btn.icon != null:
		var tex_w := btn.icon.get_width()
		var tex_h := btn.icon.get_height()
		if tex_w > icon_max_size or tex_h > icon_max_size:
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", icon_max_size)
			if btn.text != "" and f != null:
				var text_w := f.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				var min_w := ceilf(text_w) + float(icon_max_size) + 6.0 + float(effective_margins.x + effective_margins.z) + 4.0
				btn.custom_minimum_size.x = maxf(btn.custom_minimum_size.x, min_w)
		else:
			btn.expand_icon = false
	elif icon_max_size > 0:
		btn.expand_icon = false

	var normal_sb := make_nine_patch_style(StringName(prefix + "normal"), effective_margins, modulate)
	var hover_mod := modulate.lightened(0.08) if get_texture(StringName(prefix + "hover")) == get_texture(StringName(prefix + "normal")) and get_texture(StringName(prefix + "normal")) != null else modulate
	var pressed_mod := modulate.darkened(0.12) if get_texture(StringName(prefix + "pressed")) == get_texture(StringName(prefix + "normal")) and get_texture(StringName(prefix + "normal")) != null else modulate

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", make_nine_patch_style(StringName(prefix + "hover"), effective_margins, hover_mod))
	btn.add_theme_stylebox_override("pressed", make_nine_patch_style(StringName(prefix + "pressed"), effective_margins, pressed_mod))
	btn.add_theme_stylebox_override("disabled", make_nine_patch_style(StringName(prefix + "disabled"), effective_margins, Color(0.7, 0.7, 0.7, 0.85)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_pixel_crisp(btn)
	return btn

## Creates a Button styled with wood or buriti-scale 9-patch art and optional crisp icon.
static func create_button(
	text_str: String,
	variant: StringName = &"wood",
	font_size: int = 16,
	icon_tex: Texture2D = null,
	modulate: Color = Color.WHITE,
	icon_max_size: int = 0,
	bold: bool = false
) -> Button:
	var btn := Button.new()
	btn.text = text_str
	if icon_tex != null:
		btn.icon = icon_tex
		btn.expand_icon = icon_max_size > 0
	return apply_button_theme(btn, variant, font_size, Vector4i(-1, -1, -1, -1), modulate, icon_max_size, bold)

## Creates a pixel-crisp NinePatchRect for a registered asset key (e.g. &"device_frame").
static func make_nine_patch_rect(key: StringName, draw_center: bool = true) -> NinePatchRect:
	var npr := NinePatchRect.new()
	var tex := get_texture(key)
	var pm := get_patch_margins(key)
	var spec: Dictionary = _asset_specs.get(key, {})
	npr.texture = tex
	npr.patch_margin_left = pm.x
	npr.patch_margin_top = pm.y
	npr.patch_margin_right = pm.z
	npr.patch_margin_bottom = pm.w
	var mode := NinePatchRect.AXIS_STRETCH_MODE_TILE if bool(spec.get("tile", false)) else NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	npr.axis_stretch_horizontal = mode
	npr.axis_stretch_vertical = mode
	npr.draw_center = draw_center
	set_pixel_crisp(npr)
	return npr

## Styles a ProgressBar (e.g. HUD energy bar) using a wood 9-patch track and Cerrado foliage fill.
static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = Color("#468232"),
	border_color: Color = COLOR_LEAF
) -> void:
	if bar == null:
		return
	bar.custom_minimum_size.y = maxf(bar.custom_minimum_size.y, 24.0)
	bar.add_theme_stylebox_override("background", make_nine_patch_style(&"progress_track", Vector4i(0, 0, 0, 0), Color.WHITE))
	var fill_sb := make_flat_fallback(fill_color, border_color, 1, 2, Vector4i(0, 0, 0, 0))
	fill_sb.expand_margin_left = -5.0
	fill_sb.expand_margin_right = -5.0
	fill_sb.expand_margin_top = -5.0
	fill_sb.expand_margin_bottom = -5.0
	bar.add_theme_stylebox_override("fill", fill_sb)
	set_pixel_crisp(bar)

## Builds a fallback StyleBoxFlat in the Cerrado palette when a texture is unavailable.
static func make_flat_fallback(
	bg: Color,
	border: Color,
	border_w: int = 2,
	radius: int = 4,
	content_margins: Vector4i = Vector4i(10, 8, 10, 8)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if content_margins.x >= 0:
		sb.content_margin_left = float(content_margins.x)
		sb.content_margin_top = float(content_margins.y)
		sb.content_margin_right = float(content_margins.z)
		sb.content_margin_bottom = float(content_margins.w)
	return sb

## Returns true when the viewport/window is narrow, small, or portrait (compact handheld mode).
## Checks both vp_size and DisplayServer.window_get_size() because stretch_mode="canvas_items" + "expand"
## keeps vp_size.x at 1280 on narrow/portrait windows while shrinking/expanding window dimensions.
static func is_compact_viewport(vp_size: Vector2) -> bool:
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return false
	var aspect := vp_size.x / vp_size.y
	if vp_size.x < 960.0 or vp_size.y < 540.0 or aspect < 1.25:
		return true
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.x > 0.0 and win_size.y > 0.0:
		var win_aspect := win_size.x / win_size.y
		if win_size.x < 960.0 or win_size.y < 540.0 or win_aspect < 1.25:
			return true
	return false

## Returns true when the physical window or viewport is taller than wide (or near-square portrait).
static func is_portrait_viewport(vp_size: Vector2) -> bool:
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return false
	if (vp_size.x / vp_size.y) < 1.15:
		return true
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.x > 0.0 and win_size.y > 0.0 and (win_size.x / win_size.y) < 1.15:
		return true
	return false

## Returns a scale boost (> 1.0) on narrow physical windows under canvas_items+expand
## so HUD/modal text stays legible when Godot downscales 1280px logical width.
static func get_compact_boost(vp_size: Vector2) -> float:
	var win_size := Vector2(DisplayServer.window_get_size())
	var ref_w := win_size.x if win_size.x > 0.0 else vp_size.x
	if ref_w <= 0.0 or ref_w >= 960.0:
		return 1.0
	return clampf(1080.0 / ref_w, 1.15, 1.55)

## Returns a clean responsive UI scale factor relative to the 1280x720 baseline.
static func get_ui_scale(vp_size: Vector2) -> float:
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return 1.0
	var ratio := minf(vp_size.x / 1280.0, vp_size.y / 720.0)
	return clampf(ratio, 0.72, 1.35)

## Scales a base font size cleanly for the active viewport.
static func get_responsive_font_size(base_size: int, vp_size: Vector2, min_size: int = 11) -> int:
	return maxi(min_size, int(roundf(float(base_size) * get_ui_scale(vp_size))))
