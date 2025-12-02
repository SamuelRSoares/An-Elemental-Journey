# main.gd
extends Node2D

@onready var player = $Player 
@onready var ui = $UI
var goblins_killed: int = 0
@export var target_kills: int = 10
# --- CONFIGURAÇÃO DE SPAWN ---
# Arraste a cena do GoblinMelee.tscn para este campo no Inspector!
@export var enemy_scene: PackedScene 

# Distância mínima e máxima do player para spawnar
@export var min_spawn_distance: float = 300.0
@export var max_spawn_distance: float = 600.0

func _ready():
	print("[Main LOG] Inicializando...")

	if not player or not ui:
		print("[ERRO] Player ou UI não encontrados.")
		return

	# Configura HealthBar (Código antigo)
	var health_bar = ui.get_node("HealthBar")
	if health_bar:
		player.health_changed.connect(health_bar.update_health)
		health_bar.set_initial_health(player.max_health)
	
	# Configura Game Over (Código antigo)
	var game_over_screen = ui.get_node("GameOverScreen")
	if game_over_screen:
		player.player_died.connect(game_over_screen.show_game_over)

	# --- NOVO: Conectar inimigos que já existem na fase ---
	# Isso serve para os Goblins que você colocou manualmente no editor
	for child in get_children():
		if child.is_in_group("Enemy") and child.has_signal("enemy_died"):
			child.enemy_died.connect(_on_enemy_died)
	_update_score_ui()

# --- FUNÇÃO CHAMADA QUANDO UM GOBLIN MORRE ---
func _on_enemy_died():
	# 1. Aumenta a contagem
	goblins_killed += 1
	print("[Main LOG] Goblin morto! Total: %d/%d" % [goblins_killed, target_kills])
	_update_score_ui()
	# 2. Verifica condição de Vitória
	if goblins_killed >= target_kills:
		_trigger_victory()
	else:
		# 3. Se não ganhou ainda, continua o jogo (Spawna novos)
		var amount_to_spawn = randi_range(1, 2)
		for i in range(amount_to_spawn):
			spawn_new_enemy()
func _update_score_ui():
	# Busca o Label na UI
	var score_label = ui.get_node_or_null("ScoreLabel")
	if score_label:
		# Formata o texto. Ex: "Inimigos: 3 / 10"
		score_label.text = "Pontos: %d / %d" % [goblins_killed, target_kills]
		
func _trigger_victory():
	print("[Main LOG] JOGADOR VENCEU!")
	
	# Busca a tela de vitória na UI e exibe
	var victory_screen = ui.get_node_or_null("VictoryScreen")
	if victory_screen:
		victory_screen.show_victory()
	else:
		print("[ERRO] VictoryScreen não encontrada na UI! Verifique o nome do nó.")
# --- LÓGICA DE SPAWN INTELIGENTE ---
func spawn_new_enemy():
	if not enemy_scene:
		print("[ERRO] Cena do Inimigo não definida no Main!")
		return
		
	# Tenta achar uma posição válida até 10 vezes
	# (Limitamos para não travar o jogo num loop infinito se não achar lugar)
	for i in range(10):
		var random_pos = get_random_position_around_player()
		
		if is_position_walkable(random_pos):
			# Se achou lugar bom, cria o bicho
			var enemy = enemy_scene.instantiate()
			enemy.global_position = random_pos
			
			# Conecta o sinal dele também (para o ciclo continuar infinito)
			enemy.enemy_died.connect(_on_enemy_died)
			
			# Adiciona na cena. "call_deferred" é mais seguro durante o jogo rodando.
			call_deferred("add_child", enemy)
			return # Sucesso, sai da função
			
	print("[Main LOG] Falha ao encontrar lugar para spawnar inimigo.")

func get_random_position_around_player() -> Vector2:
	if not player: return Vector2.ZERO
	
	# Gera um ângulo aleatório (0 a 360 graus)
	var angle = randf() * PI * 2
	# Gera uma distância aleatória entre Min e Max
	var distance = randf_range(min_spawn_distance, max_spawn_distance)
	
	# Cria um vetor com esse ângulo e distância
	var offset = Vector2(cos(angle), sin(angle)) * distance
	
	return player.global_position + offset

func is_position_walkable(pos: Vector2) -> bool:
	# --- A MÁGICA DA FÍSICA ---
	# Acessa o estado direto do mundo físico
	var space_state = get_world_2d().direct_space_state
	
	# Prepara uma consulta de ponto (PointQuery)
	var parameters = PhysicsPointQueryParameters2D.new()
	parameters.position = pos
	
	# MÁSCARA DE COLISÃO:
	# Aqui definimos quais camadas (Layers) são consideradas "Paredes".
	# Geralmente Paredes estão na Layer 1. Se estiverem em outra, some os valores (1, 2, 4, 8...).
	# Vamos checar a Layer 1 (Collision Mask 1).
	parameters.collision_mask = 1 
	
	# Pergunta pro Godot: "Tem algo da Layer 1 neste ponto?"
	var results = space_state.intersect_point(parameters)
	
	# Se a lista de resultados estiver vazia, não tem parede. É andável.
	return results.is_empty()
