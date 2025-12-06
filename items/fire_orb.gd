extends Area2D

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.name == "MainCharacter" or body.is_in_group("Player"):
		print("[ITEM] Player pegou a Orbe de Fogo!")
		
		if body.has_method("collect_fire_power"):
			body.collect_fire_power()
			
		queue_free()
