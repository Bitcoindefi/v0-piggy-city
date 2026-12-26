class_name CoinSpawner
extends Node2D
## Instancia y coordina las 16 monedas del vecindario (port de `COINS` en `components/neighborhood-map.tsx`).
##
## Señales:
## - `coin_collected(coin_id, value, zone, active_collected_count, total_coins)`:
##   Emitida por `CoinSpawner` cuando cualquier `Coin` hija emite `collected`.
##   Escuchada por el HUD / sistema de quests / `Wallet` (issue 06).
## - `coin_respawned(coin_id, active_collected_count, total_coins)`:
##   Emitida por `CoinSpawner` cuando una `Coin` hija emite `respawned`.
## - `all_coins_collected()`:
##   Emitida cuando todas las monedas del mapa están recolectadas simultáneamente.

signal coin_collected(coin_id: String, value: int, zone: String, active_collected_count: int, total_coins: int)
signal coin_respawned(coin_id: String, active_collected_count: int, total_coins: int)
signal all_coins_collected()

## 16 puntos de spawn verificados (4 por zona), idénticos a `components/neighborhood-map.tsx`.
const DEFAULT_COIN_SPAWNS: Array[Dictionary] = [
	# NATURE
	{"id": "n1", "x": 4,  "y": 2,  "zone": "nature"},
	{"id": "n2", "x": 7,  "y": 3,  "zone": "nature"},
	{"id": "n3", "x": 5,  "y": 6,  "zone": "nature"},
	{"id": "n4", "x": 8,  "y": 8,  "zone": "nature"},
	# HOME
	{"id": "h1", "x": 11, "y": 2,  "zone": "home"},
	{"id": "h2", "x": 13, "y": 4,  "zone": "home"},
	{"id": "h3", "x": 13, "y": 6,  "zone": "home"},
	{"id": "h4", "x": 12, "y": 8,  "zone": "home"},
	# BUSINESS
	{"id": "b1", "x": 9,  "y": 11, "zone": "business"},
	{"id": "b2", "x": 10, "y": 13, "zone": "business"},
	{"id": "b3", "x": 9,  "y": 15, "zone": "business"},
	{"id": "b4", "x": 12, "y": 15, "zone": "business"},
	# ABSTRACT
	{"id": "a1", "x": 16, "y": 7,  "zone": "abstract"},
	{"id": "a2", "x": 18, "y": 7,  "zone": "abstract"},
	{"id": "a3", "x": 20, "y": 7,  "zone": "abstract"},
	{"id": "a4", "x": 13, "y": 11, "zone": "abstract"},
]

@export var coin_scene: PackedScene = preload("res://scenes/items/coin.tscn")
## Tamaño de celda en píxeles para convertir coordenadas de grilla (24x18) a mundo 2D.
@export var cell_size: Vector2 = Vector2(32.0, 32.0)
## Tiempo de respawn en segundos aplicado a cada moneda instanciada (<= 0 desactiva respawn).
@export var default_respawn_time: float = 15.0
@export var spawn_on_ready: bool = true

var _coins_by_id: Dictionary = {}
var _collected_ids: Dictionary = {}


func _ready() -> void:
	if spawn_on_ready:
		spawn_default_coins()


## Instancia las 16 monedas en sus coordenadas de grilla centradas en cada celda.
func spawn_default_coins() -> void:
	clear_coins()
	if coin_scene == null:
		push_warning("CoinSpawner: `coin_scene` no está asignada.")
		return

	for entry: Dictionary in DEFAULT_COIN_SPAWNS:
		var coin_node: Node = coin_scene.instantiate()
		var coin := coin_node as Coin
		if coin == null:
			coin_node.queue_free()
			push_warning("CoinSpawner: `coin_scene` debe tener script `Coin`.")
			continue

		var cid: String = str(entry["id"])
		coin.name = "Coin_%s" % cid
		coin.coin_id = cid
		coin.zone = str(entry["zone"])
		coin.respawn_time = default_respawn_time
		coin.position = Vector2(
			(float(entry["x"]) + 0.5) * cell_size.x,
			(float(entry["y"]) + 0.5) * cell_size.y
		)

		coin.collected.connect(_on_coin_collected)
		coin.respawned.connect(_on_coin_respawned)
		add_child(coin)
		_coins_by_id[cid] = coin


func clear_coins() -> void:
	for child: Node in get_children():
		if child is Coin:
			child.queue_free()
	_coins_by_id.clear()
	_collected_ids.clear()


func get_total_coins() -> int:
	return _coins_by_id.size()


func get_collected_count() -> int:
	return _collected_ids.size()


func _on_coin_collected(coin_id: String, value: int, zone: String) -> void:
	_collected_ids[coin_id] = true

	# Integración opcional con el autoload `Wallet` (issue 06) sin acoplamiento duro.
	var wallet: Node = get_node_or_null(^"/root/Wallet")
	if wallet != null and wallet.has_method(&"add_coins"):
		wallet.call(&"add_coins", value)

	var active_count: int = _collected_ids.size()
	var total: int = _coins_by_id.size()
	coin_collected.emit(coin_id, value, zone, active_count, total)

	if total > 0 and active_count >= total:
		all_coins_collected.emit()


func _on_coin_respawned(coin_id: String) -> void:
	_collected_ids.erase(coin_id)
	coin_respawned.emit(coin_id, _collected_ids.size(), _coins_by_id.size())
