extends Control

# Имя аудио-шины, которой управляем. 
# По умолчанию в Godot это "Master" (общий звук), но можно заменить на "Music", если вы ее создали.
const BUS_NAME = "Master"
var bus_index: int

func _ready() -> void:
	# Находим индекс аудио-шины при запуске
	bus_index = AudioServer.get_bus_index(BUS_NAME)
	
	# Настраиваем слайдер под текущую громкость


# 2. Кнопка ВКЛЮЧИТЬ звук (Unmute)
func _on_unmute_pressed() -> void:
	$PanelContainer/VBoxContainer/unmute.hide()
	$PanelContainer/VBoxContainer/mute.show()
	AudioServer.set_bus_mute(0, true)
	

# 3. Кнопка ВЫКЛЮЧИТЬ звук (Mute)
func _on_mute_pressed() -> void:
	$PanelContainer/VBoxContainer/unmute.show()
	$PanelContainer/VBoxContainer/mute.hide()
	AudioServer.set_bus_mute(0, false)
	


func _on_texture_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")
