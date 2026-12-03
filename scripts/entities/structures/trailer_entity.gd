class_name TrailerEntity
extends Node2D

signal cargo_shipped(total_value: float)
signal payout_received(total_value: float)

enum TrailerState {
	AWAY,
	ARRIVING,
	PARKED,
	DEPARTING
}

@export var speed: float = 95.0
@export var arrival_hour: int = 8
@export var departure_hour: int = 17
@export var cargo_slots: int = 20
@export var payout_hour: int = 7

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_front: CollisionPolygon2D = $TrailerBody/CollisionFront
@onready var collision_back: CollisionPolygon2D = $TrailerBody/CollisionBack
@onready var player_detector: Area2D = $PlayerDetector
@onready var detector_front: CollisionShape2D = $PlayerDetector/DetectorFront
@onready var detector_back: CollisionShape2D = $PlayerDetector/DetectorBack
@onready var interaction_area: Area2D = $InteractionArea
@onready var prompt_label: Label = $InteractionArea/Label
@onready var cargo_inventory: InventoryManager = $CargoInventory

var current_state: TrailerState = TrailerState.AWAY
var _path_follow: PathFollow2D
var _last_pos_y: float = 0.0
var _arrived_today: bool = false
var _departed_today: bool = false
var _pending_day_reset: bool = false
var _is_blocked_by_player: bool = false
var _player_in_interact_range: bool = false

# Controle financeiro: guarda o dia em que a carga saiu; paga no outro dia às 07:00
var _pending_payout: float = 0.0
var _shipped_day: int = -1

var _shipping_ui: TrailerShippingUI = null

func _ready() -> void:
	add_to_group("trailer")
	_path_follow = get_parent() as PathFollow2D
	if _path_follow != null:
		_path_follow.progress_ratio = 0.0
	else:
		push_warning("[TrailerEntity] ERROR: Parent node is not a PathFollow2D!")

	if cargo_inventory != null:
		cargo_inventory.max_slots = cargo_slots
	else:
		push_warning("[TrailerEntity] ERROR: No child of type InventoryManager found.")

	if player_detector != null:
		player_detector.body_entered.connect(_on_detector_body_entered)
		player_detector.body_exited.connect(_on_detector_body_exited)

	if interaction_area != null:
		interaction_area.body_entered.connect(_on_interact_area_entered)
		interaction_area.body_exited.connect(_on_interact_area_exited)

	if prompt_label != null:
		UITheme.style_world_prompt_label(prompt_label, 16)
		prompt_label.z_index = 50
		prompt_label.scale = Vector2(0.36, 0.36)
		prompt_label.visible = false

	visible = false
	_update_collision_shape(&"")
	_update_detector_shape(&"")
	_last_pos_y = global_position.y

	if GameManager != null and GameManager.has_signal("day_passed"):
		GameManager.day_passed.connect(_on_day_passed)

	call_deferred("_connect_time_cycle")

func _connect_time_cycle() -> void:
	var time_cycle := _get_time_cycle()
	if time_cycle != null:
		if not time_cycle.hora_passou.is_connected(_on_hour_passed):
			time_cycle.hora_passou.connect(_on_hour_passed)
		_evaluate_schedule(time_cycle.hora_atual)
		_check_pending_payout(time_cycle.hora_atual)
	else:
		push_warning("[TrailerEntity] ERROR: CicloDiaNoite not found!")

func _get_time_cycle() -> CicloDiaNoite:
	if CicloDiaNoite.instancia != null:
		return CicloDiaNoite.instancia
	if GameManager != null and is_instance_valid(GameManager.time_manager):
		return GameManager.time_manager
	return null

func _process(delta: float) -> void:
	var time_cycle := _get_time_cycle()
	if time_cycle != null:
		_evaluate_schedule(time_cycle.hora_atual)
		_check_pending_payout(time_cycle.hora_atual)
	_process_movement(delta)

func _on_hour_passed(new_hour: int) -> void:
	_evaluate_schedule(new_hour)
	_check_pending_payout(new_hour)

func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_interact_range or current_state != TrailerState.PARKED:
		return
	if event.is_action_pressed("interact"):
		open_shipping_ui()
		get_viewport().set_input_as_handled()

func interagir(_jogador: Node) -> void:
	if current_state == TrailerState.PARKED:
		open_shipping_ui()

func _get_shipping_ui() -> TrailerShippingUI:
	if _shipping_ui != null and is_instance_valid(_shipping_ui):
		return _shipping_ui

	var existing := get_tree().get_first_node_in_group("trailer_shipping_ui") as TrailerShippingUI
	if existing != null:
		_shipping_ui = existing
		return _shipping_ui

	var canvas := CanvasLayer.new()
	canvas.layer = 25
	var ui := TrailerShippingUI.new()
	canvas.add_child(ui)
	get_tree().current_scene.add_child(canvas)
	_shipping_ui = ui
	return _shipping_ui

