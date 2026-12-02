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

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material

func _box(parent: Node3D, pos: Vector3, dimensions: Vector3, tint: Color, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.rotation = rotation
	mesh_instance.material_override = _material(tint)
	parent.add_child(mesh_instance)
	return mesh_instance

func _sphere(parent: Node3D, pos: Vector3, radius: float, tint: Color, height: float = -1.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(tint)
	parent.add_child(mesh_instance)
	return mesh_instance

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(tint)
	parent.add_child(mesh_instance)
	return mesh_instance

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	ground.material_override = _material(Color("#78966b"))
	add_child(ground)

	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(60, 0.2, 60)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	add_child(floor_body)

	# Main village lane and small plaza.
	_box(self, Vector3(0, 0.025, -5), Vector3(3.4, 0.05, 29), Color("#b7a17c"))
	_box(self, Vector3(0, 0.04, -12), Vector3(10, 0.08, 7), Color("#c1aa83"))

	_build_house(Vector3(-8, 0, -3), Color("#c58c63"), Color("#654b43"))
	_build_house(Vector3(8, 0, -5), Color("#8caaad"), Color("#465b67"))
	_build_house(Vector3(0, 0, -15), Color("#c5b18a"), Color("#6a5747"))

	# Low fence posts make the village path easier to read.
	for z in [-9.0, -7.0, -5.0, -3.0]:
		_box(self, Vector3(-2.5, 0.45, z), Vector3(0.16, 0.9, 0.16), Color("#72533d"))
		_box(self, Vector3(2.5, 0.45, z), Vector3(0.16, 0.9, 0.16), Color("#72533d"))

func _build_house(origin: Vector3, wall_color: Color, roof_color: Color) -> void:
	var house := Node3D.new()
	house.position = origin
	add_child(house)
	_box(house, Vector3(0, 1.0, 0), Vector3(4.4, 2.0, 3.8), wall_color)
	# Two sloped roof panels form a visible pitched roof rather than a flat box.
	_box(house, Vector3(-1.05, 2.25, 0), Vector3(2.45, 0.22, 4.15), roof_color, Vector3(0, 0, -0.48))
	_box(house, Vector3(1.05, 2.25, 0), Vector3(2.45, 0.22, 4.15), roof_color, Vector3(0, 0, 0.48))
	_box(house, Vector3(0, 0.62, -1.94), Vector3(0.9, 1.25, 0.08), Color("#594538"))
	for x in [-1.25, 1.25]:
		_box(house, Vector3(x, 1.25, -1.96), Vector3(0.72, 0.72, 0.08), Color("#9fc5c8"))
		_box(house, Vector3(x, 1.25, -2.02), Vector3(0.08, 0.82, 0.06), Color("#eee1c8"))
		_box(house, Vector3(x, 1.25, -2.02), Vector3(0.82, 0.08, 0.06), Color("#eee1c8"))

func _build_humanoid(parent: Node3D, clothes: Color, skin: Color) -> void:
	# Simple low-poly person: torso, head, arms and legs. This is a placeholder
	# character silhouette, but no longer a single capsule/oval.
	_sphere(parent, Vector3(0, 1.58, 0), 0.27, skin)
	_box(parent, Vector3(0, 1.02, 0), Vector3(0.62, 0.78, 0.34), clothes)
	_box(parent, Vector3(-0.39, 1.05, 0), Vector3(0.18, 0.68, 0.2), skin, Vector3(0, 0, -0.12))
	_box(parent, Vector3(0.39, 1.05, 0), Vector3(0.18, 0.68, 0.2), skin, Vector3(0, 0, 0.12))
	_box(parent, Vector3(-0.17, 0.38, 0), Vector3(0.22, 0.68, 0.24), Color("#39465a"))
	_box(parent, Vector3(0.17, 0.38, 0), Vector3(0.22, 0.68, 0.24), Color("#39465a"))
	_box(parent, Vector3(0, 1.58, -0.245), Vector3(0.12, 0.045, 0.025), Color("#46352e"))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.95, 3)
	_build_humanoid(player, Color("#3d7291"), Color("#d6a77c"))
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	collision.shape = shape
	player.add_child(collision)
	add_child(player)

func _build_npc() -> void:
	var npc := Node3D.new()
	npc.name = "Teacher"
	npc.position = NPC_POSITION
	_build_humanoid(npc, Color("#8a6545"), Color("#d9ad83"))
	# A discreet floating nameplate; no tiny 3D instruction text.
	var marker := Label3D.new()
	marker.text = "УЧИТЕЛЬ"
	marker.position = Vector3(0, 2.25, 0)
	marker.font_size = 48
	marker.pixel_size = 0.006
	marker.modulate = Color("#fff3d8")
	marker.outline_size = 8
	marker.outline_modulate = Color("#35443d")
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
	heading.text = "ENGLISH WORLD  •  ДЕРЕВНЯ"
	heading.add_theme_font_size_override("font_size", 19)
	column.add_child(heading)

	status_label = Label.new()
	status_label.text = "Найди учителя на площади и нажми «Урок»."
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
		status_label.text = "Учитель ждёт на площади впереди. Подойди ближе."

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

	lesson_text.text = "УЧИТЕЛЬ • ПЕРВОЕ СЛОВО\n\n%s\nКак переводится это слово?" % next_word["en"]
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
		lesson_text.text = "Не совсем. Попробуй ещё раз. Подсказка: %s." % word["ru"]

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
