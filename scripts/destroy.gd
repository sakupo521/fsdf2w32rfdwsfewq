extends Label

func _on_destroy_timer_timeout() -> void:
	# Создаем твин
	var tween = create_tween()
	
	# Настраиваем, чтобы анимации движения и растворения шли ОДНОВРЕМЕННО
	tween.set_parallel(true)
	
	# 1. Плавно перемещаем вверх (уменьшаем Y на 50 пикселей) за 0.5 секунды
	tween.tween_property(self, "position:y", position.y - 50, 0.4)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
		
	# 2. Плавно делаем прозрачным (альфа-канал 'modulate:a' в 0.0) за 0.5 секунды
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	
	# 3. После завершения ВСЕХ анимаций — удаляем объект из памяти
	tween.chain().tween_callback(queue_free)
