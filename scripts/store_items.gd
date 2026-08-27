extends PanelContainer

# Сигнал передает ID нажатого товара
signal item_buy_pressed(id: int)

@onready var texture = $HBoxContainer/MarginContainer/TextureRect
@onready var heading_1 = $HBoxContainer/MarginContainer2/VBoxContainer/Heading1
@onready var heading_2 = $HBoxContainer/MarginContainer2/VBoxContainer/Heading2
@onready var button = $HBoxContainer/MarginContainer2/VBoxContainer/Button
@onready var level_label = $HBoxContainer/MarginContainer3/Label

var id: int

func setup(data: Dictionary, p_id: int) -> void:
	id = p_id

	# Безопасно загружаем иконку, только если путь существует
	var path = data.get('icon_path', '')
	if path != "" and ResourceLoader.exists(path):
		texture.texture = load(path)
	else:
		push_warning("Файл иконки не найден по пути: " + str(path))

	heading_1.text = data.get('heading_1', 'Без названия')

# Вызывается store.gd: обновляет цену, уровень, эффект и доступность кнопки
func update_state(price: int, level: int, max_level: int, affordable: bool, effect_text: String = "") -> void:
	# Счётчик уровня справа, например "12/100"
	level_label.text = "%d/%d" % [level, max_level]

	# Текущий эффект товара, например "+1.50K за клик"
	if effect_text != "":
		heading_2.text = effect_text

	if level >= max_level:
		button.text = "МАКС"
		button.disabled = true
	else:
		# Цена в сокращённом виде: 1.23M Шляп
		button.text = GameState.fmt(price) + " Шляп"
		# Кнопка серая, пока не хватает монет
		button.disabled = not affordable

# Этот метод привязан к сигналу pressed кнопки в store_items.tscn
func _on_button_pressed() -> void:
	item_buy_pressed.emit(id)

# Мигаем красным, если монет не хватило
func flash_error() -> void:
	modulate = Color(1.0, 0.4, 0.4)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.4)

# Мигаем зелёным при успешной покупке
func flash_success() -> void:
	modulate = Color(0.5, 1.0, 0.5)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35)
