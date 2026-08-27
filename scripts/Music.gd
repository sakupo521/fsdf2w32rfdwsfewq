extends Node
# АВТОЗАГРУЗКА Music (project.godot -> Music="*res://scripts/Music.gd")
# Фоновая музыка: песни из списка PLAYLIST играют В СЛУЧАЙНОМ ПОРЯДКЕ
# (как shuffle в плеере: все песни по одному разу, потом мешаем заново).
# Не обрывается при смене сцены.
#
# КАК ПОЛЬЗОВАТЬСЯ:
#   1) Кидай mp3-файлы в папку assets/music/
#   2) Пропиши их в списке PLAYLIST чуть ниже
#   3) Всё - при запуске игры музыка заиграет сама.
#
# ВАЖНО: у mp3 в настройках импорта (вкладка "Import" -> loop)
# НЕ включай галочку loop - иначе одна песня закрутится сама по себе
# и на следующую список не переключится.

# ──── СПИСОК ПЕСЕН - РЕДАКТИРУЙ ТУТ ────
const PLAYLIST: Array[String] = [
	"res://assets/music/CRAZY_FOG_Mellstroy_x_Crazy_Frog_Axel_F_Mashup_#mellstroy_#crazyf.mp3",
	"res://assets/music/DRUNOSCORD_｜_BURMALSCORD_Discord_Ringtone_X_Mellstroy_Mashup_#disco.mp3",
	"res://assets/music/GTA_V_THEME_Mellstroy_Mashup_#mellstroy_#gtav_#gta_#gta5_#gtavtheme.mp3",
	"res://assets/music/Mellstroy_x_Nokia_3310_Ringtone_#mellstroy_#nokia_#nokia3310_#rington.mp3",
	"res://assets/music/MONEY_SO_DRUN_Mellstroy_x_Yeat_Money_So_Big_Mashup_#mellstroy_#ye.mp3",
	"res://assets/music/Деревня Друнов.mp3",
	"res://assets/music/Сигма Щавель.wav",
	"res://assets/music/Цвет Настроения Красный.wav",
	"res://assets/music/ЧАС_ДРУННОСТИ_ДНС_Меллстрой_х_Ну_Погоди_Птицеферма_Мэшап_#mellstr.mp3",
]
# ───────────────────────────────────────

# Порядок игры: true = в случайном порядке (перемешиваем),
#               false = по порядку списка, по кругу
const SHUFFLE := true

# Громкость по умолчанию (0..100). 50% = примерно -6 дБ (тише в 2 раза).
# Игрок меняет её ползунком в игре, настройка запоминается в user://settings.cfg
var DEFAULT_VOLUME_PERCENT := 10
const SETTINGS_PATH := "user://settings.cfg"

var volume_percent: int = DEFAULT_VOLUME_PERCENT # громкость 0..100
var current: int = -1      # индекс текущей песни в PLAYLIST
var _order: Array[int] = [] # перемешанный порядок песен
var _pos: int = -1          # позиция внутри _order
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	_load_settings()
	player.volume_db = _percent_to_db(volume_percent)
	add_child(player)
	player.finished.connect(_on_song_finished)
	if PLAYLIST.is_empty():
		print("Music: список песен пуст - добавь mp3 в assets/music/ и впиши их в PLAYLIST (scripts/Music.gd)")
		return
	_build_order()
	_play_current()

# ──── ГРОМКОСТЬ (для ползунка) ────

# Вызывается ползунком: value 0..100. 0 = выключено, 100 = полная.
func set_volume_percent(percent: int) -> void:
	volume_percent = clampi(percent, 0, 100)
	if player != null:
		player.volume_db = _percent_to_db(volume_percent)
	_save_settings()

# Проценты -> децибелы (0% = тишина, 50% = -6 дБ, 100% = 0 дБ)
func _percent_to_db(percent: int) -> float:
	if percent <= 0:
		return -80.0 # практически тишина (без -inf, чтобы не ругался плеер)
	return linear_to_db(float(percent) / 100.0)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		volume_percent = clampi(int(cfg.get_value("audio", "music_volume", DEFAULT_VOLUME_PERCENT)), 0, 100)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", volume_percent)
	cfg.save(SETTINGS_PATH)

# ──── ПЛЕЙЛИСТ ────

# Строим порядок песен: 1, 2, 3... или перемешанный
func _build_order() -> void:
	_order = []
	for i in range(PLAYLIST.size()):
		_order.append(i)
	if SHUFFLE:
		_order.shuffle()
	_pos = 0

# Запускает песню, на которую указывает _pos (битые файлы пропускает)
func _play_current() -> void:
	var tried := 0
	while tried < _order.size():
		var idx: int = _order[_pos]
		if ResourceLoader.exists(PLAYLIST[idx]):
			current = idx
			player.stream = load(PLAYLIST[idx])
			player.play()
			print("Music: играет [", current + 1, "/", PLAYLIST.size(), "] ", PLAYLIST[current].get_file())
			return
		tried += 1
		_pos = (_pos + 1) % _order.size()
	push_error("Music: ни один файл из PLAYLIST не найден - проверь пути к mp3")

# Песня закончилась - следующая
func _on_song_finished() -> void:
	next()

# Следующая песня (можно повесить на кнопку): по порядку или случайная.
# Когда все песни сыграли - порядок мешается заново, причём так, чтобы
# только что игравшая песня не выпала первой снова.
func next() -> void:
	if PLAYLIST.is_empty():
		return
	_pos += 1
	if _pos >= _order.size():
		var last_played := current
		_build_order()
		if _order.size() > 1 and _order[0] == last_played:
			# первая в новом порядке = прошлая - меняем её местами со второй
			_order[0] = _order[1]
			_order[1] = last_played
	_play_current()

# Пауза / продолжить
func toggle_pause() -> void:
	player.stream_paused = not player.stream_paused
