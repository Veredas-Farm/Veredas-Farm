class_name CelularAppArtesanal
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"AGROINDÚSTRIA CAIPIRA & MANUFATURA" if layout.modo_layout != "handheld_portrait" else "AGROINDÚSTRIA ARTESANAL",
		"artesanal",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)

	var receitas: Array[Dictionary] = []
	if ResourceRegistry != null and "receitas_craft" in ResourceRegistry:
		receitas = ResourceRegistry.receitas_craft

	if receitas.is_empty():
		celular.construir_cartao_informativo(
			"artesanal",
			"Bancada Artesanal do Cerrado",
			"Nenhuma receita cadastrada na bancada artesanal no momento.",
			"Transforme matérias-primas da roça em produtos artesanais de maior valor comercial."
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

	var energia_atual: float = 0.0
	if GameManager != null and is_instance_valid(GameManager.player) and "current_energy" in GameManager.player:
		energia_atual = float(GameManager.player.current_energy)

	for receita: Dictionary in receitas:
		var estacao: String = str(receita.get("estacao", "Bancada Artesanal"))
		var ing_id: StringName = StringName(receita.get("ingrediente_id", &""))
		var ing_qtd_nec: int = int(receita.get("ingrediente_qtd", 1))
		var prod_id: StringName = StringName(receita.get("produto_id", &""))
		var prod_qtd: int = int(receita.get("produto_qtd", 1))
		var energia_custo: float = float(receita.get("energia_custo", 5.0))

		var ing_res: ItemResource = ResourceRegistry.get_item(ing_id) if ResourceRegistry != null else null
		var prod_res: ItemResource = ResourceRegistry.get_item(prod_id) if ResourceRegistry != null else null

		var nome_ing: String = ing_res.display_name if (ing_res != null and ing_res.display_name != "") else str(ing_id)
		var nome_prod: String = prod_res.display_name if (prod_res != null and prod_res.display_name != "") else str(prod_id)

		var qtd_na_mochila: int = celular.contar_item_inventario(ing_id)
		var tem_ingrediente: bool = (qtd_na_mochila >= ing_qtd_nec)
		var tem_energia: bool = (energia_atual >= energia_custo)
		var pode_produzir: bool = (prod_res != null and tem_ingrediente and tem_energia)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", layout.iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", layout.sz_int(10))
		card.add_child(hb)

		var icone_exibir: Texture2D = prod_res.icon if (prod_res != null and prod_res.icon != null) else UITheme.get_texture(&"app_artesanal")
		if icone_exibir != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(layout.sz(46.0), layout.sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, tem_ingrediente, Vector4i(6, 6, 6, 6))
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

		var titulo_prod := "%s (x%d)" % [nome_prod, prod_qtd] if prod_qtd > 1 else nome_prod
		var lbl_n := UITheme.create_label(titulo_prod, layout.fs(14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
		lbl_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_n)

		var lbl_est := UITheme.create_label(estacao, layout.fs(11), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
		lbl_est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_est)

		var cor_req: Color = UITheme.COLOR_LEAF if tem_ingrediente else UITheme.COLOR_BURITI_EMBER
		var lbl_req := UITheme.create_label(
			"Req: %s (%d/%d)  |  -%d Energia" % [nome_ing, qtd_na_mochila, ing_qtd_nec, int(energia_custo)],
			layout.fs(12), cor_req, 2, UITheme.COLOR_INK, false
		)
		lbl_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_req)

		var variante_btn: StringName = &"buriti" if pode_produzir else &"wood"
		var btn_craft := UITheme.create_button("Produzir", variante_btn, layout.fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(btn_craft, variante_btn, layout.fs(13), layout.iv(16, 12, 16, 12), Color.WHITE, 0, false)
		btn_craft.custom_minimum_size = Vector2(layout.sz(112.0), maxf(48.0, layout.sz(46.0)))
		btn_craft.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_craft.disabled = not pode_produzir
		btn_craft.pressed.connect(func() -> void:
			_executar_craft_artesanal(celular, receita, ing_res, prod_res, nome_ing, nome_prod)
		)
		hb.add_child(btn_craft)

static func _executar_craft_artesanal(
	celular: CelularUI,
	receita: Dictionary,
	ing_res: ItemResource,
	prod_res: ItemResource,
	nome_ing: String,
	nome_prod: String
) -> void:
	if GameManager == null or not is_instance_valid(GameManager.inventory_manager):
		return
	if prod_res == null:
		celular.mostrar_notificacao("Erro: produto artesanal não encontrado no catálogo.")
		return

	var ing_id: StringName = StringName(receita.get("ingrediente_id", &""))
	var ing_qtd_nec: int = int(receita.get("ingrediente_qtd", 1))
	var prod_qtd: int = int(receita.get("produto_qtd", 1))
	var energia_custo: float = float(receita.get("energia_custo", 5.0))

	if celular.contar_item_inventario(ing_id) < ing_qtd_nec:
		celular.mostrar_notificacao("Falta %s para produzir %s." % [nome_ing, nome_prod])
		return

	var player = GameManager.player
	if is_instance_valid(player) and "current_energy" in player:
		if float(player.current_energy) < energia_custo:
			celular.mostrar_notificacao("Energia insuficiente! Descanse ou coma algo antes.")
			return

	var inv: InventoryManager = GameManager.inventory_manager
	var removido := false
	if ing_res != null and inv.has_method("remove_item"):
		removido = inv.remove_item(ing_res, ing_qtd_nec)
	elif inv.has_method("remove_item_by_id"):
		removido = inv.remove_item_by_id(ing_id, ing_qtd_nec)

	if not removido:
		celular.mostrar_notificacao("Não foi possível consumir %s da mochila." % nome_ing)
		return

	if is_instance_valid(player):
		if player.has_method("consume_energy"):
			player.consume_energy(energia_custo)
		elif "current_energy" in player:
			player.current_energy = maxf(0.0, float(player.current_energy) - energia_custo)

	inv.add_item(prod_res, prod_qtd)
	celular.mostrar_notificacao("Produziu %dx %s na bancada artesanal!" % [prod_qtd, nome_prod])
	celular.atualizar_tela_atual()
