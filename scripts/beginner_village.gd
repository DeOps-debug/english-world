extends Node3D

const SAVE_PATH := "user://progress.cfg"
const NPC_POSITION := Vector3(0, 0, -5)

var player: CharacterBody3D
var status_label: Label
var lesson_panel: PanelContainer
var lesson_text: Label
var answer_box: VBoxContainer
var xp_label: Label
var held_directions: Dictionary = {}
var xp := 0
var completed_words: Array[String] = []
var lesson_open := false

func _ready() -> void:
	_load_progress()
	_build_world()
	_build_player()
	_build_hud()
	_build_touch_controls()
	_build_npc()

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#77a86a")
	ground.material_override = ground_material
	add_child(ground)

	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(60, 0.2, 60)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	add_child(floor_body)

	_add_box(Vector3(0, 1, -12), Vector3(5, 2, 4), Color("#e8c99a"))
	_add_box(Vector3(-8, 1, -3), Vector3(4, 2, 4), Color("#d98e72"))
	_add_box(Vector3(8, 1, -5), Vector3(4, 2, 4), Color("#83a9cf"))
	_add_box(Vector3(0, 0.08, 0), Vector3(3, 0.15, 24), Color("#d7c39b"))
	_add_box(Vector3(-3, 0.4, -8), Vector3(0.35, 0.8, 0.35), Color("#795438"))
	_add_box(Vector3(3, 0.4, -8), Vector3(0.35, 0.8, 0.35), Color("#795438"))

func _add_box(pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1, 3)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	body.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#f0bd73")
	body.material_override = material
	player.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	collision.shape = shape
	player.add_child(collision)
	add_child(player)

func _build_npc() -> void:
	var npc := Node3D.new()
	npc.name = "Teacher"
	npc.position = NPC_POSITION
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.8
	body.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#5d83b8")
	body.material_override = material
	npc.add_child(body)
	var marker := Label3D.new()
	marker.text = "TEACHER  •  НАЖМИ E"
	marker.position.y = 1.6
	marker.font_size = 32
	marker.modulate = Color("#fff2bd")
	npc.add_child(marker)
	add_child(npc)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(390, 82)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)

	var heading := Label.new()
	heading.text = "BEGINNER VILLAGE  •  УРОК 1"
	heading.add_theme_font_size_override("font_size", 19)
	column.add_child(heading)

	status_label = Label.new()
	status_label.text = "Подойди к учителю и нажми E / кнопку «Урок»."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	xp_label = Label.new()
	xp_label.text = "Уровень 1   •   XP: %d   •   Слова: %d/3" % [xp, completed_words.size()]
	column.add_child(xp_label)

	lesson_panel = PanelContainer.new()
	lesson_panel.set_anchors_preset(Control.PRESET_CENTER)
	lesson_panel.position = Vector2(-210, -160)
	lesson_panel.custom_minimum_size = Vector2(420, 320)
	lesson_panel.visible = false
	layer.add_child(lesson_panel)

	var lesson_column := VBoxContainer.new()
	lesson_column.add_theme_constant_override("separation", 12)
	lesson_panel.add_child(lesson_column)

	lesson_text = Label.new()
	lesson_text.text = "Урок"
	lesson_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lesson_text.custom_minimum_size = Vector2(380, 90)
	lesson_column.add_child(lesson_text)

	answer_box = VBoxContainer.new()
	answer_box.add_theme_constant_override("separation", 8)
	lesson_column.add_child(answer_box)

	var close_button := Button.new()
	close_button.text = "Закрыть"
	close_button.pressed.connect(_close_lesson)
	lesson_column.add_child(close_button)

func _build_touch_controls() -> void:
	var layer := get_node("HUD") as CanvasLayer
	var pad := GridContainer.new()
	pad.columns = 3
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(22, -178)
	pad.add_theme_constant_override("h_separation", 6)
	pad.add_theme_constant_override("v_separation", 6)
	layer.add_child(pad)

	_add_pad_spacer(pad)
	_add_direction_button(pad, "▲", "forward")
	_add_pad_spacer(pad)
	_add_direction_button(pad, "◀", "left")
	_add_direction_button(pad, "▼", "back")
	_add_direction_button(pad, "▶", "right")

	var interact := Button.new()
	interact.text = "УРОК"
	interact.custom_minimum_size = Vector2(112, 64)
	interact.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact.position = Vector2(-132, -92)
	interact.add_theme_font_size_override("font_size", 18)
	interact.pressed.connect(_try_interact)
	layer.add_child(interact)

