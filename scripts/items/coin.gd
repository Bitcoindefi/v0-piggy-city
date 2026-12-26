class_name Coin
extends Area2D
## Moneda coleccionable de Piggy City (port de `components/coin.tsx`).
##
## Nodos hijos esperados en `scenes/items/coin.tscn`:
## - `Visual` (Node2D): dibuja la moneda dorada y ejecuta el bob/spin idle y tween de pickup.
## - `CollisionShape2D`: área circular de detección de pickup.
## - `RespawnTimer` (Timer, one_shot = true): controla el tiempo hasta el respawn.
## - `PickupSfx` (AudioStreamPlayer2D): reproduce el arpegio ascendente al recolectar.
##
## Señales:
## - `collected(coin_id, value, zone)`: emitida por `Coin` al solaparse con Piggy.
##   La escucha `CoinSpawner` (y `Wallet` en issue 06) para sumar monedas y registrar estado.
## - `respawned(coin_id)`: emitida por `Coin` cuando vence `RespawnTimer` y vuelve a estar activa.
##   La escucha `CoinSpawner` / HUD para actualizar contadores.

signal collected(coin_id: String, value: int, zone: String)
signal respawned(coin_id: String)

@export var coin_id: String = ""
@export var zone: String = "nature"
@export var value: int = 1
## Segundos hasta reaparecer tras ser recolectada. Si es <= 0, no hace respawn automático.
@export var respawn_time: float = 15.0
## Grupo o nombre de nodo válido para identificar al jugador Piggy.
@export var player_group: StringName = &"player"
@export var bob_amplitude: float = 3.0
@export var bob_speed: float = 4.5
@export var spin_speed: float = 3.9

var is_collected: bool = false

var _anim_time: float = 0.0
var _active_tween: Tween = null

@onready var _visual: Node2D = $Visual
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _respawn_timer: Timer = $RespawnTimer
@onready var _pickup_sfx: AudioStreamPlayer2D = $PickupSfx


func _ready() -> void:
	# Conecta señales de solapamiento (CharacterBody2D o Area2D de Piggy) y timer de respawn.
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_respawn_timer.one_shot = true
	_respawn_timer.timeout.connect(_on_respawn_timer_timeout)

	if _visual != null and not _visual.draw.is_connected(_on_visual_draw):
		_visual.draw.connect(_on_visual_draw)
		_visual.queue_redraw()

	if _pickup_sfx != null and _pickup_sfx.stream == null:
		_pickup_sfx.stream = _build_coin_arpeggio_wav()


func _process(delta: float) -> void:
	if is_collected or _visual == null:
		return
	_anim_time += delta
	# Animación idle equivalente a `coin-bob` y `coin-spin` en `app/globals.css`.
	_visual.position.y = sin(_anim_time * bob_speed) * bob_amplitude
	_visual.scale.x = maxf(0.18, absf(cos(_anim_time * spin_speed)))


func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		collect()


func _on_area_entered(area: Area2D) -> void:
	if _is_player(area) or _is_player(area.get_parent()):
		collect()


func _is_player(node: Node) -> bool:
	if node == null:
		return false
	return node.is_in_group(player_group) or node.name == &"Piggy"


## Recolecta la moneda, deshabilita colisión, reproduce animación/SFX, emite `collected`
## y programa el respawn si `respawn_time > 0`.
func collect() -> void:
	if is_collected:
		return
	is_collected = true

	set_deferred(&"monitoring", false)
	if _collision_shape != null:
		_collision_shape.set_deferred(&"disabled", true)

	if _pickup_sfx != null and _pickup_sfx.stream != null:
		_pickup_sfx.play()

	_play_pickup_animation()
	collected.emit(coin_id, value, zone)

	if respawn_time > 0.0 and _respawn_timer != null:
		_respawn_timer.start(respawn_time)


## Reactiva la moneda en el mapa con animación pop-in y emite `respawned`.
func respawn() -> void:
	if not is_collected:
		return
	is_collected = false
	_anim_time = 0.0

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	if _visual != null:
		_visual.visible = true
		_visual.position = Vector2.ZERO
		_visual.modulate.a = 1.0
		_visual.scale = Vector2.ZERO
		_active_tween = create_tween()
		_active_tween.tween_property(_visual, ^"scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)

	set_deferred(&"monitoring", true)
	if _collision_shape != null:
		_collision_shape.set_deferred(&"disabled", false)

	respawned.emit(coin_id)


func _on_respawn_timer_timeout() -> void:
	respawn()


func _play_pickup_animation() -> void:
	if _visual == null:
		return
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	_active_tween = create_tween().set_parallel(true)
	_active_tween.tween_property(_visual, ^"position:y", _visual.position.y - 16.0, 0.22) \
		.set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_visual, ^"scale", Vector2(1.35, 1.35), 0.22) \
		.set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_visual, ^"modulate:a", 0.0, 0.22)
	_active_tween.chain().tween_callback(func() -> void:
		if is_collected and _visual != null:
			_visual.visible = false
	)


func _on_visual_draw() -> void:
	# Dibuja moneda dorada equivalente al SVG de `components/coin.tsx`.
	_visual.draw_circle(Vector2(0.0, 2.0), 11.0, Color(0.0, 0.0, 0.0, 0.28))
	_visual.draw_circle(Vector2.ZERO, 11.0, Color("#b45309"))
	_visual.draw_circle(Vector2.ZERO, 9.5, Color("#f59e0b"))
	_visual.draw_circle(Vector2.ZERO, 7.0, Color("#fcd34d"))
	_visual.draw_circle(Vector2(-3.0, -3.5), 2.0, Color(1.0, 1.0, 1.0, 0.55))


func _build_coin_arpeggio_wav() -> AudioStreamWAV:
	# Genera el arpegio B5 -> E6 -> G6 (988, 1319, 1568 Hz) de `lib/audio.ts` sin assets externos.
	var sample_rate: int = 22050
	var freqs: PackedFloat32Array = PackedFloat32Array([988.0, 1319.0, 1568.0])
	var note_step: float = 0.06
	var note_dur: float = 0.12
	var total_dur: float = note_step * float(freqs.size() - 1) + note_dur
	var total_samples: int = int(total_dur * float(sample_rate))
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)

	for i: int in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var sample_val: float = 0.0
		for idx: int in range(freqs.size()):
			var start_t: float = float(idx) * note_step
			var local_t: float = t - start_t
			if local_t >= 0.0 and local_t < note_dur:
				var env: float = 1.0 - (local_t / note_dur)
				var wave: float = 1.0 if sin(TAU * freqs[idx] * local_t) >= 0.0 else -1.0
				sample_val += wave * env * 0.20
		var clamped: int = clampi(int(sample_val * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, clamped)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = pcm
	return wav
