@tool
extends RichTextEffect
class_name MusicEffect

# Использование: [music]Музыка: ubiyca smerty[/music]
var bbcode := "music"

func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	# --- 1. НАСТРОЙКИ ---
	var speed := 4.0          # Скорость анимации
	var wave_height := 8.0    # Высота прыжка (амплитуда эквалайзера)
	var freq := 1.0           # Плотность волны между буквами
	
	# Внутреннее время для каждого символа с уникальным сдвигом
	var time = char_fx.elapsed_time * speed + (char_fx.range.x * freq)
	
	# --- 2. ЭФФЕКТ ЭКВАЛАЙЗЕРА (Движение вверх-вниз) ---
	# Смешиваем синус и косинус, чтобы движение было более живым и "рваным", как реальный звук
	var equalizer = sin(time) * cos(time * 0.6)
	
	# Применяем вертикальный сдвиг (прыжки)
	char_fx.offset.y = equalizer * wave_height
	
	# --- 3. ЭФФЕКТ ВИБРАЦИИ (Высокие частоты) ---
	# Добавим микро-дрожание по горизонтали, будто буква вибрирует от баса
	var bass_rumble := sin(char_fx.elapsed_time * 30.0 + char_fx.range.x) * 1.5
	char_fx.offset.x = bass_rumble
	
	# --- 4. НЕОНОВЫЙ ГРАДИЕНТ (Synthwave / Музыкальный вайб) ---
	# Плавно переливаем цвета: Ярко-Розовый -> Фиолетовый -> Кислотно-Синий
	var color_phase := sin(char_fx.elapsed_time * 2.0 + char_fx.range.x * 0.4) * 0.5 + 0.5
	
	var neon_pink := Color("0080ffff")
	var neon_blue := Color("00eeffff")
	
	# Интерполируем (смешиваем) два цвета
	char_fx.color = neon_pink.lerp(neon_blue, color_phase)
	
	return true
