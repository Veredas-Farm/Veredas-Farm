class_name CelularAppEncomendas
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"CONTRATOS DE ENCOMENDAS & EXPORTAÇÃO" if layout.modo_layout != "handheld_portrait" else "CONTRATOS & ENCOMENDAS",
		"encomendas",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)

	var contratos: Array[Dictionary] = GameManager.contratos_ativos if GameManager != null else []

	if contratos.is_empty():
		celular.construir_cartao_informativo(
			"encomendas",
			"Nenhum Contrato Ativo Hoje",
			"As cooperativas e empórios não publicaram novas encomendas para hoje.",
			"Avance os dias na fazenda para receber novas propostas de entrega com prazo limitado."
		)
		return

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

	for i in range(contratos.size()):
		var contrato: Dictionary = contratos[i]
		var titulo: String = str(contrato.get("titulo", "Encomenda Regional"))
		var item_id: StringName = StringName(contrato.get("item_id", &""))
		var qtd_nec: int = int(contrato.get("qtd", 1))
		var recompensa: int = int(contrato.get("recompensa", 100))
		var dias_restantes: int = int(contrato.get("dias_restantes", 1))

		var item_res: ItemResource = ResourceRegistry.get_item(item_id) if ResourceRegistry != null else null
		var nome_item: String = item_res.display_name if (item_res != null and item_res.display_name != "") else str(item_id)
		var qtd_mochila: int = celular.contar_item_inventario(item_id)
		var pode_entregar: bool = (qtd_mochila >= qtd_nec)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", layout.iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", layout.sz_int(10))
		card.add_child(hb)

		var icone_exibir: Texture2D = item_res.icon if (item_res != null and item_res.icon != null) else UITheme.get_texture(&"app_encomendas")
		if icone_exibir != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(layout.sz(46.0), layout.sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, pode_entregar, Vector4i(6, 6, 6, 6))
			hb.add_child(slot_ic)

			var tra := TextureRect.new()
			layout.configurar_icone_pixel(tra, icone_exibir, Vector2(layout.sz(32.0), layout.sz(32.0)))
			tra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_ic.add_child(tra)

		var vb_txt := VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_txt.add_theme_constant_override("separation", layout.sz_int(2))
		hb.add_child(vb_txt)

		var lbl_tit := UITheme.create_label(titulo, layout.fs(14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
		lbl_tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_tit)

		var cor_prazo: Color = UITheme.COLOR_BURITI_EMBER if dias_restantes <= 1 else UITheme.COLOR_WATER
		var txt_prazo := "Último dia!" if dias_restantes <= 1 else "Prazo: %d dias" % dias_restantes
		var lbl_prazo := UITheme.create_label(
			"%s  •  Prêmio: R$ %d,00" % [txt_prazo, recompensa],
			layout.fs(11), cor_prazo, 2, UITheme.COLOR_INK, false
		)
		lbl_prazo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_prazo)

		var cor_qtd: Color = UITheme.COLOR_LEAF if pode_entregar else UITheme.COLOR_TEXT_SUB
		var lbl_req := UITheme.create_label(
			"Solicitado: %s (%d/%d na mochila)" % [nome_item, qtd_mochila, qtd_nec],
			layout.fs(12), cor_qtd, 2, UITheme.COLOR_INK, false
		)
		lbl_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_req)
