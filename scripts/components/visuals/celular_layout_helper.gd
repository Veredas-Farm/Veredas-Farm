class_name CelularLayoutHelper
extends RefCounted

var modo_layout: String = "tablet"
var ui_mult: float = 1.0
var frame_mult: float = 1.0
var hud_mult: float = 1.0
var colunas_home: int = 3
var colunas_mercado: int = 2

func fs(base: int) -> int:
	return maxi(10, int(roundf(float(base) * ui_mult)))

func sz(base: float) -> float:
	return roundf(base * ui_mult)

func sz_int(base: int) -> int:
	return int(roundf(float(base) * ui_mult))

func iv(l: int, t: int, r: int, b: int) -> Vector4i:
	return Vector4i(
		int(roundf(float(l) * ui_mult)),
		int(roundf(float(t) * ui_mult)),
		int(roundf(float(r) * ui_mult)),
		int(roundf(float(b) * ui_mult))
	)

func hfs(base: int) -> int:
	return maxi(10, int(roundf(float(base) * hud_mult)))

func hsz(base: float) -> float:
	return roundf(base * hud_mult)

func configurar_icone_pixel(tra: TextureRect, tex: Texture2D, min_size: Vector2) -> void:
	tra.texture = tex
	UITheme.set_pixel_crisp(tra)
	tra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tra.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tra.custom_minimum_size = min_size

func adicionar_cabecalho_app(pai: Control, titulo: String, id_app_icone: String, on_voltar: Callable, on_fechar: Callable) -> void:
	var eh_tablet := (modo_layout == "tablet")
	var eh_retrato := (modo_layout == "handheld_portrait")

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", sz_int(8))
	pai.add_child(hbox)

	if not eh_tablet:
		var btn_voltar := UITheme.create_button(
			"Voltar" if eh_retrato else "Home",
			&"wood", fs(13), UITheme.get_texture(&"icon_back"), Color.WHITE, sz_int(16), false
		)
		UITheme.apply_button_theme(btn_voltar, &"wood", fs(13), iv(14, 10, 14, 10), Color.WHITE, sz_int(16), false)
		btn_voltar.custom_minimum_size = Vector2(sz(96.0 if eh_retrato else 108.0), maxf(40.0, sz(40.0)))
		btn_voltar.pressed.connect(on_voltar)
		hbox.add_child(btn_voltar)

	var painel_t := PanelContainer.new()
	painel_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_t.custom_minimum_size.y = maxf(48.0, sz(46.0))
	UITheme.style_panel(painel_t, &"header", iv(14 if eh_retrato else 18, 12, 14 if eh_retrato else 18, 12))
	hbox.add_child(painel_t)

	var hb_titulo := HBoxContainer.new()
	hb_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_titulo.add_theme_constant_override("separation", sz_int(8))
	painel_t.add_child(hb_titulo)

	if id_app_icone != "":
		var tex_app := UITheme.get_texture(StringName("app_" + id_app_icone))
		if tex_app != null:
			var ic := TextureRect.new()
			configurar_icone_pixel(ic, tex_app, Vector2(sz(20.0), sz(20.0)) if eh_retrato else Vector2(sz(22.0), sz(22.0)))
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb_titulo.add_child(ic)

	var lbl := UITheme.create_label(titulo, fs(13 if eh_retrato else 15), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if eh_retrato:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb_titulo.add_child(lbl)

	if not eh_tablet:
		var btn_fechar := UITheme.create_button(
			"" if eh_retrato else "[Esc]",
			&"buriti", fs(13), UITheme.get_texture(&"icon_close"), Color.WHITE, sz_int(16), false
		)
		UITheme.apply_button_theme(btn_fechar, &"buriti", fs(13), iv(16 if eh_retrato else 20, 12, 16 if eh_retrato else 20, 12), Color.WHITE, sz_int(16), false)
		btn_fechar.custom_minimum_size = Vector2(sz(52.0 if eh_retrato else 96.0), maxf(48.0, sz(46.0)))
		btn_fechar.pressed.connect(on_fechar)
		hbox.add_child(btn_fechar)
