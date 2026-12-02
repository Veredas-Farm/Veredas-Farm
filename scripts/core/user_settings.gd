class_name UserSettings
extends RefCounted

## Persistent user preferences for audio volumes, display mode, and intro skip.

const CONFIG_PATH := "user://config_usuario.cfg"

static var _loaded: bool = false
static var master_volume: float = 1.0
static var music_volume: float = 0.75
static var sfx_volume: float = 0.85
static var fullscreen: bool = false
static var has_fullscreen_override: bool = false
static var vsync_enabled: bool = true
static var skip_intro: bool = false

static func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.75)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
		has_fullscreen_override = cfg.has_section_key("video", "fullscreen")
		fullscreen = bool(cfg.get_value("video", "fullscreen", false))
		vsync_enabled = bool(cfg.get_value("video", "vsync", true))
		skip_intro = bool(cfg.get_value("gameplay", "skip_intro", false))
	else:
		has_fullscreen_override = false
		if DisplayServer.get_name() != "headless":
			fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_loaded = true
	apply_audio()
	apply_video(has_fullscreen_override)

static func ensure_loaded() -> void:
	if not _loaded:
		load_and_apply()

static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync_enabled)
	cfg.set_value("gameplay", "skip_intro", skip_intro)
	cfg.save(CONFIG_PATH)

static func apply_audio() -> void:
	_set_bus_linear(&"Master", master_volume)
	_set_bus_linear(&"Music", music_volume)
	_set_bus_linear(&"SFX", sfx_volume)

static func _set_bus_linear(bus_name: StringName, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.0001)))

static func apply_video(apply_window_mode: bool = true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)
	if apply_window_mode:
		var target := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target:
			DisplayServer.window_set_mode(target)
