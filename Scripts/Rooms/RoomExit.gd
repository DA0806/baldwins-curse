extends Area2D

## Salida de sala. Lleva el estado actual a `target_room`/`target_spawn`, o
## termina la partida si `ends_run` está activo.

@export var target_room: String = ""
@export var target_spawn: String = "start"
@export var required_mask: String = ""
@export var manual_interaction: bool = false
@export var ends_run: bool = false
@export var size: Vector2 = Vector2(32, 96)
## Marco provisional. Se apaga cuando la sala pone su propio arco.
@export var draw_frame: bool = true

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not manual_interaction and not RunSession.of(self).expedition:
		try_travel(body)

func expedition_block_reason(origin: String, masks: Array) -> String:
	var expedition := RunSession.of(self).expedition
	var destination := expedition.EPILOGUE if ends_run else target_room
	return expedition.passage_block_reason(origin, destination, masks)

func try_travel(body: Node2D) -> void:
	if not body.is_in_group("player") or body.health.is_dead():
		return
	var session := RunSession.of(self)
	if not session.expedition and not required_mask.is_empty() and not body.inventory.to_state().masks.has(required_mask):
		return
	if ends_run:
		session.finish_run()
	else:
		session.travel(target_room, target_spawn, body)

## Marco de puerta en marfil.
func _draw() -> void:
	if not draw_frame:
		return
	draw_rect(Rect2(-size / 2.0, size), Color("e5d6b3"), false, 2.0)
