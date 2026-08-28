extends Node
# АВТОЗАГРУЗКА (project.godot -> GameState="*res://scripts/GameState.gd")
# ЕДИНСТВЕННОЕ место, где хранятся монеты, миры, прокачка и вся экономика игры.

const save_path = "user://userdata.save"

const OFFLINE_RATE := 0.5         # пока игра закрыта, капает 50% дохода
const OFFLINE_CAP_SEC := 28800.0  # офлайн-доход не дольше 8 часов
const OFFLINE_MIN_SEC := 60.0     # меньше минуты отсутствия не считаем
const MILESTONE_STEP := 10        # каждый 10-й уровень удваивает эффект товара
const MONEY_CAP := 10_234_065_213_965_526  # потолок int64, чтобы не переполниться

# ---------- Система опыта ----------
const LEVEL_BONUS := 0.1   # +5% к клику и к секунде за каждый уровень
var XP_PER_CLICK := 5     # опыт за клик (пересчитывается от силы клика)
const XP_PER_BUY := 10      # опыт за покупку товара
const SKIN_TIER_STEP := 5   # каждые 5 уровней - новая картинка скина
# Сколько всего картинок скина (файлы assets/skins/1.png .. 30.png).
# Устал рисовать - просто уменьши это число, игра возьмёт первые N.
const SKIN_MAX_TIER := 18


# ---------- Ребитх (сброс с постоянным бонусом) ----------
const REBIRTH_BASE_LEVEL := 50    # уровень для первого ребитха
const REBIRTH_LEVEL_GROWTH := 1.2 # каждое следующее требование больше в 1.2x
const REBIRTH_BONUS := 2.0        # каждый ребитх: x2 ко всему доходу навсегда

# ---------- Конец игры ----------
# Сцена, на которую автоматически переносит игрока, когда ВСЕ улучшения
# докачаны до МАКС. Создай файл scenes/end.tscn (или поменяй путь здесь).
const END_SCENE_PATH := "res://scenes/end.tscn"

var money: int = 0
var amount_per_click: int = 1
var amount_per_sec: int = 0

# База до бонуса уровня (уровень даёт +5% к клику и к секунде)
var base_per_click: int = 5
var base_per_sec: int = 0

# Сколько всего шляп заработано за всё время (траты не уменьшают).
# От этого числа открываются новые миры.
var total_earned: int = 0


# Опыт и уровень скина: играешь - скин качается,
# каждый уровень даёт +5% к клику и к секунде
var xp: int = 0
var level: int = 1
var rebirths: int = 0
var _xp_accum: float = 0.0

# Уровни прокачки (индекс = id товара из store_data)
var upgrade_levels: Array = []

# Сколько начислено за время, пока игра была закрыта (для приветственного попапа)
var offline_gained: float = 0.0

var _income_accum: float = 0.0
var _last_unix_time: int = 0

signal money_changed(new_money)
signal click_indicator(amount)
signal upgrades_changed
signal xp_changed(xp, level)
signal level_up(new_level, skin_tier_changed)
signal rebirth_changed(rebirths)
signal game_finished

