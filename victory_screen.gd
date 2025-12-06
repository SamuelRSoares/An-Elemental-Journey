extends Control

func _ready():
	visible = false
	var restart_btn = get_node_or_null("RestartButton")
	if restart_btn:
		restart_btn.pressed.connect(_on_restart_pressed)

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func show_victory():
	visible = true
	get_tree().paused = true
