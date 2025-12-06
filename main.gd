
extends Node2D

@onready var player = $Player 
@onready var ui = $UI
var goblins_killed: int = 0
@export var target_kills: int = 10
@export var enemy_scene: PackedScene 

@export var min_spawn_distance: float = 300.0
@export var max_spawn_distance: float = 600.0

func _ready():
	print("[Main LOG] Inicializando...")

	if not player or not ui:
		print("[ERRO] Player ou UI não encontrados.")
		return

	var health_bar = ui.get_node("HealthBar")
	if health_bar:
		player.health_changed.connect(health_bar.update_health)
		health_bar.set_initial_health(player.max_health)
	
	var game_over_screen = ui.get_node("GameOverScreen")
	if game_over_screen:
		player.player_died.connect(game_over_screen.show_game_over)

	for child in get_children():
		if child.is_in_group("Enemy") and child.has_signal("enemy_died"):
			child.enemy_died.connect(_on_enemy_died)
	_update_score_ui()

func _on_enemy_died():
	goblins_killed += 1
	print("[Main LOG] Goblin morto! Total: %d/%d" % [goblins_killed, target_kills])
	_update_score_ui()
	if goblins_killed >= target_kills:
		_trigger_victory()
	else:
		var amount_to_spawn = randi_range(1, 2)
		for i in range(amount_to_spawn):
			spawn_new_enemy()
func _update_score_ui():
	var score_label = ui.get_node_or_null("ScoreLabel")
	if score_label:
		score_label.text = "Pontos: %d / %d" % [goblins_killed, target_kills]
		
func _trigger_victory():
	print("[Main LOG] JOGADOR VENCEU!")
	
	var victory_screen = ui.get_node_or_null("VictoryScreen")
	if victory_screen:
		victory_screen.show_victory()
	else:
		print("[ERRO] VictoryScreen não encontrada na UI! Verifique o nome do nó.")
func spawn_new_enemy():
	if not enemy_scene:
		print("[ERRO] Cena do Inimigo não definida no Main!")
		return
		
	for i in range(10):
		var random_pos = get_random_position_around_player()
		
		if is_position_walkable(random_pos):
			var enemy = enemy_scene.instantiate()
			enemy.global_position = random_pos
			
			enemy.enemy_died.connect(_on_enemy_died)
			
			call_deferred("add_child", enemy)
			return
			
	print("[Main LOG] Falha ao encontrar lugar para spawnar inimigo.")

func get_random_position_around_player() -> Vector2:
	if not player: return Vector2.ZERO
	
	var angle = randf() * PI * 2
	var distance = randf_range(min_spawn_distance, max_spawn_distance)
	
	var offset = Vector2(cos(angle), sin(angle)) * distance
	
	return player.global_position + offset

func is_position_walkable(pos: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	
	var parameters = PhysicsPointQueryParameters2D.new()
	parameters.position = pos
	
	parameters.collision_mask = 1 
	
	var results = space_state.intersect_point(parameters)
	
	return results.is_empty()