func _add_pad_spacer(parent: GridContainer) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(58, 52)
	parent.add_child(spacer)

func _add_direction_button(parent: GridContainer, caption: String, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 52)
	button.button_down.connect(func(): held_directions[direction] = true)
	button.button_up.connect(func(): held_directions[direction] = false)
	parent.add_child(button)

func _physics_process(delta: float) -> void:
	if player == null or lesson_open:
		return
	var direction := Vector3.ZERO
	if Input.is_action_pressed("move_forward") or held_directions.get("forward", false):
		direction.z -= 1
	if Input.is_action_pressed("move_back") or held_directions.get("back", false):
		direction.z += 1
	if Input.is_action_pressed("move_left") or held_directions.get("left", false):
		direction.x -= 1
	if Input.is_action_pressed("move_right") or held_directions.get("right", false):
		direction.x += 1
	if direction.length() > 0:
		direction = direction.normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	player.velocity.y -= 20.0 * delta
	if player.is_on_floor():
		player.velocity.y = 0
	player.move_and_slide()

	var camera := get_node_or_null("Camera3D") as Camera3D
	if camera != null:
		camera.position = player.position + Vector3(0, 8, 12)
		camera.look_at(player.position + Vector3(0, 0, -2), Vector3.UP)

	if Input.is_action_just_pressed("interact"):
		_try_interact()

func _try_interact() -> void:
	if lesson_open:
		return
	if player.global_position.distance_to(NPC_POSITION) <= 3.2:
		_open_lesson()
	else:
		status_label.text = "Подойди ближе к учителю у большой дороги."

func _open_lesson() -> void:
	lesson_open = true
	lesson_panel.visible = true
	_show_next_word()

func _show_next_word() -> void:
	for child in answer_box.get_children():
		child.queue_free()
	var words := [
		{"en": "HELLO", "ru": "Привет", "answers": ["Привет", "Пока", "Спасибо"], "correct": 0},
		{"en": "GOODBYE", "ru": "До свидания", "answers": ["Пожалуйста", "До свидания", "Доброе утро"], "correct": 1},
		{"en": "THANK YOU", "ru": "Спасибо", "answers": ["Извините", "Здравствуйте", "Спасибо"], "correct": 2}
	]
	var next_word: Dictionary = {}
	for word in words:
		if not completed_words.has(word["en"]):
			next_word = word
			break
	if next_word.is_empty():
		lesson_text.text = "Отличная работа! Ты выучил первые 3 слова и получил 30 XP. Возвращайся за новым заданием!"
		var finish := Button.new()
		finish.text = "Завершить урок"
		finish.pressed.connect(_close_lesson)
		answer_box.add_child(finish)
		return

	lesson_text.text = "Учитель: повтори слово и выбери перевод.\n\n%s\n%s" % [next_word["en"], "Как переводится это слово?"]
	for i in range(next_word["answers"].size()):
		var answer := Button.new()
		answer.text = str(next_word["answers"][i])
		answer.custom_minimum_size = Vector2(0, 44)
		answer.pressed.connect(_check_answer.bind(next_word, i))
		answer_box.add_child(answer)

func _check_answer(word: Dictionary, selected: int) -> void:
	if selected == int(word["correct"]):
		completed_words.append(str(word["en"]))
		xp += 10
		_save_progress()
		_update_progress()
		lesson_text.text = "Правильно! %s — %s. +10 XP" % [word["en"], word["ru"]]
		for child in answer_box.get_children():
			child.queue_free()
		var next_button := Button.new()
		next_button.text = "Следующее слово"
		next_button.pressed.connect(_show_next_word)
		answer_box.add_child(next_button)
	else:
		lesson_text.text = "Почти! Попробуй ещё раз. Подсказка: %s." % word["ru"]

func _update_progress() -> void:
	xp_label.text = "Уровень 1   •   XP: %d   •   Слова: %d/3" % [xp, completed_words.size()]

func _close_lesson() -> void:
	lesson_open = false
	lesson_panel.visible = false
	status_label.text = "Продолжай исследовать деревню. Выучено слов: %d." % completed_words.size()

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "xp", xp)
	config.set_value("progress", "completed_words", completed_words)
	config.save(SAVE_PATH)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		xp = int(config.get_value("progress", "xp", 0))
		var saved_words = config.get_value("progress", "completed_words", [])
		completed_words.clear()
		for word in saved_words:
			completed_words.append(str(word))
