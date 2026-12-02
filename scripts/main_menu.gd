extends Control

const WORLD_SCENE := "res://scenes/beginner_village.tscn"

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	var background := ColorRect.new()
	background.color = Color("#182b45")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(520, 0)
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	var title := Label.new()
	title.text = "ENGLISH WORLD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#f5d78e"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Learn English. Explore the world."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color("#dce8f5"))
	column.add_child(subtitle)

	var start := Button.new()
	start.text = "НАЧАТЬ ПРИКЛЮЧЕНИЕ"
	start.custom_minimum_size = Vector2(0, 68)
	start.add_theme_font_size_override("font_size", 24)
	start.pressed.connect(_start_adventure)
	column.add_child(start)

	var note := Label.new()
	note.text = "Офлайн-приключение • Обучение с нуля"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", Color("#b7c8dc"))
	column.add_child(note)

func _start_adventure() -> void:
	get_tree().change_scene_to_file(WORLD_SCENE)
