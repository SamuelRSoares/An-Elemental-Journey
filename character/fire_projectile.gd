extends Area2D

@export var speed: float = 400.0
@export var damage: int = 40

var direction: Vector2 = Vector2.RIGHT

func _ready():
	var notifier = get_node_or_null("VisibleOnScreenNotifier2D")
	if notifier:
		notifier.screen_exited.connect(queue_free)
	
	look_at(global_position + direction)
	
	
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("Player"):
		return

	if body.is_in_group("Enemy"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()
