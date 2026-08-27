extends Control

@onready var grid: GridContainer = $ScrollContainer/GridContainer
var store_item: PackedScene = preload("res://scenes/store_items.tscn")

var item_nodes: Array = []

# true, если автозагрузка GameState работает как надо
var _state_ok: bool = false

func _ready() -> void:
	# Проверяем, что автозагрузка на месте (защита от рассинхрона файлов)
	_state_ok = ("upgrade_levels" in GameState) \
		and GameState.has_method("buy_upgrade") \
		and GameState.has_signal("money_changed") \
		and GameState.has_signal("upgrades_changed")
	if not _state_ok:
		push_error("МАГАЗИН: автозагрузка GameState не работает! Проверьте, что в project.godot есть строка GameState=\"*res://scripts/GameState.gd\" и файл scripts/GameState.gd на месте.")

	rebuild_store()

	if not _state_ok:
		return

	# Следим за монетами: кнопки сами блокируются/разблокируются
	GameState.money_changed.connect(_on_game_money_changed)

# Строим магазин: все товары из store_data по порядку
func rebuild_store() -> void:
	# Очищаем сетку перед заполнением
	for child in grid.get_children():
		child.queue_free()
	item_nodes.clear()

	if not _state_ok:
		return

	for i in range(GameState.store_data.size()):
		create_store_item_ui(GameState.store_data[i], i)

	update_all_items()

func create_store_item_ui(data: Dictionary, id: int) -> void:
	var temp = store_item.instantiate()

	# ВАЖНО: Сначала добавляем на сцену, чтобы сработали @onready переменные внутри товара!
	grid.add_child(temp)

	# Теперь настраиваем данные
	if temp.has_method("setup"):
		temp.setup(data, id)

	# Подключаем сигнал покупки
	temp.item_buy_pressed.connect(on_item_buy_pressed)

	# Запоминаем карточку (порядок добавления = id товара)
	item_nodes.append(temp)

# ПОКУПКА: GameState.buy_upgrade сам отнимает монеты, повышает уровень
# и пересчитывает бонусы. Цена следующей покупки вырастет автоматически.
func on_item_buy_pressed(id: int) -> void:
	if not _state_ok or id < 0 or id >= GameState.store_data.size():
		return

	if not GameState.buy_upgrade(id):
		# Не хватило монет - мигаем карточкой красным
		if id < item_nodes.size() and is_instance_valid(item_nodes[id]):
			item_nodes[id].flash_error()
		print("Не хватает монет: нужно " + GameState.fmt(GameState.get_item_price(id))
			+ ", есть " + GameState.fmt(GameState.money))
		return

	# Успех - мигаем зелёным
	if id < item_nodes.size() and is_instance_valid(item_nodes[id]):
		item_nodes[id].flash_success()

	print(GameState.store_data[id].get("heading_1", "Товар") + " куплен! Уровень: "
		+ str(GameState.get_level(id)) + ". Новая цена: "
		+ GameState.fmt(GameState.get_item_price(id)))

	update_all_items()

# Обновляем все карточки: цену, уровень, эффект и доступность кнопки
func update_all_items() -> void:
	for i in range(item_nodes.size()):
		var node = item_nodes[i]
		if not is_instance_valid(node):
			continue
		var level: int = GameState.get_level(i)
		var max_level: int = GameState.get_max_level(i)
		var maxed := level >= max_level
		var affordable: bool = _state_ok and GameState.money >= GameState.get_item_price(i)
		node.update_state(
			GameState.get_item_price(i),
			level,
			max_level,
			affordable and not maxed,
			GameState.get_item_effect_text(i)
		)

func _on_game_money_changed(_new_money) -> void:
	update_all_items()
