extends VBoxContainer

@onready var money_label = $Money

func _on_game_money_changed(amount) -> void:
	# На максимальном значении показываем "MAX", иначе "1.23M Шляп"
	money_label.text = GameState.fmt_money(float(amount))
