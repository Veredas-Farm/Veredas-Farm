class_name MainMenu
extends Control

## Abertura animada em pixel art (câmera descendo do céu azul com feixe de luz e tucano distante)
## seguida da logo Veredas Farm e menu tradicional funcional.

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")
#const UserSettings = preload("res://scripts/core/user_settings.gd")

const GAME_SCENE_PATH := "res://scenes/mundo/jogo.tscn"

const TEX_LOGO: Texture2D = preload("res://assets/sprites/menu/logo_veredas_farm.png")
const TEX_AERIAL: Texture2D = preload("res://assets/sprites/menu/aerial_valley.png")
const TEX_MOUNTAINS: Texture2D = preload("res://assets/sprites/menu/layer_mountains.png")
const TEX_FG_PALMS: Texture2D = preload("res://assets/sprites/menu/layer_foreground_palms.png")
const TEX_CLOUDS: Texture2D = preload("res://assets/sprites/menu/clouds_wispy.png")
const TEX_SUN_FLARE: Texture2D = preload("res://assets/sprites/menu/sun_flare.png")
const TEX_TOUCAN_SHEET: Texture2D = preload("res://assets/sprites/menu/toucan_fly_sheet.png")

const STREAM_MUSIC: AudioStream = preload("res://assets/audio/music/veredas_indie1.mp3")
const STREAM_BIRDS: AudioStream = preload("res://assets/audio/sfx/environment/sfx_morning_birds.mp3")

const INTRO_SKY_HOLD := 1.15
const INTRO_DESCENT_END := 4.75
const INTRO_REVEAL_END := 5.65

# Posições aproximadas do rio e chaminé na textura aerial_valley.png (688x384)
const RIVER_GLINT_POINTS: Array[Vector2] = [
	Vector2(465, 62), Vector2(510, 82), Vector2(455, 102), Vector2(432, 118),
	Vector2(380, 128), Vector2(325, 142), Vector2(342, 162), Vector2(314, 180),
	Vector2(262, 192), Vector2(226, 202), Vector2(208, 220), Vector2(236, 240),
	Vector2(262, 260), Vector2(290, 280), Vector2(328, 300), Vector2(346, 320),
	Vector2(376, 340), Vector2(374, 360), Vector2(358, 376),
]
const CHIMNEY_POS := Vector2(495, 218)

var _elapsed: float = 0.0
var _anim_clock: float = 0.0
var _intro_done: bool = false
var _transitioning: bool = false

# Camadas do cenário
var _sky_layer: _PixelSkyLayer
var _clouds_node: Node2D
var _cloud_sprites: Array[Dictionary] = []
var _sun_flare_node: _PixelSunRig
var _mountains_sprite: Sprite2D
var _toucan_sprite: AnimatedSprite2D
var _aerial_world: Node2D
var _aerial_sprite: Sprite2D
var _aerial_effects: _AerialPixelEffects
var _fg_palms_sprite: Sprite2D

# UI & Menu
var _ui_layer: Control
var _logo_holder: Control
var _logo_rect: TextureRect
var _menu_panel: PanelContainer
var _btn_continuar: Button
var _lbl_save_info: Label
var _btn_novo_jogo: Button
var _btn_opcoes: Button
var _btn_creditos: Button
var _btn_sair: Button
var _lbl_skip_hint: Label
var _lbl_versao: Label

# Modais
var _modal_overlay: ColorRect
var _modal_center: CenterContainer
var _confirm_panel: PanelContainer
var _options_panel: PanelContainer
var _credits_panel: PanelContainer
var _fade_rect: ColorRect

# Controles de Opções
var _slider_master: HSlider
var _slider_music: HSlider
var _slider_sfx: HSlider
var _lbl_master_val: Label
var _lbl_music_val: Label
var _lbl_sfx_val: Label
var _chk_fullscreen: CheckButton
var _chk_vsync: CheckButton
var _chk_skip_intro: CheckButton

# Áudio
var _music_player: AudioStreamPlayer
var _birds_player: AudioStreamPlayer
var _web_audio_started: bool = false


func _ready() -> void:
	add_to_group("main_menu")
	get_tree().paused = false
	UserSettings.ensure_loaded()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_construir_cenario()
	_construir_audio()
	_construir_ui()

	if UserSettings.skip_intro:
		_pular_intro(true)
	else:
		_atualizar_animacao(0.0)

	get_viewport().size_changed.connect(_atualizar_layout_responsivo)
	_atualizar_layout_responsivo()
	_atualizar_estado_save()

	if _fade_rect != null:
		_fade_rect.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.45)


func _input(event: InputEvent) -> void:
	if OS.has_feature("web") and not _web_audio_started:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventScreenTouch and event.pressed):
			_iniciar_audio_web()

	if _transitioning:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("ui_cancel") or event.keycode == KEY_ESCAPE:
			if _tem_modal_aberto():
				_fechar_modais()
				get_viewport().set_input_as_handled()
				return
			if not _intro_done:
				_pular_intro()
				get_viewport().set_input_as_handled()
				return
		elif not _intro_done and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			_pular_intro()
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _intro_done and not _tem_modal_aberto():
			_pular_intro()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_anim_clock += delta
	if not _intro_done:
		_elapsed = minf(_elapsed + delta, INTRO_REVEAL_END)
		if _elapsed >= INTRO_REVEAL_END:
			_intro_done = true
			if _lbl_skip_hint != null:
				_lbl_skip_hint.visible = false
			_focar_botao_principal()
	_atualizar_animacao(delta)


