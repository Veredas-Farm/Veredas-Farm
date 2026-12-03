class_name CelularAppInventario
extends RefCounted

static func construir(celular: CelularUI, container: Control, layout: CelularLayoutHelper) -> void:
	layout.adicionar_cabecalho_app(
		container,
		"MOCHILA PESSOAL & ITENS" if layout.modo_layout != "handheld_portrait" else "MOCHILA & ITENS",
		"inventario",
		func() -> void: celular.abrir_app("home"),
		func() -> void: celular.fechar_celular()
	)
	var eh_retrato := (layout.modo_layout == "handheld_portrait")

	var itens := celular.obter_itens_inventario()
	if itens.is_empty():
		var card_vazio := PanelContainer.new()
		card_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card_vazio, &"card", layout.iv(16, 16, 16, 16))
		container.add_child(card_vazio)

		var lbl_vazio := UITheme.create_label("Sua mochila está vazia no momento.", layout.fs(15), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vazio.add_child(lbl_vazio)
		return

	var split_box: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	split_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split_box.add_theme_constant_override("separation", layout.sz_int(12))
	container.add_child(split_box)

	var card_grade := PanelContainer.new()
	card_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_grade.size_flags_stretch_ratio = 1.0 if eh_retrato else 1.15
	UITheme.style_panel(card_grade, &"card", layout.iv(10, 10, 10, 10))
	split_box.add_child(card_grade)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_grade.add_child(scroll)

	var grid_mochila := GridContainer.new()
	grid_mochila.columns = 5 if layout.modo_layout == "tablet" else 4
	grid_mochila.add_theme_constant_override("h_separation", layout.sz_int(8))
	grid_mochila.add_theme_constant_override("v_separation", layout.sz_int(8))
	grid_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid_mochila)

	var selecionado_entry: Dictionary = {}
	for i in range(itens.size()):
		var entry := itens[i]
		if celular.item_selecionado_id == &"" or celular.contar_item_inventario(celular.item_selecionado_id) <= 0:
			celular.item_selecionado_id = entry["id"]
		if entry["id"] == celular.item_selecionado_id and selecionado_entry.is_empty():
			selecionado_entry = entry
		grid_mochila.add_child(_criar_botao_slot(celular, layout, entry, int(entry.get("slot_idx", i))))

	if not selecionado_entry.is_empty():
		_construir_painel_detalhes(celular, layout, split_box, selecionado_entry)

