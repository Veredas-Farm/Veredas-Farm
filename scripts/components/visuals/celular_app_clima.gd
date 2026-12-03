class_name CelularAppClima
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"BIOMA CERRADO, CLIMA EMBRAPA & ROTINA" if layout.modo_layout != "handheld_portrait" else "BIOMA CERRADO & CLIMA",
		"clima",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)
	var eh_retrato := (layout.modo_layout == "handheld_portrait")

	var dia = GameManager.current_day if GameManager else 1
	var mes = GameManager.current_month if GameManager else 1
	var estacao := celular.obter_nome_estacao()
	var clima := celular.obter_texto_clima()

	var scroll_root := ScrollContainer.new()
	scroll_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_root.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(scroll_root)

	var box_clima: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	box_clima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box_clima.add_theme_constant_override("separation", layout.sz_int(8 if eh_retrato else 12))
	scroll_root.add_child(box_clima)

	var card_clima := PanelContainer.new()
	card_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_clima.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if eh_retrato else Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_clima, &"card", layout.iv(12, 10, 12, 10) if eh_retrato else layout.iv(14, 14, 14, 14))
	box_clima.add_child(card_clima)

	var vb_c := VBoxContainer.new()
	vb_c.add_theme_constant_override("separation", layout.sz_int(6 if eh_retrato else 10))
	card_clima.add_child(vb_c)

	var lbl_b := UITheme.create_label("BOLETIM AGROMETEOROLÓGICO EMBRAPA", layout.fs(13 if eh_retrato else 14), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, true)
	lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_c.add_child(lbl_b)

	vb_c.add_child(UITheme.create_label("Calendário Rural: Dia %d (Mês %d)" % [dia, mes], layout.fs(13 if eh_retrato else 14), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false))
	vb_c.add_child(UITheme.create_label("Estação Sazonal: %s" % estacao, layout.fs(13 if eh_retrato else 14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false))
	var lbl_cond := UITheme.create_label("Condição Climática: %s" % clima, layout.fs(13 if eh_retrato else 14), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, false)
	lbl_cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_c.add_child(lbl_cond)

	if GameManager != null and is_instance_valid(GameManager.weather_system):
		var ws = GameManager.weather_system
		if ws.has_method("get_current_temperature"):
			vb_c.add_child(UITheme.create_label(
				"Temperatura Média: %.1f °C" % ws.get_current_temperature(),
				layout.fs(12 if eh_retrato else 13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false
			))
		var solo_txt := "Solo irrigado naturalmente pela chuva." if ws.is_raining() else "Solo seco — recomenda-se regar as lavouras."
		var lbl_solo := UITheme.create_label("Umidade do Solo: " + solo_txt, layout.fs(12 if eh_retrato else 13), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
		lbl_solo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_c.add_child(lbl_solo)

	var vb_dir := VBoxContainer.new()
	vb_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb_dir.add_theme_constant_override("separation", layout.sz_int(8 if eh_retrato else 10))
	box_clima.add_child(vb_dir)

	var card_eco := PanelContainer.new()
	card_eco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_eco, &"card", layout.iv(12, 10, 12, 10) if eh_retrato else layout.iv(14, 12, 14, 12))
	vb_dir.add_child(card_eco)

	var vb_e := VBoxContainer.new()
	vb_e.add_theme_constant_override("separation", layout.sz_int(5 if eh_retrato else 6))
	card_eco.add_child(vb_e)

	vb_e.add_child(UITheme.create_label("MANEJO ECOLÓGICO DO CERRADO:", layout.fs(13 if eh_retrato else 14), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, true))
	var lbl_eco := UITheme.create_label(
		"• Pequizeiros preservados atraem o Lobo-guará, cujo território afasta manadas de javalis.\n• Uso de Biofertilizante preserva abelhas nativas e eleva a produtividade.\n• Pressione [F11] a qualquer momento para alternar Tela Cheia.",
		layout.fs(12 if eh_retrato else 13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false
	)
	lbl_eco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_e.add_child(lbl_eco)
