extends Control

func _ready():
	visible = false
	$RestartButton.pressed.connect(_on_restart_pressed)

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func show_game_over():
	visible = true
	get_tree().paused = true
