# main_character.gd
extends CharacterBody2D

# --- Constantes e Exportações ---
@export var speed: float = 200.0
@export var max_health: int = 100
@export var attack_damage: int = 20
signal player_died

# --- NOVO: Referência para a cena da Bola de Fogo ---
# ARRASTE A CENA fire_projectile.tscn PARA CA NO INSPECTOR
@export var projectile_scene: PackedScene 

# --- Controle de Knockback ---
var knockback_vector: Vector2 = Vector2.ZERO
var knockback_timer: float = 0.0
@export var knockback_duration: float = 0.2
@export var knockback_strength: float = 300.0

# --- Efeito visual de dano ---
var is_taking_damage: bool = false
@export var damage_flash_time: float = 0.1

# --- Sinais ---
signal health_changed(new_health)

# --- Referências de Nós ---
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_area: Area2D = $PlayerAttackArea 
@onready var attack_collision: CollisionShape2D = $PlayerAttackArea/CollisionShape2D

# --- Variáveis de Estado ---
var current_health: int
var last_move_vector: Vector2 = Vector2(0, 1) # Padrão para baixo/direita
var is_attacking: bool = false
var enemies_hit_this_attack: Array = [] 
var default_sprite_scale: Vector2 

# --- Estado do Poder de Fogo ---
var has_fire_power: bool = false
var current_attack_type: String = "normal"

func _ready():
	print("[Player LOG] Player inicializando...")
	current_health = max_health
	default_sprite_scale = anim_sprite.scale
	
	if attack_collision:
		attack_collision.disabled = true
		
	anim_sprite.animation_finished.connect(_on_animation_finished)
	
	if not attack_area.body_entered.is_connected(_on_attack_area_body_entered):
		attack_area.body_entered.connect(_on_attack_area_body_entered)

func _physics_process(_delta: float) -> void:
	if current_health <= 0:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if knockback_timer > 0.0:
		velocity = knockback_vector
		move_and_slide()
		knockback_timer -= _delta
		return

	# --- Input de Ataque Normal (K) ---
	if Input.is_action_just_pressed("attack"):
		start_attack("normal")
		return 
	
	# --- Input de Ataque de Fogo ---
	if Input.is_action_just_pressed("fire_attack"):
		if has_fire_power:
			start_attack("fire")
		else:
			print("[Player] Você ainda não tem o poder de fogo!")
		return

	# --- Movimentação ---
	var input_vector = Vector2.ZERO
	if Input.is_action_pressed("ui_right"): input_vector.x += 1
	if Input.is_action_pressed("ui_left"): input_vector.x -= 1
	if Input.is_action_pressed("ui_down"): input_vector.y += 1
	if Input.is_action_pressed("ui_up"): input_vector.y -= 1

	velocity = input_vector.normalized() * speed
	move_and_slide()
	update_animation(input_vector)

func start_attack(type: String):
	if is_attacking: return
		
	is_attacking = true
	current_attack_type = type 
	enemies_hit_this_attack.clear()
	
	# Gambiarra da escala
	anim_sprite.scale = default_sprite_scale * 1.8
	
	if type == "fire":
		# --- LÓGICA DE PROJÉTIL ---
		anim_sprite.play("attack_fire")
		anim_sprite.modulate = Color(1, 0.2, 0.2) 
		
		# Espera um pouquinho (0.2s) para sincronizar com a animação antes de soltar a bola
		await get_tree().create_timer(0.2).timeout
		_spawn_projectile()
		
	else:
		# --- LÓGICA CORPO A CORPO (NORMAL) ---
		anim_sprite.play("attack_side")
		anim_sprite.modulate = Color(1, 1, 1)
		
		# Liga a hitbox melee
		attack_collision.set_deferred("disabled", false)
		await get_tree().physics_frame
		_check_overlapping_bodies()

