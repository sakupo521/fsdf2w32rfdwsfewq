extends Control

@onready var musicLbl  = $PanelContainer/VBoxContainer/RichTextLabel
@onready var allLbl  = $PanelContainer/VBoxContainer/RichTextLabel2
@export var url_to_open_all: String = "https://t.me/ubiycasmerty"
@export var url_to_open_music: String = "https://www.tiktok.com/@jaylonebeats"

func _ready() -> void:
	if musicLbl:
		# Настраиваем поведение мыши для Label кодом
		musicLbl.mouse_filter = Control.MOUSE_FILTER_STOP
		musicLbl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		
		# Подключаем сигнал gui_input к нашей функции и передаем ссылку как параметр
		musicLbl.gui_input.connect(_on_label_input_music)
	if allLbl:
		# Настраиваем поведение мыши для Label кодом
		allLbl.mouse_filter = Control.MOUSE_FILTER_STOP
		allLbl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		
		# Подключаем сигнал gui_input к нашей функции и передаем ссылку как параметр
		allLbl.gui_input.connect(_on_label_input_all)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_label_input_music(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		OS.shell_open(url_to_open_music)

func _on_label_input_all(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		OS.shell_open(url_to_open_all)

func _on_texture_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_rich_text_label_meta_clicked(meta: Variant) -> void:
	var url = str(meta)
	print("Игрок кликнул по музыканту!")
	
	# Открываем соцсеть/музыку музыканта в браузере
	OS.shell_open(url)
