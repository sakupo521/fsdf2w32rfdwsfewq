extends MarginContainer

# Получи эти переменные перетаскиванием с зажатым Ctrl из дерева сцены:
@onready var template = $"../../Indicators/Templates" # Проверь правильный путь перетаскиванием!
@onready var click_button = $CenterContainer/ClickBtn
@onready var indicators = $"../../Indicators"

func _ready() -> void:
	click_button.pivot_offset = click_button.size / 2

func _on_click_btn_button_down() -> void:
	var tween = get_tree().create_tween()
	tween.tween_property(click_button, "scale", Vector2(0.9, 0.9), 0.1)

func _on_click_btn_button_up() -> void:
	var tween = get_tree().create_tween()
	tween.tween_property(click_button, "scale", Vector2(1.0, 1.0), 0.1)

func _on_game_click_indicator(amount) -> void:
	var indicator = template.duplicate()
	indicator.text = "+" + GameState.fmt(amount)
	
	# Случайное смещение в радиусе 30 пикселей
	var offset = Vector2.from_angle(randf() * TAU) * randf_range(50, 300)
	indicator.global_position = get_global_mouse_position() + offset
	
	indicator.visible = true
	indicators.add_child(indicator)
	indicator.get_child(0).start()