func _construir_cenario() -> void:
	var backdrop := Control.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.clip_contents = true
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# 1. Céu azul limpo em faixas pixeladas
	_sky_layer = _PixelSkyLayer.new()
	_sky_layer.name = "SkyLayer"
	_sky_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(_sky_layer)

	# 2. Nuvens altas
	_clouds_node = Node2D.new()
	_clouds_node.name = "CloudsLayer"
	_clouds_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.add_child(_clouds_node)
	var cloud_specs := [
		{"x_frac": 0.16, "y_base": 0.15, "speed": 10.0, "scale": 1.6, "alpha": 0.85},
		{"x_frac": 0.62, "y_base": 0.25, "speed": 6.5, "scale": 1.25, "alpha": 0.72},
		{"x_frac": 0.88, "y_base": 0.11, "speed": 13.0, "scale": 1.4, "alpha": 0.78},
	]
	for spec in cloud_specs:
		var sp := Sprite2D.new()
		sp.texture = TEX_CLOUDS
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.modulate = Color(1.0, 1.0, 1.0, spec["alpha"])
		_clouds_node.add_child(sp)
		_cloud_sprites.append({"node": sp, "x_frac": spec["x_frac"], "y_base": spec["y_base"], "speed": spec["speed"], "scale": spec["scale"], "offset_x": 0.0})

	# 3. Feixe de luz solar pela direita da lente
	_sun_flare_node = _PixelSunRig.new()
	_sun_flare_node.name = "SunFlareRig"
	_sun_flare_node.set_flare_texture(TEX_SUN_FLARE)
	backdrop.add_child(_sun_flare_node)

	# 4. Montanhas distantes da chapada
	_mountains_sprite = Sprite2D.new()
	_mountains_sprite.name = "MountainsLayer"
	_mountains_sprite.texture = TEX_MOUNTAINS
	_mountains_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mountains_sprite.centered = false
	backdrop.add_child(_mountains_sprite)

	# 5. Tucano distante voando brevemente pelo céu durante a descida
	_toucan_sprite = AnimatedSprite2D.new()
	_toucan_sprite.name = "DistantToucan"
	_toucan_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames := SpriteFrames.new()
	frames.add_animation(&"fly")
	frames.set_animation_loop(&"fly", true)
	frames.set_animation_speed(&"fly", 11.0)
	for i in range(9):
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_TOUCAN_SHEET
		atlas.region = Rect2(i * 48, 0, 48, 48)
		frames.add_frame(&"fly", atlas)
	_toucan_sprite.sprite_frames = frames
	_toucan_sprite.play(&"fly")
	_toucan_sprite.visible = false
	backdrop.add_child(_toucan_sprite)

	# 6. Vale aéreo em pixel art + efeitos animados locais (rio, fumaça, folhas)
	_aerial_world = Node2D.new()
	_aerial_world.name = "AerialWorld"
	_aerial_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.add_child(_aerial_world)

	_aerial_sprite = Sprite2D.new()
	_aerial_sprite.name = "AerialValley"
	_aerial_sprite.texture = TEX_AERIAL
	_aerial_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aerial_sprite.centered = false
	_aerial_world.add_child(_aerial_sprite)

	_aerial_effects = _AerialPixelEffects.new()
	_aerial_effects.name = "AerialEffects"
	_aerial_effects.setup(RIVER_GLINT_POINTS, CHIMNEY_POS)
	_aerial_world.add_child(_aerial_effects)

	# 7. Buritis em primeiro plano nas bordas inferiores
	_fg_palms_sprite = Sprite2D.new()
	_fg_palms_sprite.name = "ForegroundPalms"
	_fg_palms_sprite.texture = TEX_FG_PALMS
	_fg_palms_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fg_palms_sprite.centered = false
	_fg_palms_sprite.modulate = Color(1.0, 1.0, 1.0, 0.94)
	backdrop.add_child(_fg_palms_sprite)


func _construir_audio() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MenuMusic"
	_music_player.stream = STREAM_MUSIC
	_music_player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	_music_player.volume_db = -8.0
	if _music_player.stream is AudioStreamMP3:
		(_music_player.stream as AudioStreamMP3).loop = true
	add_child(_music_player)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		_music_player.play()

	_birds_player = AudioStreamPlayer.new()
	_birds_player.name = "MorningBirdsAmbience"
	_birds_player.stream = STREAM_BIRDS
	_birds_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	_birds_player.volume_db = -16.0
	if _birds_player.stream is AudioStreamMP3:
		(_birds_player.stream as AudioStreamMP3).loop = true
	add_child(_birds_player)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		_birds_player.play()


func _iniciar_audio_web() -> void:
	if _web_audio_started or DisplayServer.get_name() == "headless":
		return
	_web_audio_started = true
	if is_instance_valid(_music_player) and not _music_player.playing:
		_music_player.play()
	if is_instance_valid(_birds_player) and not _birds_player.playing:
		_birds_player.play()