# Товары магазина.
# type "click"  - прибавляет к доходу за клик
# type "income" - прибавляет монеты в секунду
# Каждый 10-й уровень товара удваивает его эффект (MILESTONE_STEP).
var store_data: Array = [
	{
		"icon_path": "res://assets/1.png",
		"heading_1": "Красный клик",
		"type": "click", "bonus": 1,
		"base_price": 25, "price_mult": 1.4, "max_level": 50,
	},
	{
		"icon_path": "res://assets/2.png",
		"heading_1": "Генерал",
		"type": "click", "bonus": 5,
		"base_price": 125, "price_mult": 1.4, "max_level": 50,
	},
	{
		"icon_path": "res://assets/3.png",
		"heading_1": "Хорошо",
		"type": "income", "bonus": 1,
		"base_price": 250, "price_mult": 1.4, "max_level": 20,
	},
	{
		"icon_path": "res://assets/4.png",
		"heading_1": "Школьность",
		"type": "income", "bonus": 10,
		"base_price": 2000, "price_mult": 1.5, "max_level": 20,
	},
	{
		"icon_path": "res://assets/5.png",
		"heading_1": "Гитарность",
		"type": "click", "bonus": 25,
		"base_price": 7500, "price_mult": 1.6, "max_level": 20,
	},
	{
		"icon_path": "res://assets/6.png",
		"heading_1": "Грустность",
		"type": "income", "bonus": 100,
		"base_price": 50000, "price_mult": 1.6, "max_level": 20,
	},
	{
		"icon_path": "res://assets/7.png",
		"heading_1": "Баба чай",
		"type": "click", "bonus": 500,
		"base_price": 75000, "price_mult": 1.7, "max_level": 20,
	},
	{
		"icon_path": "res://assets/8.png",
		"heading_1": "Панк",
		"type": "income", "bonus": 5000,
		"base_price": 100000, "price_mult": 1.7, "max_level": 20,
	},
	{
		"icon_path": "res://assets/9.png",
		"heading_1": "Мэлстройность",
		"type": "click", "bonus": 10000,
		"base_price": 5000000, "price_mult": 1.8, "max_level": 10,
	},
	{
		"icon_path": "res://assets/10.png",
		"heading_1": "Бурмалдот",
		"type": "income", "bonus": 100000,
		"base_price": 25000000, "price_mult": 2, "max_level": 10,
	},
	{
		"icon_path": "res://assets/11.png",
		"heading_1": "Возня",
		"type": "click", "bonus": 10000000,
		"base_price": 250000000, "price_mult": 2, "max_level": 5,
	},
]

func _ready() -> void:
	load_data()
	while upgrade_levels.size() < store_data.size():
		upgrade_levels.append(0)
	recalc_stats()
	_apply_offline_income()
	money_changed.emit(money)
	# Если в сейве всё уже прокачано до МАКС - сразу переносим на сцену конца игры
	call_deferred("_check_game_finished")

	# Монеты в секунду: тикаем 10 раз в секунду, счётчик растёт плавно
	var income_timer := Timer.new()
	income_timer.wait_time = 0.1
	income_timer.timeout.connect(_on_income_tick)
	add_child(income_timer)
	income_timer.start()

	# Автосохранение каждые 5 секунд (вместо записи файла на каждый клик)
	var save_timer := Timer.new()
	save_timer.wait_time = 5.0
	save_timer.timeout.connect(save_data)
	add_child(save_timer)
	save_timer.start()

# Сохраняемся при закрытии окна игры
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_data()

# ---------- ЭКОНОМИКА ----------

# Режим покупки в магазине: 1 = x1, 10 = x10, -1 = МАКС (сколько влезет).
# Хранится здесь, потому что кнопки переключения лежат на ГЛАВНОМ экране
# (их подключает GameRoot), а магазин только читает значение.
signal buy_mode_changed(mode: int)
var buy_mode: int = 1

func set_buy_mode(mode: int) -> void:
	if mode == buy_mode:
		return
	buy_mode = mode
	buy_mode_changed.emit(buy_mode)

# Клик по большой кнопке
func click() -> void:
	XP_PER_CLICK = int(amount_per_click / 8.0) # опыт = сила клика / 10 (вниз до целого)
	money += amount_per_click
	total_earned += amount_per_click
	_cap_money()
	add_xp(XP_PER_CLICK)
	money_changed.emit(money)
	click_indicator.emit(amount_per_click)

