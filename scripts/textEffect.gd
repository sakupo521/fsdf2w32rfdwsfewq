@tool
extends RichTextEffect
class_name GradientEffect

# Тег для использования в тексте, например: [gradient]ubiyca smerty[/gradient]
var bbcode := "gradient"

func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	# Скорость переливания (чем выше, тем быстрее меняются цвета)
	var speed := 1.0
	
	# Ширина градиента (чем меньше число, тем растянутее цвета по тексту)
	var frequency := 0.05 
	
	# Вычисляем оттенок (Hue) от 0.0 до 1.0 на основе времени и позиции символа
	var hue := fmod(char_fx.elapsed_time * speed + char_fx.range.x * frequency, 1.0)
	
	# Задаем цвет через HSV (Оттенок, Насыщенность, Яркость)
	char_fx.color = Color.from_hsv(hue, 0.4, 1.0)
	
	return true