func _construir_ui() -> void:
	_ui_layer = Control.new()
	_ui_layer.name = "UILayer"
	_ui_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_ui_layer)

	# Logo central superior
	_logo_holder = Control.new()
	_logo_holder.name = "LogoHolder"
	_logo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_logo_holder)

	_logo_rect = TextureRect.new()
	_logo_rect.name = "LogoVeredasFarm"
	_logo_rect.texture = TEX_LOGO
	_logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(_logo_rect)

	# Painel tradicional do menu principal em madeira e buriti
	_menu_panel = PanelContainer.new()
	_menu_panel.name = "MenuPanel"
	UITheme.style_panel(_menu_panel, &"wood", Vector4i(24, 20, 24, 20))
	_ui_layer.add_child(_menu_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_menu_panel.add_child(mv)

	_btn_continuar = UITheme.create_button("Continuar", &"buriti", 17)
	_btn_continuar.custom_minimum_size = Vector2(0, 44)
	_btn_continuar.pressed.connect(_on_continuar_pressed)
	mv.add_child(_btn_continuar)

	_lbl_save_info = UITheme.create_label("", 13, UITheme.COLOR_GOLD, 1)
	_lbl_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_lbl_save_info)

	_btn_novo_jogo = UITheme.create_button("Novo Jogo", &"wood", 16)
	_btn_novo_jogo.custom_minimum_size = Vector2(0, 42)
	_btn_novo_jogo.pressed.connect(_on_novo_jogo_pressed)
	mv.add_child(_btn_novo_jogo)

	_btn_opcoes = UITheme.create_button("Opções", &"wood", 16)
	_btn_opcoes.custom_minimum_size = Vector2(0, 42)
	_btn_opcoes.pressed.connect(_abrir_opcoes)
	mv.add_child(_btn_opcoes)

	_btn_creditos = UITheme.create_button("Créditos", &"wood", 16)
	_btn_creditos.custom_minimum_size = Vector2(0, 42)
	_btn_creditos.pressed.connect(_abrir_creditos)
	mv.add_child(_btn_creditos)

	_btn_sair = UITheme.create_button("Sair", &"wood", 16)
	_btn_sair.custom_minimum_size = Vector2(0, 42)
	_btn_sair.visible = not OS.has_feature("web")
	_btn_sair.pressed.connect(func() -> void: get_tree().quit())
	mv.add_child(_btn_sair)

	# Dica de pular intro
	_lbl_skip_hint = UITheme.create_label("Clique ou [Espaço] para pular", 14, UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK)
	_lbl_skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_lbl_skip_hint)

	# Versão no canto inferior esquerdo
	_lbl_versao = UITheme.create_label("VeredasFarm • Cerrado Brasileiro", 13, UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK)
	_lbl_versao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_lbl_versao)

	_construir_modais()

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color("#10141f")
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.modulate.a = 0.0
	add_child(_fade_rect)


