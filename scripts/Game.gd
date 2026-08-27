extends Control

const save_path = "user://userdata.save"


var money = 0
var amount_per_click = 1

signal money_changed
signal click_indicator

func _ready() -> void:
	load_data()
	emit_signal('money_changed', money)

func save_data():
	var data = {
		"money": money,
	}
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	
func load_data():
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		var data = file.get_var()
		file.close()
		if typeof(data) == TYPE_DICTIONARY:
			money = data.get('money', 0)
		else:
			save_data()

func _on_click_btn_button_down() -> void:
	money += amount_per_click
	emit_signal("money_changed", money)
	emit_signal("click_indicator", amount_per_click)
	save_data()
