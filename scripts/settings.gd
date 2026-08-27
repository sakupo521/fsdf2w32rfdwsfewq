extends Control

# Имя аудио-шины, которой управляем. 
# По умолчанию в Godot это "Master" (общий звук), но можно заменить на "Music", если вы ее создали.
const BUS_NAME = "Master"
var bus_index: int

func _ready() -> void:
	# Находим индекс аудио-шины при запуске
	bus_index = AudioServer.get_bus_index(BUS_NAME)
	
	# Настраиваем слайдер под текущую громкость
	var current_volume_db = AudioServer.get_bus_volume_db(bus_index)
	# Переводим децибелы в проценты (от 0 до 100) и ставим значение слайдера
	$PanelContainer/VBoxContainer/HBoxContainer/HSlider.value = db_to_linear(current_volume_db) * 100.0


# 2. Кнопка ВКЛЮЧИТЬ звук (Unmute)
func _on_unmute_pressed() -> void:
	# Выключаем режим Mute в Godot
	AudioServer.set_bus_mute(bus_index, false)
	
	# Возвращаем слайдер на нормальную громкость (например, 50%)
	$PanelContainer/VBoxContainer/HBoxContainer/HSlider.value = 50
	
	# Меняем видимость кнопок
	$PanelContainer/VBoxContainer/HBoxContainer/Unmute.hide()
	$PanelContainer/VBoxContainer/HBoxContainer/Mute.show()


# 3. Кнопка ВЫКЛЮЧИТЬ звук (Mute)
func _on_mute_pressed() -> void:
	# Включаем режим Mute в Godot
	AudioServer.set_bus_mute(bus_index, true)
	
	# Сбрасываем слайдер на 0
	$PanelContainer/VBoxContainer/HBoxContainer/HSlider.value = 0
	
	# Меняем видимость кнопок
	$PanelContainer/VBoxContainer/HBoxContainer/Unmute.show()
	$PanelContainer/VBoxContainer/HBoxContainer/Mute.hide()