func _construir_modais() -> void:
	_modal_overlay = ColorRect.new()
	_modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.color = UITheme.COLOR_OVERLAY
	_modal_overlay.visible = false
	_modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_overlay)

	_modal_center = CenterContainer.new()
	_modal_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_center.visible = false
	add_child(_modal_center)

	# 1. Confirmação Novo Jogo
	_confirm_panel = PanelContainer.new()
	_confirm_panel.visible = false
	UITheme.style_panel(_confirm_panel, &"wood", Vector4i(28, 24, 28, 24))
	_modal_center.add_child(_confirm_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	_confirm_panel.add_child(cv)

	var ch := PanelContainer.new()
	UITheme.style_panel(ch, &"header", Vector4i(16, 10, 16, 10))
	cv.add_child(ch)
	var ct := UITheme.create_label("INICIAR NOVA FAZENDA?", 18, UITheme.COLOR_GOLD, 1)
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.add_child(ct)

	var cmsg := UITheme.create_label(
		"Já existe uma fazenda salva.\nComeçar um Novo Jogo substituirá o progresso atual.",
		15, UITheme.COLOR_TEXT, 1
	)
	cmsg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cmsg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(cmsg)

	var chbox := HBoxContainer.new()
	chbox.alignment = BoxContainer.ALIGNMENT_CENTER
	chbox.add_theme_constant_override("separation", 12)
	cv.add_child(chbox)

	var btn_confirm_new := UITheme.create_button("Começar Nova", &"buriti", 15)
	btn_confirm_new.custom_minimum_size = Vector2(148, 44)
	btn_confirm_new.pressed.connect(_executar_novo_jogo)
	chbox.add_child(btn_confirm_new)

	var btn_cancel_new := UITheme.create_button("Cancelar", &"wood", 15, UITheme.get_texture(&"icon_close"), Color.WHITE, 18)
	btn_cancel_new.custom_minimum_size = Vector2(132, 44)
	btn_cancel_new.pressed.connect(_fechar_modais)
	chbox.add_child(btn_cancel_new)

	# 2. Modal de Opções
	_options_panel = PanelContainer.new()
	_options_panel.visible = false
	UITheme.style_panel(_options_panel, &"wood", Vector4i(28, 24, 28, 24))
	_modal_center.add_child(_options_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 12)
	_options_panel.add_child(ov)

	var oh := PanelContainer.new()
	UITheme.style_panel(oh, &"header", Vector4i(16, 10, 16, 10))
	ov.add_child(oh)
	var ot := UITheme.create_label("OPÇÕES DO JOGO", 19, UITheme.COLOR_GOLD, 1)
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oh.add_child(ot)

	var ocard := PanelContainer.new()
	UITheme.style_panel(ocard, &"card", Vector4i(16, 14, 16, 14))
	ov.add_child(ocard)

	var ocv := VBoxContainer.new()
	ocv.add_theme_constant_override("separation", 10)
	ocard.add_child(ocv)

	var rm := _criar_linha_volume("Volume Geral", func(val: float) -> void:
		UserSettings.master_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_master_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_master = rm.slider
	_lbl_master_val = rm.label
	ocv.add_child(rm.container)

	var rmu := _criar_linha_volume("Música", func(val: float) -> void:
		UserSettings.music_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_music_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_music = rmu.slider
	_lbl_music_val = rmu.label
	ocv.add_child(rmu.container)

	var rs := _criar_linha_volume("Efeitos Sonoros", func(val: float) -> void:
		UserSettings.sfx_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_sfx_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_sfx = rs.slider
	_lbl_sfx_val = rs.label
	ocv.add_child(rs.container)

	_chk_fullscreen = _criar_toggle("Tela Cheia", func(pressed: bool) -> void:
		UserSettings.fullscreen = pressed
		UserSettings.has_fullscreen_override = true
		UserSettings.apply_video(true)
		UserSettings.save_settings()
	)
	ocv.add_child(_chk_fullscreen)

	_chk_vsync = _criar_toggle("Sincronização Vertical (VSync)", func(pressed: bool) -> void:
		UserSettings.vsync_enabled = pressed
		UserSettings.apply_video(false)
		UserSettings.save_settings()
	)
	ocv.add_child(_chk_vsync)

	_chk_skip_intro = _criar_toggle("Pular Animação Inicial ao Abrir", func(pressed: bool) -> void:
		UserSettings.skip_intro = pressed
		UserSettings.save_settings()
	)
	ocv.add_child(_chk_skip_intro)

	var btn_opt_back := UITheme.create_button("Fechar", &"buriti", 15, UITheme.get_texture(&"icon_back"), Color.WHITE, 18)
	btn_opt_back.custom_minimum_size = Vector2(0, 44)
	btn_opt_back.pressed.connect(_fechar_modais)
	ov.add_child(btn_opt_back)

	# 3. Modal de Créditos
	_credits_panel = PanelContainer.new()
	_credits_panel.visible = false
	UITheme.style_panel(_credits_panel, &"wood", Vector4i(28, 24, 28, 24))
	_modal_center.add_child(_credits_panel)

	var crv := VBoxContainer.new()
	crv.add_theme_constant_override("separation", 12)
	_credits_panel.add_child(crv)

	var crh := PanelContainer.new()
	UITheme.style_panel(crh, &"header", Vector4i(16, 10, 16, 10))
	crv.add_child(crh)
	var crt := UITheme.create_label("CRÉDITOS", 19, UITheme.COLOR_GOLD, 1)
	crt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crh.add_child(crt)

	var crcard := PanelContainer.new()
	UITheme.style_panel(crcard, &"card", Vector4i(14, 12, 14, 12))
	crv.add_child(crcard)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 290)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	crcard.add_child(scroll)

	var cr_text := UITheme.create_label(
		"VEREDAS FARM\n\n" +
		"1. Desenvolvimento e Game Design\n" +
		"Autores / Desenvolvedores: Kathlyn Lara Murussi e Pablo Santos Costa\n" +
		"Orientação Acadêmica: Prof. Dr. Fábio Macêdo Mendes\n" +
		"Instituição: Universidade de Brasília (UnB) — Campus Gama / FCTE (Trabalho de Conclusão de Curso em Engenharia de Software, 2026)\n\n" +
		"2. Áudio e Efeitos Sonoros\n" +
		"Pixabay:\n" +
		"• Água da vereda: Alex (oxidvideos)\n" +
		"• Colheita: Game Studio (freesound_gamestudio)\n" +
		"• Pássaros matinais, noite e passos na vereda: freesound_community\n" +
		"• Chuva forte: Franco Gonzalez (donrain)\n" +
		"• Chuva leve: DRAGON-STUDIO\n" +
		"• Passos na grama: Semen Surin (sspsurvival) e soumages\n" +
		"• Vento: storegraphic\n" +
		"• Carro andando: spinopel\n" +
		"• Buzina: DRAGON-STUDIO\n\n" +
		"Freesound (Creative Commons 0):\n" +
		"• Plantio de sementes: CAT-FOX_ALEX\n" +
		"• Passos na grama: Zeinel\n" +
		"• Regador: wyronroberth\n\n" +
		"Trilha sonora e efeitos adicionais: veredas_indie1, veredas_indie2, sfx_hoe_till e sfx_machete_slash (gerados por IA).\n\n" +
		"3. Arte, Tipografia e Ferramentas\n" +
		"Arte e Pixel Art: Kathlyn Lara Murussi e Pablo Santos Costa (produção e adaptação no Adobe Photoshop; recursos gerados com PixelLab)\n" +
		"Fonte: Silkscreen (Silkscreen-Regular.ttf)\n" +
		"Motor de Jogo: Godot Engine 4.6 (Licença MIT)",
		14, UITheme.COLOR_TEXT, 1
	)
	cr_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(cr_text)

	var btn_cr_back := UITheme.create_button("Fechar", &"buriti", 15, UITheme.get_texture(&"icon_back"), Color.WHITE, 18)
	btn_cr_back.custom_minimum_size = Vector2(0, 44)
	btn_cr_back.pressed.connect(_fechar_modais)
	crv.add_child(btn_cr_back)


func _criar_linha_volume(titulo: String, on_change: Callable) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	box.add_child(top)
	var lbl := UITheme.create_label(titulo, 15, UITheme.COLOR_TEXT, 1)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl)
	var val_lbl := UITheme.create_label("100%", 15, UITheme.COLOR_GOLD, 1)
	top.add_child(val_lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value_changed.connect(on_change)
	box.add_child(slider)
	return {"container": box, "slider": slider, "label": val_lbl}


func _criar_toggle(texto: String, on_toggled: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = texto
	chk.add_theme_font_override("font", UITheme.get_font())
	chk.add_theme_font_size_override("font_size", 15)
	chk.add_theme_color_override("font_color", UITheme.COLOR_TEXT)
	chk.add_theme_color_override("font_hover_color", UITheme.COLOR_GOLD)
	chk.add_theme_color_override("font_focus_color", UITheme.COLOR_GOLD)
	chk.toggled.connect(on_toggled)
	return chk


func _atualizar_estado_save() -> void:
	var tem_save = SaveManager.existe_save()
	if tem_save:
		var dados = SaveManager.carregar_jogo()
		var dia: int = int(dados.get("day", 1))
		var mes: int = int(dados.get("month", 1))
		var season_id: int = int(dados.get("season", GameEnums.SeasonType.DRY))
		var estacao := "Estação Seca" if season_id == GameEnums.SeasonType.DRY else "Estação Chuvosa"
		var dinheiro := float(dados.get("money", 500.0))
		_btn_continuar.disabled = false
		_lbl_save_info.visible = true
		_lbl_save_info.text = "Dia %d / Mês %d • %s • R$ %d" % [dia, mes, estacao, int(round(dinheiro))]
		UITheme.apply_button_theme(_btn_continuar, &"buriti", 17)
		UITheme.apply_button_theme(_btn_novo_jogo, &"wood", 16)
	else:
		_btn_continuar.disabled = true
		_lbl_save_info.visible = false
		UITheme.apply_button_theme(_btn_continuar, &"wood", 17)
		UITheme.apply_button_theme(_btn_novo_jogo, &"buriti", 16)


func _pular_intro(imediato: bool = false) -> void:
	_elapsed = INTRO_REVEAL_END
	_intro_done = true
	if _lbl_skip_hint != null:
		_lbl_skip_hint.visible = false
	_atualizar_animacao(0.0)
	if not imediato:
		_focar_botao_principal()


func _focar_botao_principal() -> void:
	if _tem_modal_aberto():
		return
	if _btn_continuar != null and not _btn_continuar.disabled:
		_btn_continuar.grab_focus()
	elif _btn_novo_jogo != null:
		_btn_novo_jogo.grab_focus()


func _atualizar_animacao(delta: float) -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return

	# Progresso normalizado da descida da câmera (0.0 = céu azul limpo, 1.0 = visão aérea final)
	var raw_cam := clampf((_elapsed - INTRO_SKY_HOLD) / (INTRO_DESCENT_END - INTRO_SKY_HOLD), 0.0, 1.0)
	var cam_p := _ease_in_out_cubic(raw_cam)

	# Escala do cenário aéreo para preencher toda a tela mantendo pixel art nítida
	var world_scale := maxf(vp.x / 688.0, vp.y / 384.0)
	var aerial_w := 688.0 * world_scale
	var aerial_h := 384.0 * world_scale
	var aerial_x := (vp.x - aerial_w) * 0.5
	var aerial_end_y := (vp.y - aerial_h) * 0.5
	var aerial_start_y := vp.y + 48.0
	var aerial_y := lerpf(aerial_start_y, aerial_end_y, cam_p)

	if _aerial_world != null:
		_aerial_world.position = Vector2(aerial_x, aerial_y)
		_aerial_world.scale = Vector2(world_scale, world_scale)

	# Céu em faixas pixeladas (deslocamento lento para cima durante a descida)
	if _sky_layer != null:
		_sky_layer.set_sky_state(vp, cam_p)

	# Nuvens altas no céu azul (deriva horizontal contínua + parallax 0.22x)
	if _clouds_node != null:
		_clouds_node.position = Vector2(0.0, -vp.y * 0.42 * cam_p)
		for c: Dictionary in _cloud_sprites:
			var speed: float = float(c["speed"])
			var x_frac: float = float(c["x_frac"])
			var y_base: float = float(c["y_base"])
			var c_scale: float = float(c["scale"])
			var off_x: float = fmod(float(c["offset_x"]) + speed * delta, vp.x + 320.0)
			c["offset_x"] = off_x
			var sp: Sprite2D = c["node"]
			var sx: float = fmod(x_frac * vp.x + off_x, vp.x + 320.0) - 160.0
			var sy: float = y_base * vp.y
			sp.position = Vector2(sx, sy)
			sp.scale = Vector2.ONE * (c_scale * clampf(vp.x / 1280.0, 0.85, 1.5))

	# Feixe de luz solar passando pela direita da lente no início (t = 0.0..2.2s) e subindo com o céu
	if _sun_flare_node != null:
		var flare_sweep := clampf(_elapsed / 2.2, 0.0, 1.0)
		var flare_x := lerpf(vp.x * 0.87, vp.x * 0.77, _ease_out_quad(flare_sweep))
		var flare_y := lerpf(vp.y * 0.23, -vp.y * 0.34, cam_p)
		var flare_alpha := clampf(1.0 - cam_p * 0.85, 0.16, 0.96)
		var pulse := 0.92 + 0.08 * sin(_anim_clock * 2.4)
		_sun_flare_node.update_flare(Vector2(flare_x, flare_y), vp, flare_alpha * pulse, _anim_clock, cam_p)

	# Montanhas distantes da chapada (parallax 0.45x atrás do vale)
	if _mountains_sprite != null:
		var m_scale := maxf(vp.x / 240.0, world_scale * 1.15)
		var mw := 240.0 * m_scale
		var mh := 57.0 * m_scale
		var m_end_y := aerial_end_y - mh * 0.25
		var m_start_y := vp.y * 0.82
		_mountains_sprite.position = Vector2((vp.x - mw) * 0.5, lerpf(m_start_y, m_end_y, cam_p))
		_mountains_sprite.scale = Vector2(m_scale, m_scale)
		_mountains_sprite.modulate.a = clampf((cam_p - 0.12) / 0.35, 0.0, 0.85) * clampf(1.0 - maxf(cam_p - 0.78, 0.0) / 0.22, 0.0, 1.0)

	# Tucano muito longe voando brevemente pelo céu durante a descida (t = 1.90s -> 4.35s)
	if _toucan_sprite != null:
		var t_start := 1.90
		var t_end := 4.35
		if _elapsed >= t_start and _elapsed <= t_end and not _intro_done:
			var tp := (_elapsed - t_start) / (t_end - t_start)
			_toucan_sprite.visible = true
			var tx := lerpf(-36.0, vp.x + 48.0, tp)
			var ty := lerpf(vp.y * 0.36, vp.y * 0.16, tp) + sin(tp * TAU * 2.0) * (vp.y * 0.025)
			var tscale := clampf(world_scale * 0.28, 0.40, 0.72)
			_toucan_sprite.position = Vector2(tx, ty)
			_toucan_sprite.scale = Vector2(tscale, tscale)
			_toucan_sprite.modulate = Color(0.92, 0.95, 1.0, clampf(sin(tp * PI) * 2.2, 0.0, 0.92))
		else:
			_toucan_sprite.visible = false

	# Palmeiras buriti em primeiro plano (parallax 1.24x nas bordas inferiores + leve brisa)
	if _fg_palms_sprite != null:
		var fg_scale := maxf(vp.x / 528.0, world_scale * 0.75)
		var fg_w := 528.0 * fg_scale
		var fg_h := 146.0 * fg_scale
		var sway_x := roundf(sin(_anim_clock * 1.4) * 2.0)
		var fg_end_y := vp.y - fg_h * 0.78
		var fg_start_y := vp.y + fg_h * 1.15
		var fg_p := clampf((cam_p - 0.55) / 0.45, 0.0, 1.0)
		_fg_palms_sprite.position = Vector2((vp.x - fg_w) * 0.5 + sway_x, lerpf(fg_start_y, fg_end_y, _ease_out_quad(fg_p)))
		_fg_palms_sprite.scale = Vector2(fg_scale, fg_scale)

	# Revelação da Logo e do Menu ao final da descida
	var reveal_p := clampf((_elapsed - (INTRO_DESCENT_END - 0.25)) / (INTRO_REVEAL_END - (INTRO_DESCENT_END - 0.25)), 0.0, 1.0)
	var ui_alpha := _ease_out_quad(reveal_p)
	var bob_y := sin(_anim_clock * 1.8) * 3.0 if _intro_done else lerpf(16.0, 0.0, ui_alpha)

	if _logo_holder != null:
		_logo_holder.modulate.a = ui_alpha
		_logo_holder.position.y = _get_logo_base_y(vp) + bob_y

	if _menu_panel != null:
		_menu_panel.modulate.a = ui_alpha
		_menu_panel.visible = ui_alpha > 0.02 and not _tem_modal_aberto()
		var slide := lerpf(22.0, 0.0, ui_alpha)
		_menu_panel.position.y = _get_menu_base_y(vp) + slide

	if _lbl_versao != null:
		_lbl_versao.modulate.a = ui_alpha * 0.9

	if _lbl_skip_hint != null and _lbl_skip_hint.visible:
		_lbl_skip_hint.modulate.a = 0.65 + 0.3 * sin(_anim_clock * 3.5)


func _get_logo_base_y(vp: Vector2) -> float:
	if UITheme.is_portrait_viewport(vp):
		return clampf(vp.y * 0.055, 20.0, 72.0)
	return clampf(vp.y * 0.045, 16.0, 44.0)


func _get_menu_base_y(vp: Vector2) -> float:
	var logo_h := _logo_holder.size.y if _logo_holder != null else 180.0
	var top_after_logo := _get_logo_base_y(vp) + logo_h + 14.0
	if UITheme.is_portrait_viewport(vp):
		return maxf(top_after_logo, vp.y * 0.34)
	return maxf(top_after_logo, vp.y * 0.42)


func _atualizar_layout_responsivo() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return

	var portrait := UITheme.is_portrait_viewport(vp)
	var compact := UITheme.is_compact_viewport(vp)

	# Logo
	if _logo_holder != null and _logo_rect != null:
		var max_w := vp.x * (0.86 if portrait else 0.42)
		var logo_w := clampf(max_w, 260.0, 528.0)
		var logo_h := logo_w * (224.0 / 528.0)
		if vp.y < 640.0 and not portrait:
			logo_h = minf(logo_h, vp.y * 0.31)
			logo_w = logo_h * (528.0 / 224.0)
		_logo_holder.size = Vector2(logo_w, logo_h)
		_logo_holder.position = Vector2((vp.x - logo_w) * 0.5, _get_logo_base_y(vp))
		_logo_rect.size = _logo_holder.size

	# Menu principal
	if _menu_panel != null:
		var menu_w := clampf(vp.x * (0.78 if portrait else 0.26), 270.0, 380.0)
		if compact and not portrait:
			menu_w = clampf(vp.x * 0.34, 270.0, 340.0)
		_menu_panel.custom_minimum_size.x = menu_w
		_menu_panel.reset_size()
		var mw := maxf(_menu_panel.size.x, menu_w)
		var mx := (vp.x - mw) * 0.5
		var my := _get_menu_base_y(vp)
		if my + _menu_panel.size.y > vp.y - 24.0:
			my = maxf(12.0, vp.y - _menu_panel.size.y - 24.0)
		_menu_panel.position = Vector2(mx, my)

	# Dicas nos cantos
	if _lbl_skip_hint != null:
		_lbl_skip_hint.reset_size()
		_lbl_skip_hint.position = Vector2(vp.x - _lbl_skip_hint.size.x - 20.0, vp.y - _lbl_skip_hint.size.y - 16.0)
	if _lbl_versao != null:
		_lbl_versao.reset_size()
		_lbl_versao.position = Vector2(20.0, vp.y - _lbl_versao.size.y - 16.0)

	# Largura dos modais
	var modal_w := clampf(vp.x * (0.88 if portrait else 0.48), 340.0, 580.0)
	for p in [_confirm_panel, _options_panel, _credits_panel]:
		if p != null:
			p.custom_minimum_size.x = modal_w

	_atualizar_animacao(0.0)


func _on_continuar_pressed() -> void:
	if not SaveManager.existe_save() or _transitioning:
		return
	_transicionar_para_jogo()


func _on_novo_jogo_pressed() -> void:
	if _transitioning:
		return
	if SaveManager.existe_save():
		_abrir_modal(_confirm_panel)
	else:
		_executar_novo_jogo()


func _executar_novo_jogo() -> void:
	SaveManager.deletar_save()
	_fechar_modais()
	_transicionar_para_jogo()


func _transicionar_para_jogo() -> void:
	_transitioning = true
	if _fade_rect != null:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.45)
		if _music_player != null:
			tw.tween_property(_music_player, "volume_db", -40.0, 0.45)
		if _birds_player != null:
			tw.tween_property(_birds_player, "volume_db", -40.0, 0.45)
		tw.chain().tween_callback(func() -> void:
			get_tree().change_scene_to_file(GAME_SCENE_PATH)
		)
	else:
		get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _abrir_opcoes() -> void:
	_sincronizar_opcoes()
	_abrir_modal(_options_panel)


func _abrir_creditos() -> void:
	_abrir_modal(_credits_panel)


func _abrir_modal(painel: PanelContainer) -> void:
	_fechar_modais()
	_modal_overlay.visible = true
	_modal_center.visible = true
	painel.visible = true
	if _menu_panel != null:
		_menu_panel.visible = false


func _fechar_modais() -> void:
	_modal_overlay.visible = false
	_modal_center.visible = false
	_confirm_panel.visible = false
	_options_panel.visible = false
	_credits_panel.visible = false
	if _menu_panel != null:
		_menu_panel.visible = _elapsed >= (INTRO_DESCENT_END - 0.25)
	_focar_botao_principal()


func _tem_modal_aberto() -> bool:
	return _modal_overlay != null and _modal_overlay.visible


func _sincronizar_opcoes() -> void:
	UserSettings.ensure_loaded()
	_slider_master.set_value_no_signal(UserSettings.master_volume)
	_lbl_master_val.text = "%d%%" % int(round(UserSettings.master_volume * 100.0))
	_slider_music.set_value_no_signal(UserSettings.music_volume)
	_lbl_music_val.text = "%d%%" % int(round(UserSettings.music_volume * 100.0))
	_slider_sfx.set_value_no_signal(UserSettings.sfx_volume)
	_lbl_sfx_val.text = "%d%%" % int(round(UserSettings.sfx_volume * 100.0))
	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.get_name() != "headless" else UserSettings.fullscreen
	_chk_fullscreen.set_pressed_no_signal(is_fs)
	_chk_vsync.set_pressed_no_signal(UserSettings.vsync_enabled)
	_chk_skip_intro.set_pressed_no_signal(UserSettings.skip_intro)


static func _ease_in_out_cubic(t: float) -> float:
	if t < 0.5:
		return 4.0 * t * t * t
	var k := -2.0 * t + 2.0
	return 1.0 - (k * k * k) * 0.5


static func _ease_out_quad(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


# --- Subclasses internas para animação em estilo pixel art ---

class _PixelSkyLayer extends Control:
	var _vp_size: Vector2 = Vector2(1280, 720)
	var _cam_p: float = 0.0

	func set_sky_state(vp: Vector2, cam_p: float) -> void:
		_vp_size = vp
		_cam_p = cam_p
		size = vp
		queue_redraw()

	func _draw() -> void:
		var bands: Array[Color] = [
			Color("#338ac4"),
			Color("#439ed3"),
			Color("#57b4e0"),
			Color("#72c8e8"),
			Color("#94daf0"),
			Color("#b7eaf3"),
			Color("#d6f5f4"),
		]
		var band_h := maxf(16.0, (_vp_size.y * 1.45) / float(bands.size()))
		var y_shift := -band_h * 1.7 * _cam_p
		# Fundo base do zênite
		draw_rect(Rect2(Vector2.ZERO, _vp_size), bands[0])
		for i in range(bands.size()):
			var ry := y_shift + float(i) * band_h
			draw_rect(Rect2(0.0, ry, _vp_size.x, band_h + 2.0), bands[i])


class _PixelSunRig extends Node2D:
	var _flare_sprite: Sprite2D
	var _vp_size: Vector2 = Vector2(1280, 720)
	var _alpha: float = 1.0
	var _clock: float = 0.0
	var _cam_p: float = 0.0

	func set_flare_texture(tex: Texture2D) -> void:
		_flare_sprite = Sprite2D.new()
		_flare_sprite.texture = tex
		_flare_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Centraliza a origem do nó no pico do starburst (53, 20) de sun_flare.png (80x81)
		_flare_sprite.centered = false
		_flare_sprite.offset = Vector2(-53.0, -20.0)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_flare_sprite.material = mat
		add_child(_flare_sprite)

	func update_flare(pos: Vector2, vp: Vector2, alpha: float, clock: float, cam_p: float) -> void:
		position = pos
		_vp_size = vp
		_alpha = alpha
		_clock = clock
		_cam_p = cam_p
		if _flare_sprite != null:
			var sc := clampf(vp.x / 1280.0, 0.85, 1.45) * 4.2
			_flare_sprite.scale = Vector2(sc, sc)
			_flare_sprite.modulate = Color(1.0, 0.96, 0.88, alpha * 0.94)
		queue_redraw()

	func _draw() -> void:
		# Brilho solar suave + raios diagonais pela direita da lente acompanhando o flare em pixel art
		var halo_r := clampf(_vp_size.x * 0.085, 60.0, 120.0)
		draw_circle(Vector2.ZERO, halo_r, Color(1.0, 0.92, 0.62, 0.12 * _alpha))

		var ray_len := maxf(_vp_size.x, _vp_size.y) * 1.25
		var dir := Vector2(-0.70, 0.71).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var ray_specs := [
			{"offset": -40.0, "half_w": 16.0, "a": 0.11},
			{"offset": 8.0, "half_w": 26.0, "a": 0.15},
			{"offset": 58.0, "half_w": 12.0, "a": 0.09},
		]
		for rs: Dictionary in ray_specs:
			var off_r: float = float(rs["offset"])
			var half_w: float = float(rs["half_w"])
			var a_mul: float = float(rs["a"])
			var wobble: float = sin(_clock * 1.6 + off_r) * 4.0
			var c := Color(1.0, 0.93, 0.68, a_mul * _alpha)
			var p0: Vector2 = perp * (off_r - half_w * 0.35 + wobble)
			var p1: Vector2 = perp * (off_r + half_w * 0.35 + wobble)
			var p2: Vector2 = dir * ray_len + perp * (off_r + half_w * 2.5 + wobble)
			var p3: Vector2 = dir * ray_len + perp * (off_r - half_w * 2.5 + wobble)
			draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), c)


class _AerialPixelEffects extends Node2D:
	var _river_pts: Array[Vector2] = []
	var _chimney_pos: Vector2 = Vector2.ZERO
	var _time: float = 0.0
	var _motes: Array[Dictionary] = []

	func setup(river_pts: Array[Vector2], chimney_pos: Vector2) -> void:
		_river_pts = river_pts
		_chimney_pos = chimney_pos
		var rng := RandomNumberGenerator.new()
		rng.seed = 42026
		for i in range(18):
			_motes.append({
				"x": rng.randf_range(30.0, 660.0),
				"y": rng.randf_range(70.0, 360.0),
				"vx": rng.randf_range(4.0, 11.0),
				"vy": rng.randf_range(-2.5, 2.0),
				"phase": rng.randf_range(0.0, TAU),
				"leaf": i % 3 == 0,
			})

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var stepped := floorf(_time * 8.0) / 8.0

		# 1. Brilho animado na água do rio da vereda
		for i in range(_river_pts.size()):
			var pt := _river_pts[i]
			var wave := sin(stepped * 3.2 + float(i) * 1.15)
			if wave > 0.15:
				var dx := roundf(sin(stepped * 1.4 + float(i)) * 4.0)
				var len_px := 4.0 if wave > 0.65 else 2.0
				var col := Color("#ebede9") if wave > 0.7 else Color("#a4dddb")
				draw_rect(Rect2(pt.x + dx, pt.y, len_px, 1.0), col)

		# 2. Fumaça em pixel art subindo suavemente da chaminé da sede
		for s in range(6):
			var life := fmod(stepped * 0.35 + float(s) / 6.0, 1.0)
			var sx := roundf(_chimney_pos.x + life * 12.0 + sin(life * 5.0 + float(s)) * 2.0)
			var sy := roundf(_chimney_pos.y - life * 24.0)
			var sz := 2.0 if life < 0.55 else 3.0
			var alpha := (1.0 - life) * 0.55
			draw_rect(Rect2(sx, sy, sz, sz), Color(0.96, 0.92, 0.84, alpha))

		# 3. Folhinhas e partículas douradas do cerrado ao vento
		for m in _motes:
			var mx := fmod(m["x"] + stepped * m["vx"], 688.0)
			var my := fmod(m["y"] + stepped * m["vy"] + sin(stepped * 2.0 + m["phase"]) * 3.0 + 384.0, 384.0)
			var c := Color("#a8ca58", 0.72) if m["leaf"] else Color("#e8c170", 0.68)
			draw_rect(Rect2(floorf(mx), floorf(my), 2.0, 1.0), c)
