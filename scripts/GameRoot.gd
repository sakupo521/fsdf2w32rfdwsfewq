extends Control
# Скрипт КОРНЯ СЦЕНЫ game.tscn. Ничего не хранит - только отображает
# данные из автозагрузки GameState и передаёт ей клики.

signal money_changed(new_money)
signal click_indicator(amount)

@onready var per_click_lbl = get_node_or_null("LeftPanel/MarginContainer/Stats/HBoxContainer/perClick")
@onready var per_sec_lbl = get_node_or_null("LeftPanel/MarginContainer/Stats/HBoxContainer/perSec")
@onready var offline_lbl = get_node_or_null("OfflinePopup")
@onready var click_btn = get_node_or_null("LeftPanel/MarginContainer/CenterContainer/ClickBtn")
@onready var skin_lbl = get_node_or_null("LeftPanel/MarginContainer/Stats/LevelRow/SkinLabel")
@onready var level_lbl = get_node_or_null("LeftPanel/MarginContainer/Stats/LevelRow/LevelLabel")
@onready var xp_bar = get_node_or_null("LeftPanel/MarginContainer/Stats/LevelRow/XPBar")
@onready var xp_lbl = get_node_or_null("LeftPanel/MarginContainer/Stats/LevelRow/XPBar/XPLabel")

var _popup_tween: Tween

var is_ad_open = false

func _ready() -> void:
	YandexSDK.init_game()
	YandexSDK.show_interstitial_ad()
	
	YandexSDK.connect("interstitial_ad", fs_ad_res)
	YandexSDK.connect("rewarded_ad", rew_ad_res_money)
	
	GameState.money_changed.connect(_on_game_money_changed)
	GameState.click_indicator.connect(_on_game_click_indicator)
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	GameState.xp_changed.connect(_on_xp_changed)
	GameState.level_up.connect(_on_level_up)

	# Показываем значения, загруженные из сохранения
	money_changed.emit(GameState.money)
	_update_labels()
	_update_skin()
	_update_level_ui()
	_show_offline_popup()

func _update_labels() -> void:
	if per_click_lbl != null:
		per_click_lbl.text = GameState.fmt(GameState.amount_per_click) + " ЗА КЛИК |"
	if per_sec_lbl != null:
		per_sec_lbl.text = " " + GameState.fmt(GameState.amount_per_sec) + " В СЕКУНДУ"

# ---------- СКИН (эволюция от уровня) ----------

# Подбираем картинку скина под текущий уровень (вызывается при запуске игры,
# при левелапе и после ребитха): уровень из сохранения -> нужная стадия.
# Файлы называются по номеру стадии: assets/skins/1.png .. 30.png.
# Есть файл стадии - ставим его, нет файла - подставляем базовую assets/3.png.
func _update_skin() -> void:
	if click_btn != null:
		var tex: Texture2D = load("res://assets/3.png")
		if GameState.skin_tier() >= 1:
			var p := "res://assets/skins/%d.png" % GameState.skin_tier()
			if ResourceLoader.exists(p):
				var loaded: Texture2D = load(p)
				if loaded != null:
					tex = loaded
		click_btn.texture_normal = tex

# ---------- СИГНАЛЫ ----------

func _on_game_money_changed(new_money) -> void:
	money_changed.emit(new_money)

func _on_game_click_indicator(amount) -> void:
	click_indicator.emit(amount)

func _on_upgrades_changed() -> void:
	_update_labels()
	_update_level_ui()
	_update_skin()

# Клик по большой кнопке - считает автозагрузка GameState
func _on_click_btn_button_down() -> void:
	GameState.click()

# ---------- ОПЫТ И УРОВЕНЬ ----------

func _on_xp_changed(_xp, _level) -> void:
	_update_level_ui()

func _update_level_ui() -> void:
	if level_lbl != null:
		level_lbl.text = "УР. %d" % GameState.level
		level_lbl.tooltip_text = "За каждый уровень: +5%% к клику и к секунде. Ребитх: x2 ко всему доходу навсегда"
	if xp_bar != null:
		xp_bar.max_value = GameState.xp_to_next_level(GameState.level)
		xp_bar.value = GameState.xp
	if xp_lbl != null:
		xp_lbl.text = "%d/%d" % [GameState.xp, GameState.xp_to_next_level(GameState.level)]
	if skin_lbl != null:
		var left := GameState.levels_to_next_skin()
		if left <= 0:
			skin_lbl.text = "СКИН МАКС."
		else:
			skin_lbl.text = "ДО НОВОГО СКИНА: %d УР." % left

# Скин прокачался: вспышка золотом + смена картинки или сообщение о максимуме
func _on_level_up(new_level: int, skin_tier_changed: bool) -> void:
	_update_level_ui()
	_update_skin()
	if level_lbl != null:
		level_lbl.modulate = Color(1, 0.85, 0.25)
		var tween := create_tween()
		tween.tween_property(level_lbl, "modulate", Color.WHITE, 1.2)
	if GameState.skin_maxed():
		# Картинки закончились (или уже был ребитх - скин всегда максимальный)
		_show_popup("Картинка достигла максимального уровня!", 2.5)
	elif skin_tier_changed:
		_show_popup("Новая картинка скина! Стадия %d из %d" % [GameState.skin_tier(), GameState.SKIN_MAX_TIER], 2.2)
	print("УРОВЕНЬ! Скин прокачан до %d уровня (+5%% к клику и к секунде)" % new_level)

# ---------- ВСПЛЫВАЮЩИЕ СООБЩЕНИЯ ----------

func _show_popup(text: String, hold := 3.0) -> void:
	if offline_lbl == null:
		return
	if _popup_tween != null and _popup_tween.is_valid():
		_popup_tween.kill()
	offline_lbl.text = text
	offline_lbl.modulate.a = 0.0
	offline_lbl.visible = true
	_popup_tween = create_tween()
	_popup_tween.tween_property(offline_lbl, "modulate:a", 1.0, 0.4)
	_popup_tween.tween_interval(hold)
	_popup_tween.tween_property(offline_lbl, "modulate:a", 0.0, 0.8)
	_popup_tween.tween_callback(func(): offline_lbl.visible = false)

# "Пока вас не было: +X шляп" - за время, пока игра была закрыта
func _show_offline_popup() -> void:
	if GameState.offline_gained < 1.0:
		return
	_show_popup("Пока вас не было:\n+" + GameState.fmt(GameState.offline_gained) + " Шляп", 3.5)


func _on_button_pressed() -> void:
	YandexSDK.show_rewarded_ad()

func fs_ad_res(result:String) -> void:
	if result == "opened":
		AudioServer.set_bus_mute(0, true)
		is_ad_open = true
	elif result == "closed" or result == "error":
		is_ad_open = false

func rew_ad_res_money(result:String) -> void:
	if result == "opened":
		AudioServer.set_bus_mute(0, true)
		is_ad_open = true
	elif result == "closed" or result == "error":
		is_ad_open = false
	elif result == "rewarded":
		GameState.double_money()


func _on_info_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/credits.tscn")


func _on_settings_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")
	
func _notification(what: int) -> void:
	if not is_ad_open:
		match what:
			NOTIFICATION_WM_WINDOW_FOCUS_OUT:
				AudioServer.set_bus_mute(0, true)
			NOTIFICATION_WM_WINDOW_FOCUS_IN:
				AudioServer.set_bus_mute(0, false)
