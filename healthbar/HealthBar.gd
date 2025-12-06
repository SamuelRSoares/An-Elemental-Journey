class_name HealthBar
extends Control

@onready var progress_bar: TextureProgressBar = $ProgressBar

func set_initial_health(initial_value: int):
	progress_bar.max_value = initial_value
	progress_bar.value = initial_value

func update_health(new_value: int):
	var tween = create_tween()
	tween.tween_property(progress_bar, "value", new_value, 0.2).set_trans(Tween.TRANS_SINE)
