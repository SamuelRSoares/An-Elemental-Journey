# FireProjectile.gd
extends Area2D

@export var speed: float = 400.0
@export var damage: int = 40

var direction: Vector2 = Vector2.RIGHT

func _ready():
	# Se tiver o notificador de tela, conecta o sinal para se deletar
	var notifier = get_node_or_null("VisibleOnScreenNotifier2D")
	if notifier:
		notifier.screen_exited.connect(queue_free)
	
	# Garante que começa olhando para a direção certa (opcional, se o sprite tiver cauda)
	look_at(global_position + direction)
	
	
	# Conecta o sinal de colisão
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	# Move o projétil na direção definida
	position += direction * speed * delta

func _on_body_entered(body):
	# Ignora o próprio player para não se matar
	if body.is_in_group("Player"):
		return

	# Se acertar um inimigo
	if body.is_in_group("Enemy"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		# O projétil explode/some ao acertar
		queue_free()
	
	# Se acertar parede (TileMapLayer ou StaticBody)
	# Assumindo que paredes não estão no grupo Enemy nem Player
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()