# Списывает монеты, если их хватает. true - покупка удалась.
func spend(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	save_data()
	return true

# Покупка товара магазина: списание монет + уровень + пересчёт бонусов.
# count = 1 или 10 - купить РОВНО столько уровней (если до МАКС осталось
# меньше - купится сколько осталось); count = -1 - режим МАКС: купить
# сколько влезет на текущие монеты. true - покупка удалась.
func buy_upgrade(id: int, count: int = 1) -> bool:
	if id < 0 or id >= store_data.size():
		return false
	var left := get_levels_left(id)
	if left <= 0:
		return false
	var n := 0
	if count == -1:
		n = get_affordable_count(id)
		if n <= 0:
			return false
	else:
		n = mini(count, left)
	var price := get_item_price_bulk(id, n)
	if money < price:
		return false
	if not spend(price):
		return false
	upgrade_levels[id] = get_level(id) + n
	recalc_stats()
	upgrades_changed.emit()
	add_xp(XP_PER_BUY * n)
	save_data()
	# Последняя покупка могла докачать всё до МАКС - проверяем конец игры
	_check_game_finished()
	return true

# Сколько уровней товара осталось докупить до МАКС
func get_levels_left(id: int) -> int:
	return get_max_level(id) - get_level(id)

# Общая цена покупки count уровней подряд (каждый следующий дороже)
func get_item_price_bulk(id: int, count: int) -> int:
	if count <= 0:
		return get_item_price(id)
	var d: Dictionary = store_data[id]
	var lvl := get_level(id)
	var total := 0.0
	for l in range(lvl, lvl + count):
		total += float(d.get("base_price", 10)) * pow(float(d.get("price_mult", 1.5)), float(l))
	return int(clampf(total, 1.0, 9.0e18))

# Сколько уровней товара игрок может оплатить прямо сейчас (для режима МАКС)
func get_affordable_count(id: int) -> int:
	var d: Dictionary = store_data[id]
	var lvl := get_level(id)
	var left := get_levels_left(id)
	var spent := 0.0
	var n := 0
	while n < left:
		var price := float(d.get("base_price", 10)) * pow(float(d.get("price_mult", 1.5)), float(lvl + n))
		if spent + price > float(money):
			break
		spent += price
		n += 1
	return n

# Пассивный доход (тикается 10 раз в секунду)
func _on_income_tick() -> void:
	if amount_per_sec <= 0:
		return
	_income_accum += float(amount_per_sec) * 0.1
	if _income_accum < 1.0:
		return
	var add := int(_income_accum)
	_income_accum -= float(add)
	money += add
	total_earned += add
	_cap_money()
	# Копим опыт за время пассивного дохода
	_xp_accum += 0.01
	if _xp_accum >= 1.0:
		var xp_add := int(_xp_accum)
		_xp_accum -= float(xp_add)
		add_xp(xp_add)
	money_changed.emit(money)

func _cap_money() -> void:
	if money > MONEY_CAP:
		money = MONEY_CAP

# ---------- РАСЧЁТ БОНУСОВ ----------

# Пересчитать силу клика и доход в секунду из уровней всех товаров
func recalc_stats() -> void:
	base_per_click = 1
	base_per_sec = 0
	for i in range(store_data.size()):
		if get_level(i) <= 0:
			continue
		var val := get_item_bonus(i)
		if store_data[i].get("type", "click") == "click":
			base_per_click += val
		else:
			base_per_sec += val
	_apply_level_bonus()

# Суммарный эффект товара: бонусы всех уровней, каждый 10-й уровень x2
func get_item_bonus(id: int) -> int:
	var d: Dictionary = store_data[id]
	var lvl := get_level(id)
	var total := 0.0
	for l in range(1, lvl + 1):
		total += float(d.get("bonus", 0)) * pow(2.0, floori(l / 10.0))
	return int(total)

# Текст эффекта товара для карточки, например "+1.50K за клик"
func get_item_effect_text(id: int) -> String:
	var total := float(get_item_bonus(id))
	if store_data[id].get("type", "click") == "click":
		return "+" + fmt(total) + " за клик"
	return "+" + fmt(total) + " в секунду"

# Текущая цена товара: растёт с каждым уровнем
func get_item_price(id: int) -> int:
	var d: Dictionary = store_data[id]
	var lvl := get_level(id)
	var raw := float(d.get("base_price", 10)) * pow(float(d.get("price_mult", 1.5)), float(lvl))
	return int(clampf(raw, 1.0, 9.0e18))

func get_level(id: int) -> int:
	if id < 0 or id >= upgrade_levels.size():
		return 0
	return int(upgrade_levels[id])

func get_max_level(id: int) -> int:
	if id < 0 or id >= store_data.size():
		return 0
	return int(store_data[id].get("max_level", 20))

# ---------- СИСТЕМА ОПЫТА ----------

# Сколько опыта нужно для перехода на следующий уровень
func xp_to_next_level(lvl: int) -> int:
	return int(25.0 * pow(float(lvl), 1.6))

# Множитель от уровня скина: ур. 1 -> x1.00, ур. 21 -> x2.00 и т.д.
func level_bonus_mult() -> float:
	return 1.0 + LEVEL_BONUS * float(level - 1)

# Применяем бонус уровня к базовым значениям
func _apply_level_bonus() -> void:
	var mult := level_bonus_mult() * rebirth_bonus_mult()
	amount_per_click = maxi(1, int(roundf(float(base_per_click) * mult)))
	amount_per_sec = int(roundf(float(base_per_sec) * mult))

# Стадия скина: каждые 5 уровней - новая картинка (1..SKIN_MAX_TIER)
# После первого ребитха картинка навсегда остаётся максимальной
func skin_tier() -> int:
	if rebirths >= 1:
		return SKIN_MAX_TIER
	return mini(SKIN_MAX_TIER, 1 + level / SKIN_TIER_STEP)

# Картинка скина достигла последней стадии
func skin_maxed() -> bool:
	return skin_tier() >= SKIN_MAX_TIER

# Сколько уровней осталось до следующей картинки (0 - скин уже максимальный)
func levels_to_next_skin() -> int:
	if skin_tier() >= SKIN_MAX_TIER:
		return 0
	return skin_tier() * SKIN_TIER_STEP - level


# Начисляем опыт, при накоплении поднимаем уровень
func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var tier_before := skin_tier()
	var leveled := false
	while xp >= xp_to_next_level(level):
		xp -= xp_to_next_level(level)
		level += 1
		leveled = true
	if leveled:
		# Уровень скина = постоянное улучшение: +5% к клику и к секунде
		_apply_level_bonus()
		upgrades_changed.emit()
		level_up.emit(level, skin_tier() != tier_before)
		save_data()
	xp_changed.emit(xp, level)

# ---------- РЕБИТХ (сброс с постоянным бонусом) ----------

# Уровень, с которого доступен следующий ребитх: 50, 60, 72, 87...
func rebirth_level_required() -> int:
	return int(ceil(float(REBIRTH_BASE_LEVEL) * pow(REBIRTH_LEVEL_GROWTH, float(rebirths))))

func rebirth_ready() -> bool:
	return level >= rebirth_level_required()

# Постоянный множитель от всех ребитхов: x2, x4, x8...
func rebirth_bonus_mult() -> float:
	return pow(REBIRTH_BONUS, float(rebirths))

# Сброс: уровень/опыт/монеты/товары обнуляются,
# зато весь доход x2 навсегда и следующий ребитх с большего уровня
func do_rebirth(force := false) -> void:
	if not rebirth_ready() and not force:
		return
	rebirths += 1
	money = 0
	for i in range(upgrade_levels.size()):
		upgrade_levels[i] = 0
	level = 1
	xp = 0
	_xp_accum = 0.0
	recalc_stats()
	money_changed.emit(money)
	upgrades_changed.emit()
	rebirth_changed.emit(rebirths)
	save_data()

# ---------- КОНЕЦ ИГРЫ ----------

# Все ли товары прокачаны до максимального уровня
func all_upgrades_maxed() -> bool:
	for i in range(store_data.size()):
		if get_level(i) < get_max_level(i):
			return false
	return true

# Вызывается после каждой покупки и при запуске игры. Как только последнее
# улучшение дошло до МАКС - сигнал game_finished и переход на сцену конца
# игры. Если сцены ещё нет - просто предупреждение в консоль (игра не падает).
# ВНИМАНИЕ: раньше тут было "if not all_upgrades_maxed() and skin_maxed()" -
# это ломало проверку (новичка сразу уносило на сцену конца). Конец игры
# только когда ВСЕ товары докачаны. Хочешь ещё и "скин макс" как условие -
# напиши: if not (all_upgrades_maxed() or skin_maxed()): return
func _check_game_finished() -> void:
	if not skin_maxed():
		return
	game_finished.emit()
	if ResourceLoader.exists(END_SCENE_PATH):
		print("ВСЁ ПРОКАЧАНО! Переходим на сцену конца игры: " + END_SCENE_PATH)
		get_tree().change_scene_to_file.call_deferred(END_SCENE_PATH)
	else:
		push_warning("Все улучшения прокачаны до МАКС, но сцена конца игры не найдена: "
			+ END_SCENE_PATH + " - создай её (или поменяй END_SCENE_PATH), и игра будет переносить туда автоматически.")

# ---------- ПОЛНЫЙ СБРОС (НАЧАТЬ СНАЧАЛА) ----------

# Обнуляет весь прогресс (монеты, товары, уровень, ребитхи), перезаписывает
# сейв и возвращает на главную сцену. Повесь на кнопку "Начать сначала":
#	func _on_restart_pressed() -> void:
#		GameState.reset_save()
func reset_save() -> void:
	money = 0
	total_earned = 0
	level = 1
	xp = 0
	rebirths = 0
	_xp_accum = 0.0
	_income_accum = 0.0
	offline_gained = 0.0
	_last_unix_time = 0
	for i in range(upgrade_levels.size()):
		upgrade_levels[i] = 0
	recalc_stats()
	save_data()
	money_changed.emit(money)
	upgrades_changed.emit()
	xp_changed.emit(xp, level)
	rebirth_changed.emit(rebirths)
	# Перезагружаем главную сцену, чтобы весь интерфейс сбросился
	get_tree().change_scene_to_file.call_deferred("res://scenes/game.tscn")

# ---------- ОФЛАЙН-ДОХОД ----------

func _apply_offline_income() -> void:
	offline_gained = 0.0
	if _last_unix_time <= 0 or amount_per_sec <= 0:
		return
	var elapsed := float(int(Time.get_unix_time_from_system()) - _last_unix_time)
	if elapsed < OFFLINE_MIN_SEC:
		return
	offline_gained = float(amount_per_sec) * minf(elapsed, OFFLINE_CAP_SEC) * OFFLINE_RATE
	money += int(offline_gained)
	total_earned += int(offline_gained)
	_cap_money()

# ---------- ФОРМАТИРОВАНИЕ ЧИСЕЛ ----------

# 1234 -> "1.23K", 5600000 -> "5.60M", чтобы цифры не залезали на весь экран
func fmt(value: float) -> String:
	var suffixes: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]
	var sign := "-" if value < 0.0 else ""
	var x := absf(value)
	var i := 0
	while x >= 1000.0 and i < suffixes.size() - 1:
		x /= 1000.0
		i += 1
	# 999999 -> "1.00M", а не "1000K"
	if i > 0 and i < suffixes.size() - 1 and int(roundf(x)) >= 1000:
		x /= 1000.0
		i += 1
	if i == 0:
		return sign + str(int(roundf(x)))
	if x < 10.0:
		return "%s%.2f%s" % [sign, x, suffixes[i]]
	if x < 100.0:
		return "%s%.1f%s" % [sign, x, suffixes[i]]
	return "%s%d%s" % [sign, int(roundf(x)), suffixes[i]]

