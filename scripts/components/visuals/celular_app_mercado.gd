class_name CelularAppMercado
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"AGROSHOP — INSUMOS & SEMENTES" if layout.modo_layout != "handheld_portrait" else "AGROSHOP — SEMENTES",
		"mercado",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)

	var catalogo := _obter_todos_itens_compraveis()
	if catalogo.is_empty():
		var card_vazio := PanelContainer.new()
		card_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card_vazio, &"card", layout.iv(16, 16, 16, 16))
		container.add_child(card_vazio)

		var lbl_vazio := UITheme.create_label("Nenhum item disponível no catálogo do AgroShop.", layout.fs(15), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vazio.add_child(lbl_vazio)
		return

	var banner_frete := PanelContainer.new()
	UITheme.style_panel(banner_frete, &"plaque", layout.iv(12, 6, 12, 6))
	container.add_child(banner_frete)

	var lbl_frete := UITheme.create_label(
		"Entrega via Carreta: compras feitas hoje chegam amanhã às 08:00 na caçamba.",
		layout.fs(12),
		UITheme.COLOR_WATER,
		2,
		UITheme.COLOR_INK,
		false
	)
	lbl_frete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_frete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_frete.add_child(lbl_frete)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = layout.colunas_mercado
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", layout.sz_int(10))
	grid.add_theme_constant_override("v_separation", layout.sz_int(10))
	scroll.add_child(grid)

	var trailer := celular.get_tree().get_first_node_in_group("trailer") as TrailerEntity

	for item_res: ItemResource in catalogo:
		var preco: int = int(item_res.base_buy_price)
		var id_item: StringName = item_res.id
		var nome_item: String = item_res.display_name if ("display_name" in item_res and item_res.display_name != "") else str(id_item)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", layout.iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", layout.sz_int(10))
		card.add_child(hb)

		if item_res.icon != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(layout.sz(46.0), layout.sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, false, Vector4i(6, 6, 6, 6))
			hb.add_child(slot_ic)

			var tra := TextureRect.new()
			layout.configurar_icone_pixel(tra, item_res.icon, Vector2(layout.sz(32.0), layout.sz(32.0)))
			tra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_ic.add_child(tra)

		var vb_txt := VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_txt.add_theme_constant_override("separation", layout.sz_int(3))
		hb.add_child(vb_txt)

		var lbl_n := UITheme.create_label(nome_item, layout.fs(14), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true)
		lbl_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_n)

		var pendentes_inicial: int = trailer.get_pending_order_count(id_item) if trailer != null else 0
		var lbl_p := UITheme.create_label(
			_formatar_status_item(celular.contar_item_inventario(id_item), pendentes_inicial, preco),
			layout.fs(12),
			UITheme.COLOR_LEAF,
			2,
			UITheme.COLOR_INK,
			false
		)
		lbl_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_p)

		var btn_c := UITheme.create_button("Comprar", &"buriti", layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(btn_c, &"buriti", layout.fs(13), layout.iv(18, 12, 18, 12), Color.WHITE, 0, false)
		btn_c.custom_minimum_size = Vector2(layout.sz(118.0), maxf(48.0, layout.sz(46.0)))
		btn_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_c.pressed.connect(func() -> void:
			var trailer_atual := celular.get_tree().get_first_node_in_group("trailer") as TrailerEntity
			if trailer_atual == null:
				celular.mostrar_notificacao("Serviço de entrega da carreta indisponível no mapa.")
				return

			if GameManager.spend_money(item_res.base_buy_price):
				trailer_atual.queue_agroshop_order(item_res, 1)
				celular.registrar_transacao("Pedido AgroShop: 1x %s (-R$ %d)" % [nome_item, preco])
				celular.mostrar_notificacao("Pedido pago (R$ %d)! 1x %s chega na carreta amanhã." % [preco, nome_item])
				var qtd_pend := trailer_atual.get_pending_order_count(id_item)
				lbl_p.text = _formatar_status_item(celular.contar_item_inventario(id_item), qtd_pend, preco)
			else:
				celular.mostrar_notificacao("Saldo insuficiente para comprar %s." % nome_item)
		)
		hb.add_child(btn_c)

static func _formatar_status_item(na_mochila: int, na_carreta_amanha: int, preco: int) -> String:
	if na_carreta_amanha > 0:
		return "Mochila: %d | A caminho: %d | R$ %d,00" % [na_mochila, na_carreta_amanha, preco]
	return "Mochila: %d  |  R$ %d,00" % [na_mochila, preco]

static func _obter_todos_itens_compraveis() -> Array[ItemResource]:
	var itens_compraveis: Array[ItemResource] = []
	var ids_vistos: Dictionary = {}
	for res in ResourceRegistry.get_all_items():
		if res is ItemResource and res.has_category(GameEnums.CategoriesType.SEED):
			var item_res: ItemResource = res
			if item_res.has_category(GameEnums.CategoriesType.BUYABLE) and not ids_vistos.has(item_res.id):
				ids_vistos[item_res.id] = true
				itens_compraveis.append(item_res)
	itens_compraveis.sort_custom(func(a: ItemResource, b: ItemResource) -> bool:
		return a.base_buy_price < b.base_buy_price
	)
	return itens_compraveis
