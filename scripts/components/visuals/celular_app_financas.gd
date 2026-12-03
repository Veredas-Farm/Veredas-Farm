class_name CelularAppFinancas
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"FINANÇAS, CAIXA & CRÉDITO RURAL" if layout.modo_layout != "handheld_portrait" else "FINANÇAS & CRÉDITO",
		"financas",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)
	var eh_retrato := (layout.modo_layout == "handheld_portrait")
	var saldo := int(GameManager.get_player_money()) if GameManager else 0

	var vb_esq := VBoxContainer.new()
	vb_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_esq.add_theme_constant_override("separation", layout.sz_int(8))

	var vb_retrato: VBoxContainer = null
	var split_fin: HBoxContainer = null

	if eh_retrato:
		var scroll_retrato := ScrollContainer.new()
		scroll_retrato.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll_retrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_retrato.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		container.add_child(scroll_retrato)

		vb_retrato = VBoxContainer.new()
		vb_retrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_retrato.add_theme_constant_override("separation", layout.sz_int(8))
		scroll_retrato.add_child(vb_retrato)
		vb_retrato.add_child(vb_esq)
	else:
		split_fin = HBoxContainer.new()
		split_fin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split_fin.add_theme_constant_override("separation", layout.sz_int(12))
		container.add_child(split_fin)

		var scroll_esq := ScrollContainer.new()
		scroll_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll_esq.size_flags_stretch_ratio = 1.05
		scroll_esq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		split_fin.add_child(scroll_esq)
		scroll_esq.add_child(vb_esq)

	# Card Saldo & Dívidas
	var card_caixa := PanelContainer.new()
	UITheme.style_panel(card_caixa, &"card", layout.iv(12, 10, 12, 10))
	vb_esq.add_child(card_caixa)

	var vbox_c := VBoxContainer.new()
	vbox_c.add_theme_constant_override("separation", layout.sz_int(4))
	card_caixa.add_child(vbox_c)

	var hb_saldo := HBoxContainer.new()
	hb_saldo.add_theme_constant_override("separation", layout.sz_int(8))
	vbox_c.add_child(hb_saldo)

	var ic_c := TextureRect.new()
	layout.configurar_icone_pixel(ic_c, UITheme.get_texture(&"icon_coin"), Vector2(layout.sz(22.0), layout.sz(22.0)))
	ic_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb_saldo.add_child(ic_c)

	var lbl_s_fin := UITheme.create_label("SALDO EM CONTA: R$ %d,00" % saldo, layout.fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	lbl_s_fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_s_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_saldo.add_child(lbl_s_fin)

	vbox_c.add_child(UITheme.create_label("Dívida Cooperativa: R$ %d,00" % celular.divida_cooperativa, layout.fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false))
	vbox_c.add_child(UITheme.create_label("Dívida Pronaf: R$ %d,00" % celular.divida_pronaf, layout.fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, false))

	# Cooperativa Regional
	var card_coop := PanelContainer.new()
	UITheme.style_panel(card_coop, &"card", layout.iv(12, 10, 12, 10))
	vb_esq.add_child(card_coop)

	var vb_coop := VBoxContainer.new()
	vb_coop.add_theme_constant_override("separation", layout.sz_int(6))
	card_coop.add_child(vb_coop)

	var lbl_coop := UITheme.create_label("Cooperativa Regional (Juros 15%)", layout.fs(13), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	lbl_coop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_coop.add_child(lbl_coop)

	if celular.divida_cooperativa == 0:
		var b_c := UITheme.create_button("Tomar Crédito R$ 1.000", &"wood", layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_c, &"wood", layout.fs(13), layout.iv(16, 10, 16, 10), Color.WHITE, 0, false)
		b_c.custom_minimum_size.y = maxf(40.0, layout.sz(40.0))
		b_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_c.pressed.connect(func() -> void:
			GameManager.add_money(1000.0)
			celular.divida_cooperativa = 1150
			celular.registrar_transacao("Crédito Cooperativa +R$ 1.000 (Dívida R$ 1.150)")
			celular.mostrar_notificacao("Crédito de R$ 1.000 liberado!")
			celular.atualizar_tela_atual()
		)
		vb_coop.add_child(b_c)
	else:
		var b_q := UITheme.create_button("Quitar Cooperativa (R$ %d)" % celular.divida_cooperativa, &"buriti", layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_q, &"buriti", layout.fs(13), layout.iv(20, 12, 20, 12), Color.WHITE, 0, false)
		b_q.custom_minimum_size.y = maxf(48.0, layout.sz(46.0))
		b_q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_q.pressed.connect(func() -> void:
			if GameManager.spend_money(float(celular.divida_cooperativa)):
				celular.registrar_transacao("Quitação Cooperativa -R$ %d" % celular.divida_cooperativa)
				celular.divida_cooperativa = 0
				celular.mostrar_notificacao("Dívida com a Cooperativa quitada!")
				celular.atualizar_tela_atual()
			else:
				celular.mostrar_notificacao("Saldo insuficiente para quitar a Cooperativa.")
		)
		vb_coop.add_child(b_q)

	# Pronaf
	var card_pro := PanelContainer.new()
	UITheme.style_panel(card_pro, &"card", layout.iv(12, 10, 12, 10))
	vb_esq.add_child(card_pro)

	var vb_pro := VBoxContainer.new()
	vb_pro.add_theme_constant_override("separation", layout.sz_int(6))
	card_pro.add_child(vb_pro)

	var lbl_pro := UITheme.create_label("Pronaf Agricultura Familiar (Juros 4%)", layout.fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, true)
	lbl_pro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_pro.add_child(lbl_pro)

	if celular.divida_pronaf == 0:
		var b_p := UITheme.create_button("Financiar R$ 500 Subsidiado", &"wood", layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_p, &"wood", layout.fs(13), layout.iv(16, 10, 16, 10), Color.WHITE, 0, false)
		b_p.custom_minimum_size.y = maxf(40.0, layout.sz(40.0))
		b_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_p.pressed.connect(func() -> void:
			GameManager.add_money(500.0)
			celular.divida_pronaf = 520
			celular.registrar_transacao("Pronaf liberado +R$ 500 (Dívida R$ 520)")
			celular.mostrar_notificacao("Pronaf de R$ 500 liberado!")
			celular.atualizar_tela_atual()
		)
		vb_pro.add_child(b_p)
	else:
		var b_qp := UITheme.create_button("Quitar Pronaf (R$ %d)" % celular.divida_pronaf, &"buriti", layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_qp, &"buriti", layout.fs(13), layout.iv(20, 12, 20, 12), Color.WHITE, 0, false)
		b_qp.custom_minimum_size.y = maxf(48.0, layout.sz(46.0))
		b_qp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_qp.pressed.connect(func() -> void:
			if GameManager.spend_money(float(celular.divida_pronaf)):
				celular.registrar_transacao("Quitação Pronaf -R$ %d" % celular.divida_pronaf)
				celular.divida_pronaf = 0
				celular.mostrar_notificacao("Financiamento Pronaf quitado!")
				celular.atualizar_tela_atual()
			else:
				celular.mostrar_notificacao("Saldo insuficiente para quitar o Pronaf.")
		)
		vb_pro.add_child(b_qp)

	# Extrato
	var card_ext := PanelContainer.new()
	card_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_ext, &"card", layout.iv(14, 12, 14, 12))
	if eh_retrato:
		card_ext.custom_minimum_size.y = layout.sz(170.0)
		vb_retrato.add_child(card_ext)
	else:
		card_ext.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_fin.add_child(card_ext)

	var vb_dir := VBoxContainer.new()
	vb_dir.add_theme_constant_override("separation", layout.sz_int(8))
	card_ext.add_child(vb_dir)

	vb_dir.add_child(UITheme.create_label("HISTÓRICO & EXTRATO BANCÁRIO:", layout.fs(14), UITheme.COLOR_WOOD_TRIM, 2, UITheme.COLOR_INK, true))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb_dir.add_child(scroll)

	var vb_ext := VBoxContainer.new()
	vb_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_ext.add_theme_constant_override("separation", layout.sz_int(6))
	scroll.add_child(vb_ext)

	for linha in celular.historico_transacoes:
		var l := UITheme.create_label("• " + linha, layout.fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_ext.add_child(l)