func _spawn_projectile():
	# Verifica se a cena foi atribuída
	if not projectile_scene:
		print("[ERRO] Cena do projétil não atribuída no Inspector do Player!")
		return

	# Instancia o projétil
	var projectile = projectile_scene.instantiate()
	
	# Define a posição inicial (no centro do player)
	projectile.global_position = global_position
	
	# Calcula a direção baseado na última direção de movimento
	var direction = last_move_vector
	if direction == Vector2.ZERO:
		direction = Vector2(1, 0) # Padrão direita se parado
		if anim_sprite.flip_h: direction = Vector2(-1, 0) # Esquerda se flipado
	
	# --- CORREÇÃO AQUI ---
	# Remova o sinal de menos (-). 
	# Agora ele obedece a direção original (Frente).
	projectile.direction = direction.normalized()
	
	# Adiciona na cena principal
	get_tree().current_scene.add_child(projectile)

# --- MÉTODOS DE ATAQUE CORPO A CORPO ---
func _check_overlapping_bodies():
	# Só verifica hitbox melee se for ataque normal
	if current_attack_type != "normal": return
	
	var bodies = attack_area.get_overlapping_bodies()
	for body in bodies:
		deal_damage_to(body)

func _on_attack_area_body_entered(body):
	# Só verifica hitbox melee se for ataque normal
	if is_attacking and current_attack_type == "normal":
		deal_damage_to(body)

func deal_damage_to(body):
	if body.is_in_group("Enemy") and body not in enemies_hit_this_attack:
		print("[PLAYER] Espada acertou: ", body.name)
		if body.has_method("take_damage"):
			body.take_damage(attack_damage)
			enemies_hit_this_attack.append(body)

func _on_animation_finished():
	if is_attacking:
		is_attacking = false
		attack_collision.set_deferred("disabled", true)
		enemies_hit_this_attack.clear()
		
		# Restaura escala e cor
		anim_sprite.scale = default_sprite_scale
		anim_sprite.modulate = Color(1, 1, 1)
		
		update_animation(Vector2.ZERO)

# --- Lógica de Coletar o Item ---
func collect_fire_power():
	has_fire_power = true
	print("[Player] PODER DE FOGO ADQUIRIDO! Aperte a tecla configurada.")
	anim_sprite.modulate = Color.GREEN
	await get_tree().create_timer(0.5).timeout
	anim_sprite.modulate = Color.WHITE

func update_animation(input_vector: Vector2) -> void:
	if is_attacking: return 

	var new_anim: String
	if input_vector != Vector2.ZERO:
		last_move_vector = input_vector
		if input_vector.y < 0: new_anim = "walk_up"
		elif input_vector.y > 0: new_anim = "walk_down"
		else: new_anim = "walk_side"
	else:
		if last_move_vector.y < 0: new_anim = "idle_up"
		elif last_move_vector.y > 0: new_anim = "idle_down"
		else: new_anim = "idle_side"

	if last_move_vector.x != 0:
		anim_sprite.flip_h = last_move_vector.x < 0
		if last_move_vector.x < 0: attack_area.scale.x = -1
		else: attack_area.scale.x = 1

	if anim_sprite.animation != new_anim:
		anim_sprite.play(new_anim)

func take_damage(amount: int, source_position: Vector2 = position):
	if current_health <= 0: return
	var old_health = current_health
	current_health = max(0, current_health - amount)
	knockback_vector = (position - source_position).normalized() * knockback_strength
	knockback_timer = knockback_duration
	is_taking_damage = true
	anim_sprite.modulate = Color(1, 0.4, 0.4)
	get_tree().create_timer(damage_flash_time).timeout.connect(func ():
		if not is_attacking or current_attack_type != "fire":
			anim_sprite.modulate = Color(1, 1, 1)
		is_taking_damage = false
	)
	health_changed.emit(current_health)
	if current_health <= 0: handle_death()

func handle_death():
	print("[Player LOG] O jogador morreu!")
	player_died.emit()