static func _construir_painel_detalhes(celular: CelularUI, layout: CelularLayoutHelper, split_box: BoxContainer, selecionado_entry: Dictionary) -> void:
	var res = selecionado_entry["resource"]
	var nome_item: String = res.display_name if (res and "display_name" in res and res.display_name != "") else (res.name if (res and "name" in res) else str(selecionado_entry["id"]))
	var desc_item: String = res.description if (res and "description" in res and res.description != "") else "Item coletado ou adquirido na fazenda."
	var icone_item: Texture2D = res.icon if (res and "icon" in res) else null

	var card_det := PanelContainer.new()
	card_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_det.size_flags_stretch_ratio = 1.0
	UITheme.style_panel(card_det, &"card", layout.iv(14, 12, 14, 12))
	split_box.add_child(card_det)

	var scroll_det := ScrollContainer.new()
	scroll_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_det.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_det.add_child(scroll_det)

	var vbox_d := VBoxContainer.new()
	vbox_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_d.add_theme_constant_override("separation", layout.sz_int(10))
	scroll_det.add_child(vbox_d)

	var hb_item_top := HBoxContainer.new()
	hb_item_top.add_theme_constant_override("separation", layout.sz_int(12))
	vbox_d.add_child(hb_item_top)

	if icone_item != null:
		var moldura_ic := PanelContainer.new()
		moldura_ic.custom_minimum_size = Vector2(layout.sz(58.0), layout.sz(58.0))
		UITheme.style_slot(moldura_ic, true, Vector4i(8, 8, 8, 8))
		hb_item_top.add_child(moldura_ic)

		var ic_grande := TextureRect.new()
		layout.configurar_icone_pixel(ic_grande, icone_item, Vector2(layout.sz(40.0), layout.sz(40.0)))
		ic_grande.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic_grande.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		moldura_ic.add_child(ic_grande)

	var vb_tit := VBoxContainer.new()
	vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_tit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb_tit.add_theme_constant_override("separation", layout.sz_int(4))
	hb_item_top.add_child(vb_tit)

	var lbl_nome_item := UITheme.create_label(nome_item, layout.fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	lbl_nome_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_tit.add_child(lbl_nome_item)

	vb_tit.add_child(UITheme.create_label(
		"Quantidade na Mochila: %d" % celular.contar_item_inventario(celular.item_selecionado_id),
		layout.fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false
	))

	var lbl_desc := UITheme.create_label(desc_item, layout.fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox_d.add_child(lbl_desc)

	var atributos := _obter_linhas_atributos_item(res)
	if not atributos.is_empty():
		var card_attr := PanelContainer.new()
		UITheme.style_panel(card_attr, &"plaque", layout.iv(10, 8, 10, 8))
		vbox_d.add_child(card_attr)

		var vb_attr := VBoxContainer.new()
		vb_attr.add_theme_constant_override("separation", layout.sz_int(4))
		card_attr.add_child(vb_attr)

		for info: Dictionary in atributos:
			var lbl_attr := UITheme.create_label(info["texto"], layout.fs(12), info["cor"], 2, UITheme.COLOR_INK, false)
			lbl_attr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb_attr.add_child(lbl_attr)

static func _obter_linhas_atributos_item(res: Resource) -> Array[Dictionary]:
	var linhas: Array[Dictionary] = []
	if res == null:
		return linhas

	if res is ToolResource:
		var tool_res := res as ToolResource
		var desc_acao := _obter_descricao_acao_ferramenta(tool_res.action_type)
		if desc_acao != "":
			linhas.append({
				"texto": "Função: %s (Nível %d)" % [desc_acao, tool_res.power_level],
				"cor": UITheme.COLOR_WATER
			})
		linhas.append({
			"texto": "Custo de Uso: -%.0f Energia" % tool_res.energy_cost,
			"cor": UITheme.COLOR_BURITI_EMBER
		})

	if res is ConsumableResource:
		var cons_res := res as ConsumableResource
		linhas.append({
			"texto": "Consumível: Recupera +%.0f de Energia" % cons_res.energy_restored,
			"cor": UITheme.COLOR_LEAF
		})

	if res is ItemResource:
		var item_res := res as ItemResource
		if item_res.has_category(GameEnums.CategoriesType.SELLABLE) and item_res.base_sell_price > 0.0:
			linhas.append({
				"texto": "Valor de Venda (Carreta): R$ %.2f / un." % item_res.base_sell_price,
				"cor": UITheme.COLOR_GOLD
			})

	return linhas

static func _obter_descricao_acao_ferramenta(action_type: GameEnums.ToolActionType) -> String:
	match action_type:
		GameEnums.ToolActionType.HOE:
			return "Ara a terra para plantio"
		GameEnums.ToolActionType.WATERING_CAN:
			return "Irriga o solo arado"
		GameEnums.ToolActionType.AXE:
			return "Corta árvores e madeira"
		GameEnums.ToolActionType.PICKAXE:
			return "Quebra pedras e rochas"
		GameEnums.ToolActionType.SCYTHE:
			return "Limpa o mato"
		GameEnums.ToolActionType.MACHETE:
			return "Limpa o mato e colhe cana-de-açúcar"
		GameEnums.ToolActionType.HAND:
			return "Manuseio manual"
		_:
			return ""

static func _criar_botao_slot(celular: CelularUI, layout: CelularLayoutHelper, entry: Dictionary, indice: int) -> Button:
	var id_item: StringName = entry["id"]
	var qtd: int = entry["qtd"]
	var res = entry["resource"]
	var selecionado: bool = (id_item == celular.item_selecionado_id)

	var btn_slot := Button.new()
	btn_slot.custom_minimum_size = Vector2(layout.sz(56.0), layout.sz(56.0))
	btn_slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_slot.add_theme_stylebox_override("normal", UITheme.make_slot_style(selecionado, false, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("hover", UITheme.make_slot_style(selecionado, true, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("pressed", UITheme.make_slot_style(true, false, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UITheme.set_pixel_crisp(btn_slot)

	btn_slot.pressed.connect(func() -> void:
		celular.item_selecionado_id = id_item
		if is_instance_valid(GameManager.inventory_manager) and GameManager.inventory_manager.has_method("select_slot"):
			GameManager.inventory_manager.select_slot(indice)
		celular.atualizar_tela_atual()
	)

	if res != null and "icon" in res and res.icon != null:
		var tex_r := TextureRect.new()
		layout.configurar_icone_pixel(tex_r, res.icon, Vector2(layout.sz(34.0), layout.sz(34.0)))
		tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_r.offset_left = layout.sz(8.0)
		tex_r.offset_top = layout.sz(6.0)
		tex_r.offset_right = -layout.sz(8.0)
		tex_r.offset_bottom = -layout.sz(12.0)
		tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_slot.add_child(tex_r)

	var lbl_q := UITheme.create_label("x%d" % qtd, layout.fs(12), Color.WHITE, 2, UITheme.COLOR_INK, false)
	lbl_q.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_q.offset_left = -layout.sz(46.0)
	lbl_q.offset_top = -layout.sz(24.0)
	lbl_q.offset_right = -layout.sz(9.0)
	lbl_q.offset_bottom = -layout.sz(8.0)
	lbl_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_slot.add_child(lbl_q)

	return btn_slot