# Деньги для главного счётчика: на потолке MONEY_CAP выводим "MAX",
# меньше потолка - обычное число ("1.23M Шляп")
func fmt_money(value: float) -> String:
	if value >= float(MONEY_CAP):
		return "MAX"
	return fmt(value) + " Шляп"

# удвоение денег

func double_money():
	money = money*2
	_cap_money()
	money_changed.emit(money)
	save_data()

func double_xp():
	xp = xp*2


# ---------- РЕЖИМ РАЗРАБОТЧИКА (dev-панель) ----------

func debug_add_money(amount: int) -> void:
	money += amount
	total_earned += amount
	_cap_money()
	money_changed.emit(money)
	save_data()

# Поднять уровень без опыта (картинка скина тоже обновится)
func debug_add_levels(count: int) -> void:
	if count <= 0:
		return
	var tier_before := skin_tier()
	level += count
	_apply_level_bonus()
	upgrades_changed.emit()
	level_up.emit(level, skin_tier() != tier_before)
	xp_changed.emit(xp, level)
	save_data()

func debug_force_rebirth() -> void:
	do_rebirth(true)

# Полный сброс (старое dev-имя, оставлено для совместимости)
func debug_reset_save() -> void:
	reset_save()

# ---------- СОХРАНЕНИЕ ----------

func save_data() -> void:
	var data = {
		"money": money,
		"totalEarned": total_earned,
		"upgradeLevels": upgrade_levels,
		"xp": xp,
		"level": level,
		"rebirths": rebirths,
		"lastTime": int(Time.get_unix_time_from_system()),
	}
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Не удалось открыть файл сохранения: " + save_path)
		return
	file.store_var(data)
	file.close()

func load_data() -> void:
	if not FileAccess.file_exists(save_path):
		save_data()
		return
	var file = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var data = file.get_var()
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	money = int(data.get("money", 0))
	total_earned = int(data.get("totalEarned", 0))
	upgrade_levels = data.get("upgradeLevels", [])
	xp = int(data.get("xp", 0))
	level = int(data.get("level", 1))
	rebirths = int(data.get("rebirths", 0))
	_last_unix_time = int(data.get("lastTime", 0))
