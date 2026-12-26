extends Node2D
## Escena de prueba standalone para verificar pickup, conteo y respawn de monedas (issue #8).
##
## Nodos:
## - `CoinSpawner` (`scripts/items/coin_spawner.gd`): emite `coin_collected` y `coin_respawned`.
## - `Piggy` (CharacterBody2D, en grupo `"player"`, layer 2): jugador de prueba controlado con WASD/flechas.
## - `HudLayer/StatusLabel` (Label): muestra wallet acumulada y monedas activas recolectadas.

var _wallet_balance: int = 0

@onready var _spawner: CoinSpawner = $CoinSpawner
@onready var _piggy: CharacterBody2D = $Piggy
@onready var _status_label: Label = $HudLayer/StatusLabel


func _ready() -> void:
	if _piggy != null:
		_piggy.add_to_group(&"player")
		if not _piggy.draw.is_connected(_on_piggy_draw):
			_piggy.draw.connect(_on_piggy_draw)
			_piggy.queue_redraw()

	if _spawner != null:
		# Conecta señales del spawner hacia el HUD de prueba.
		_spawner.coin_collected.connect(_on_coin_collected)
		_spawner.coin_respawned.connect(_on_coin_respawned)
		_update_hud(_spawner.get_collected_count(), _spawner.get_total_coins())


func _physics_process(_delta: float) -> void:
	if _piggy == null:
		return
	var dir := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	_piggy.velocity = dir * 180.0
	_piggy.move_and_slide()


func _on_coin_collected(_coin_id: String, value: int, _zone: String, active_count: int, total: int) -> void:
	_wallet_balance += value
	_update_hud(active_count, total)


func _on_coin_respawned(_coin_id: String, active_count: int, total: int) -> void:
	_update_hud(active_count, total)


func _update_hud(active_count: int, total: int) -> void:
	if _status_label != null:
		_status_label.text = "Wallet: %d | Recogidas: %d/%d (respawn: %.0fs)" % [
			_wallet_balance,
			active_count,
			total,
			_spawner.default_respawn_time if _spawner != null else 0.0,
		]


func _on_piggy_draw() -> void:
	if _piggy != null:
		_piggy.draw_circle(Vector2.ZERO, 14.0, Color("#f472b6"))
		_piggy.draw_circle(Vector2(0.0, 2.0), 6.0, Color("#fbcfe8"))