func open_shipping_ui() -> void:
	var ui := _get_shipping_ui()
	var player_inv := _get_player_inventory()
	if ui == null or player_inv == null or cargo_inventory == null:
		return
	if prompt_label != null:
		prompt_label.visible = false
	ui.open(player_inv, cargo_inventory)

func _close_shipping_ui_if_open() -> void:
	if _shipping_ui != null and is_instance_valid(_shipping_ui) and _shipping_ui.visible:
		_shipping_ui.close()

func _evaluate_schedule(current_hour: int) -> void:
	if _pending_day_reset or current_state == TrailerState.DEPARTING:
		return

	if current_hour >= arrival_hour and current_hour < departure_hour and not _arrived_today:
		start_arrival()
	elif current_hour >= departure_hour and not _departed_today and current_state != TrailerState.AWAY:
		start_departure()

func start_arrival() -> void:
	_arrived_today = true
	_is_blocked_by_player = false
	current_state = TrailerState.ARRIVING
	visible = true
	if _path_follow != null:
		_path_follow.progress_ratio = 0.0
	_last_pos_y = global_position.y
	if sprite != null:
		_update_collision_shape(sprite.animation)
		_update_detector_shape(sprite.animation)
	_refresh_player_block_state()

func start_departure() -> void:
	_close_shipping_ui_if_open()
	if prompt_label != null:
		prompt_label.visible = false
	_departed_today = true
	_is_blocked_by_player = false
	current_state = TrailerState.DEPARTING
	visible = true
	_last_pos_y = global_position.y
	if sprite != null:
		_update_detector_shape(sprite.animation)
	_refresh_player_block_state()

func _process_movement(delta: float) -> void:
	if _path_follow == null:
		return

	match current_state:
		TrailerState.ARRIVING:
			if _is_blocked_by_player:
				_pause_for_obstacle()
				return

			_path_follow.progress += speed * delta
			_update_movement_animation(true)

			if _path_follow.progress_ratio >= 1.0:
				_path_follow.progress_ratio = 1.0
				current_state = TrailerState.PARKED
				_update_movement_animation(false)
				_update_detector_shape(&"")
				if _player_in_interact_range and prompt_label != null:
					prompt_label.visible = true

		TrailerState.DEPARTING:
			if _is_blocked_by_player:
				_pause_for_obstacle()
				return

			_path_follow.progress -= speed * delta
			_update_movement_animation(true)

			if _path_follow.progress_ratio <= 0.0:
				_path_follow.progress_ratio = 0.0
				current_state = TrailerState.AWAY
				visible = false
				_update_collision_shape(&"")
				_update_detector_shape(&"")
				_complete_shipment()

				# Se o dia virou enquanto estava bloqueada/saindo, consome o reset agora e NÃO volta hoje
				if _pending_day_reset:
					_pending_day_reset = false
					_arrived_today = true
					_departed_today = true

func _complete_shipment() -> void:
	if cargo_inventory == null:
		return
	var total_value: float = calculate_cargo_value(cargo_inventory)
	cargo_inventory.clear()
	if total_value > 0.0:
		_pending_payout += total_value
		_shipped_day = GameManager.current_day if GameManager != null else 1
		cargo_shipped.emit(total_value)

func _check_pending_payout(current_hour: int) -> void:
	if _pending_payout <= 0.0 or _shipped_day < 0:
		return
	var hoje: int = GameManager.current_day if GameManager != null else _shipped_day
	if hoje != _shipped_day and current_hour >= payout_hour:
		var amount: float = _pending_payout
		_pending_payout = 0.0
		_shipped_day = -1
		if GameManager != null:
			GameManager.add_money(amount)
		payout_received.emit(amount)

static func get_item_retail_price(item: ItemResource) -> float:
	if item == null or not item.has_category(GameEnums.CategoriesType.SELLABLE):
		return 0.0
	return maxf(0.0, item.base_sell_price)

static func calculate_cargo_value(inv: InventoryManager) -> float:
	if inv == null:
		return 0.0
	var total: float = 0.0
	for stack in inv.slots:
		if stack != null and stack.item != null and stack.amount > 0:
			total += get_item_retail_price(stack.item) * float(stack.amount)
	return total

func _pause_for_obstacle() -> void:
	_last_pos_y = global_position.y
	if sprite != null and sprite.is_playing():
		sprite.pause()

