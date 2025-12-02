# GameOverScreen.gd
extends Control

func _ready():
	visible = false
	# Conecta o botão de reiniciar
	$RestartButton.pressed.connect(_on_restart_pressed)

func _on_restart_pressed():
	# Despausa o jogo antes de reiniciar, senão a próxima cena já começa travada!
	get_tree().paused = false
	# Recarrega a cena atual
	get_tree().reload_current_scene()

func show_game_over():
	visible = true
	# Pausa o jogo (inimigos param, física para)
	get_tree().paused = true