func _update_movement_animation(is_moving: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return

	if is_moving:
		var delta_y: float = global_position.y - _last_pos_y
		_last_pos_y = global_position.y

		if absf(delta_y) > 0.05:
			var target_anim: StringName = &"back" if delta_y > 0.0 else &"front"
			if sprite.sprite_frames.has_animation(target_anim) and sprite.animation != target_anim:
				sprite.animation = target_anim
				_update_collision_shape(target_anim)
				_update_detector_shape(target_anim)

		if not sprite.is_playing():
			sprite.play()
	else:
		if sprite.sprite_frames.has_animation(&"idle"):
			if sprite.animation != &"idle" or not sprite.is_playing():
				sprite.play(&"idle")
			_update_collision_shape(&"idle")
		else:
			sprite.stop()
			sprite.frame = 0
			_update_collision_shape(sprite.animation)

func _update_collision_shape(anim_name: StringName) -> void:
	var is_away: bool = (current_state == TrailerState.AWAY)
	var use_front: bool = (anim_name == &"front" or anim_name == &"idle")
	if collision_front != null:
		collision_front.set_deferred("disabled", is_away or not use_front)
	if collision_back != null:
		collision_back.set_deferred("disabled", is_away or anim_name != &"back")

func _update_detector_shape(anim_name: StringName) -> void:
	var is_moving_state: bool = (current_state == TrailerState.ARRIVING or current_state == TrailerState.DEPARTING)
	if detector_front != null:
		detector_front.set_deferred("disabled", not is_moving_state or anim_name != &"front")
	if detector_back != null:
		detector_back.set_deferred("disabled", not is_moving_state or anim_name != &"back")

func _on_detector_body_entered(body: Node2D) -> void:
	if _is_player_node(body):
		_is_blocked_by_player = true

func _on_detector_body_exited(_body: Node2D) -> void:
	_refresh_player_block_state()

func _refresh_player_block_state() -> void:
	if player_detector == null:
		_is_blocked_by_player = false
		return
	for body in player_detector.get_overlapping_bodies():
		if _is_player_node(body):
			_is_blocked_by_player = true
			return
	_is_blocked_by_player = false

func _on_interact_area_entered(body: Node2D) -> void:
	if _is_player_node(body):
		_player_in_interact_range = true
		if prompt_label != null and current_state == TrailerState.PARKED:
			prompt_label.visible = true

func _on_interact_area_exited(body: Node2D) -> void:
	if _is_player_node(body):
		_player_in_interact_range = false
		if prompt_label != null:
			prompt_label.visible = false
		_close_shipping_ui_if_open()

func _is_player_node(body: Node2D) -> bool:
	return body is PlayerController or body.is_in_group("player") or body.name == "Player"

func process_overnight_shipment() -> void:
	var blocked: bool = false
	if current_state == TrailerState.ARRIVING or current_state == TrailerState.DEPARTING:
		_refresh_player_block_state()
		blocked = _is_blocked_by_player

	if blocked:
		_pending_day_reset = true
		return

	if cargo_inventory != null:
		var total_value: float = calculate_cargo_value(cargo_inventory)
		if total_value > 0.0:
			_close_shipping_ui_if_open()
			if prompt_label != null:
				prompt_label.visible = false
			cargo_inventory.clear()
			_pending_payout += total_value
			if _shipped_day < 0:
				_shipped_day = GameManager.current_day if GameManager != null else 1
			cargo_shipped.emit(total_value)

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	var blocked: bool = false
	if current_state == TrailerState.ARRIVING or current_state == TrailerState.DEPARTING:
		_refresh_player_block_state()
		blocked = _is_blocked_by_player

	if blocked:
		_pending_day_reset = true
		return

	if cargo_inventory != null:
		var total_value: float = calculate_cargo_value(cargo_inventory)
		if total_value > 0.0:
			_close_shipping_ui_if_open()
			if prompt_label != null:
				prompt_label.visible = false
			cargo_inventory.clear()
			_pending_payout += total_value
			if _shipped_day < 0:
				# Como o dia acabou de virar, registra ontem como o dia de saída
				_shipped_day = maxi(0, (GameManager.current_day if GameManager != null else 2) - 1)
			cargo_shipped.emit(total_value)

	_arrived_today = false
	_departed_today = false
	_pending_day_reset = false
	_is_blocked_by_player = false
	current_state = TrailerState.AWAY
	visible = false
	_update_collision_shape(&"")
	_update_detector_shape(&"")
	if _path_follow != null:
		_path_follow.progress_ratio = 0.0

func _get_player_inventory() -> InventoryManager:
	if GameManager.inventory_manager != null:
		return GameManager.inventory_manager
	if GameManager.player != null:
		return GameManager.player.get_node_or_null("InventoryManager") as InventoryManager
	return null

func to_save_data() -> Dictionary:
	return {
		"cargo": cargo_inventory.to_save_data() if cargo_inventory else [],
		"pending_payout": _pending_payout,
		"shipped_day": _shipped_day
	}

func load_save_data(data: Dictionary) -> void:
	if cargo_inventory:
		cargo_inventory.load_save_data(data.get("cargo", []))
	_pending_payout = float(data.get("pending_payout", 0.0))
	_shipped_day = int(data.get("shipped_day", -1))
