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
var journal_open := false
var quests := [
	{"id": "meet_teacher", "title": "Знакомство", "description": "Найди учителя и начни первый урок.", "done": false, "reward": 10},
	{"id": "learn_words", "title": "Первые слова", "description": "Выучи все 30 базовых слов из первого набора.", "done": false, "reward": 20},
	{"id": "explore_village", "title": "Исследователь", "description": "Осмотри деревню и поговори с учителем ещё раз.", "done": false, "reward": 15},
	{"id": "coin_hunt", "title": "Первая находка", "description": "Собери четыре монеты, спрятанные на площади.", "done": false, "reward": 10}
]
var coins := 0
var journal_panel: PanelContainer
var journal_text: RichTextLabel
var dialog_panel: PanelContainer
var dialog_text: Label
var dialog_open := false
var player_visual: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var walk_phase := 0.0
var camera_yaw := 0.0
var sound_player: AudioStreamPlayer
var inventory: Dictionary = {}
var inventory_panel: PanelContainer
var inventory_text: RichTextLabel
var shop_panel: PanelContainer
var shop_text: Label
var coins_label: Label
var collected_coin_ids: Array[String] = []
var wordbook_panel: PanelContainer
var wordbook_text: RichTextLabel
const VILLAGE_COIN_POSITIONS: Array[Vector3] = [Vector3(-1.6, 0.8, -8.0), Vector3(1.6, 0.8, -8.0), Vector3(-3.0, 0.8, -12.0), Vector3(3.0, 0.8, -12.0)]

func _ready() -> void:
	_load_progress()
	_build_world()
	_build_player()
	_build_hud()
	_build_sound()
	_build_journal_panel()
	_build_dialog_panel()
	_build_inventory_panel()
	_build_shop_panel()
	_build_wordbook_panel()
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

	# Collectible Kenney coins. Each pickup has its own Area3D trigger.
	var coin_scene := load("res://assets/kenney/models/coin.glb") as PackedScene
	for i in range(VILLAGE_COIN_POSITIONS.size()):
		var coin_id := "village_coin_%d" % i
		if collected_coin_ids.has(coin_id):
			continue
		var pickup := Area3D.new()
		pickup.name = "CoinPickup_%d" % i
		pickup.position = VILLAGE_COIN_POSITIONS[i]
		pickup.collision_layer = 0
		pickup.collision_mask = 1
		var trigger := CollisionShape3D.new()
		var trigger_shape := SphereShape3D.new()
		trigger_shape.radius = 0.9
		trigger.shape = trigger_shape
		pickup.add_child(trigger)
		if coin_scene != null:
			var coin_model := coin_scene.instantiate() as Node3D
			coin_model.scale = Vector3(0.65, 0.65, 0.65)
			pickup.add_child(coin_model)
		else:
			var fallback := MeshInstance3D.new()
			var coin_mesh := CylinderMesh.new()
			coin_mesh.top_radius = 0.35
			coin_mesh.bottom_radius = 0.35
			coin_mesh.height = 0.12
			fallback.mesh = coin_mesh
			fallback.rotation_degrees.x = 90
			fallback.material_override = _material(Color("#f4c542"))
			pickup.add_child(fallback)
		pickup.body_entered.connect(_on_coin_body_entered.bind(coin_id, pickup))
		add_child(pickup)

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
	_box(house, Vector3(-1.05, 2.25, 0), Vector3(2.45, 0.22, 4.15), roof_color, Vector3(0, 0, 0.48))
	_box(house, Vector3(1.05, 2.25, 0), Vector3(2.45, 0.22, 4.15), roof_color, Vector3(0, 0, -0.48))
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
	player_visual = Node3D.new()
	player_visual.name = "BlockyHero"
	player.add_child(player_visual)
	_box(player_visual, Vector3(0, 1.02, 0), Vector3(0.66, 0.76, 0.38), Color("#2879b8"))
	_box(player_visual, Vector3(0, 1.43, 0), Vector3(0.24, 0.16, 0.24), Color("#d6a77c"))
	_box(player_visual, Vector3(0, 1.78, 0), Vector3(0.56, 0.56, 0.52), Color("#e6b98f"))
	_box(player_visual, Vector3(-0.13, 1.82, -0.267), Vector3(0.055, 0.07, 0.025), Color("#292b32"))
	_box(player_visual, Vector3(0.13, 1.82, -0.267), Vector3(0.055, 0.07, 0.025), Color("#292b32"))
	_box(player_visual, Vector3(0, 1.67, -0.272), Vector3(0.13, 0.035, 0.025), Color("#8d4e45"))
	left_leg = Node3D.new()
	left_leg.position = Vector3(-0.18, 0.66, 0)
	player_visual.add_child(left_leg)
	_box(left_leg, Vector3(0, -0.27, 0), Vector3(0.24, 0.62, 0.27), Color("#26364f"))
	_box(left_leg, Vector3(0, -0.56, -0.07), Vector3(0.28, 0.16, 0.42), Color("#34343a"))
	right_leg = Node3D.new()
	right_leg.position = Vector3(0.18, 0.66, 0)
	player_visual.add_child(right_leg)
	_box(right_leg, Vector3(0, -0.27, 0), Vector3(0.24, 0.62, 0.27), Color("#26364f"))
	_box(right_leg, Vector3(0, -0.56, -0.07), Vector3(0.28, 0.16, 0.42), Color("#34343a"))
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.39, 1.31, 0)
	player_visual.add_child(left_arm)
	_box(left_arm, Vector3(0, -0.28, 0), Vector3(0.2, 0.58, 0.22), Color("#d6a77c"))
	right_arm = Node3D.new()
	right_arm.position = Vector3(0.39, 1.31, 0)
	player_visual.add_child(right_arm)
	_box(right_arm, Vector3(0, -0.28, 0), Vector3(0.2, 0.58, 0.22), Color("#d6a77c"))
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
	xp_label.text = "Уровень %d   •   XP: %d   •   Слова: %d/30" % [_current_level(), xp, completed_words.size()]
	column.add_child(xp_label)
	coins_label = Label.new()
	coins_label.text = "Монеты: %d" % coins
	column.add_child(coins_label)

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

func _build_sound() -> void:
	sound_player = AudioStreamPlayer.new()
	sound_player.name = "UISound"
	add_child(sound_player)

func _play_ui_sound(frequency: float = 660.0) -> void:
	if sound_player == null:
		return
	var rate := 22050
	var count := 2205
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var envelope := 1.0 - float(i) / float(count)
		var sample := int(sin(TAU * frequency * float(i) / float(rate)) * envelope * 5000.0)
		bytes.encode_s16(i * 2, sample)
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = rate
	tone.stereo = false
	tone.data = bytes
	sound_player.stream = tone
	sound_player.play()

func _build_journal_panel() -> void:
	var layer := get_node("HUD") as CanvasLayer
	journal_panel = PanelContainer.new()
	journal_panel.set_anchors_preset(Control.PRESET_CENTER)
	journal_panel.position = Vector2(-230, -190)
	journal_panel.custom_minimum_size = Vector2(460, 380)
	journal_panel.visible = false
	layer.add_child(journal_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	journal_panel.add_child(column)
	var heading := Label.new()
	heading.text = "ЖУРНАЛ ПРИКЛЮЧЕНИЙ"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	journal_text = RichTextLabel.new()
	journal_text.bbcode_enabled = true
	journal_text.fit_content = true
	journal_text.custom_minimum_size = Vector2(420, 270)
	column.add_child(journal_text)
	var close := Button.new()
	close.text = "Закрыть журнал"
	close.pressed.connect(_toggle_journal)
	column.add_child(close)
	_refresh_journal()

func _build_dialog_panel() -> void:
	var layer := get_node("HUD") as CanvasLayer
	dialog_panel = PanelContainer.new()
	dialog_panel.set_anchors_preset(Control.PRESET_CENTER)
	dialog_panel.position = Vector2(-220, -125)
	dialog_panel.custom_minimum_size = Vector2(440, 250)
	dialog_panel.visible = false
	layer.add_child(dialog_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	dialog_panel.add_child(column)
	var heading := Label.new()
	heading.text = "УЧИТЕЛЬ ЭДВАРД"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	dialog_text = Label.new()
	dialog_text.text = "Привет! Добро пожаловать в деревню. Я помогу тебе выучить английский с самого начала."
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(400, 90)
	column.add_child(dialog_text)
	var lesson_button := Button.new()
	lesson_button.text = "Начать урок"
	lesson_button.custom_minimum_size = Vector2(0, 48)
	lesson_button.pressed.connect(_start_lesson_from_dialog)
	column.add_child(lesson_button)
	var close_button := Button.new()
	close_button.text = "Позже"
	close_button.pressed.connect(_close_dialog)
	column.add_child(close_button)

func _start_lesson_from_dialog() -> void:
	_close_dialog()
	_open_lesson()

func _close_dialog() -> void:
	dialog_open = false
	dialog_panel.visible = false

func _toggle_journal() -> void:
	if lesson_open or dialog_open:
		return
	journal_open = not journal_open
	journal_panel.visible = journal_open
	if journal_open:
		_refresh_journal()

func _refresh_journal() -> void:
	if journal_text == null:
		return
	var content := "[b]Уровень:[/b] %d    [b]Опыт:[/b] %d XP    [b]Монеты:[/b] %d\n\n[b]АКТИВНЫЕ И ЗАВЕРШЁННЫЕ ЗАДАНИЯ[/b]\n" % [_current_level(), xp, coins]
	for quest in quests:
		var mark := "[color=green]✓ Выполнено[/color]" if quest["done"] else "[color=orange]○ В процессе[/color]"
		content += "\n[b]%s[/b]  %s\n%s\nНаграда: %d монет\n" % [quest["title"], mark, quest["description"], quest["reward"]]
	journal_text.text = content

func _complete_quest(quest_id: String) -> void:
	for quest in quests:
		if quest["id"] == quest_id and not quest["done"]:
			quest["done"] = true
			coins += int(quest["reward"])
			_save_progress()
			_refresh_journal()
			_update_progress()
			_refresh_inventory()
			return

func _current_level() -> int:
	return 1 + int(xp / 100)

func _build_inventory_panel() -> void:
	var layer := get_node("HUD") as CanvasLayer
	inventory_panel = PanelContainer.new()
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-210, -160)
	inventory_panel.custom_minimum_size = Vector2(420, 320)
	inventory_panel.visible = false
	layer.add_child(inventory_panel)
	var column := VBoxContainer.new()
	inventory_panel.add_child(column)
	var heading := Label.new()
	heading.text = "РЮКЗАК"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	inventory_text = RichTextLabel.new()
	inventory_text.custom_minimum_size = Vector2(390, 190)
	inventory_text.bbcode_enabled = true
	column.add_child(inventory_text)
	var close := Button.new()
	close.text = "Закрыть"
	close.pressed.connect(func(): inventory_panel.visible = false)
	column.add_child(close)
	_refresh_inventory()

func _build_shop_panel() -> void:
	var layer := get_node("HUD") as CanvasLayer
	shop_panel = PanelContainer.new()
	shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	shop_panel.position = Vector2(-220, -180)
	shop_panel.custom_minimum_size = Vector2(440, 360)
	shop_panel.visible = false
	layer.add_child(shop_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	shop_panel.add_child(column)
	var heading := Label.new()
	heading.text = "ЛАВКА ДЕРЕВНИ"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	shop_text = Label.new()
	shop_text.text = "Покупай полезные вещи за монеты, полученные за задания."
	shop_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(shop_text)
	_add_shop_item(column, "Тетрадь", "Записывай новые английские слова.", 5)
	_add_shop_item(column, "Бутылка воды", "Предмет для будущих путешествий.", 8)
	_add_shop_item(column, "Словарь", "Помощник для изучения новых слов.", 12)
	var close := Button.new()
	close.text = "Закрыть"
	close.pressed.connect(func(): shop_panel.visible = false)
	column.add_child(close)

func _add_shop_item(parent: VBoxContainer, item_name: String, description: String, price: int) -> void:
	var button := Button.new()
	button.text = "%s — %d монет" % [item_name, price]
	button.custom_minimum_size = Vector2(0, 48)
	button.pressed.connect(_buy_item.bind(item_name, price, description))
	parent.add_child(button)

func _buy_item(item_name: String, price: int, description: String) -> void:
	if coins < price:
		shop_text.text = "Не хватает монет. Выполняй задания учителя, чтобы заработать."
		return
	coins -= price
	inventory[item_name] = int(inventory.get(item_name, 0)) + 1
	_save_progress()
	_refresh_inventory()
	_refresh_journal()
	_update_progress()
	shop_text.text = "Куплено: %s. %s" % [item_name, description]
	_play_ui_sound(760.0)

func _refresh_inventory() -> void:
	if inventory_text == null:
		return
	var content := "[b]Монеты:[/b] %d\n\n" % coins
	if inventory.is_empty():
		content += "Пока пусто. Загляни в лавку деревни."
	else:
		for item_name in inventory:
			content += "• %s — %d шт.\n" % [item_name, int(inventory[item_name])]
	inventory_text.text = content

func _open_inventory() -> void:
	if lesson_open or dialog_open or journal_open:
		return
	_refresh_inventory()
	inventory_panel.visible = true

func _open_shop() -> void:
	if lesson_open or dialog_open or journal_open:
		return
	shop_panel.visible = true

func _build_wordbook_panel() -> void:
	var layer := get_node("HUD") as CanvasLayer
	wordbook_panel = PanelContainer.new()
	wordbook_panel.set_anchors_preset(Control.PRESET_CENTER)
	wordbook_panel.position = Vector2(-250, -210)
	wordbook_panel.custom_minimum_size = Vector2(500, 420)
	wordbook_panel.visible = false
	layer.add_child(wordbook_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	wordbook_panel.add_child(column)
	var heading := Label.new()
	heading.text = "МОЙ СЛОВАРЬ • A0"
	heading.add_theme_font_size_override("font_size", 22)
	column.add_child(heading)
	wordbook_text = RichTextLabel.new()
	wordbook_text.bbcode_enabled = true
	wordbook_text.fit_content = false
	wordbook_text.custom_minimum_size = Vector2(460, 320)
	column.add_child(wordbook_text)
	var close := Button.new()
	close.text = "Закрыть"
	close.pressed.connect(func(): wordbook_panel.visible = false)
	column.add_child(close)
	_refresh_wordbook()

func _refresh_wordbook() -> void:
	if wordbook_text == null:
		return
	var words := _load_vocabulary()
	var content := "[b]Выучено: %d из %d[/b]\\n\\n" % [completed_words.size(), words.size()]
	for word in words:
		var learned := completed_words.has(str(word["en"]))
		var marker := "[color=green]✓[/color]" if learned else "[color=gray]○[/color]"
		content += "%s  [b]%s[/b] — %s\\n" % [marker, word["en"], word["ru"]]
	wordbook_text.text = content

func _open_wordbook() -> void:
	if lesson_open or dialog_open or journal_open or inventory_panel.visible or shop_panel.visible or wordbook_panel.visible:
		return
	_refresh_wordbook()
	wordbook_panel.visible = true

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

	var journal_button := Button.new()
	journal_button.text = "ЗАДАНИЯ"
	journal_button.custom_minimum_size = Vector2(112, 52)
	journal_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	journal_button.position = Vector2(-252, -92)
	journal_button.pressed.connect(_toggle_journal)
	layer.add_child(journal_button)

	var inventory_button := Button.new()
	inventory_button.text = "РЮКЗАК"
	inventory_button.custom_minimum_size = Vector2(104, 48)
	inventory_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	inventory_button.position = Vector2(-360, -92)
	inventory_button.pressed.connect(_open_inventory)
	layer.add_child(inventory_button)

	var shop_button := Button.new()
	shop_button.text = "ЛАВКА"
	shop_button.custom_minimum_size = Vector2(104, 48)
	shop_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	shop_button.position = Vector2(-470, -92)
	shop_button.pressed.connect(_open_shop)
	layer.add_child(shop_button)

	var wordbook_button := Button.new()
	wordbook_button.text = "СЛОВАРЬ"
	wordbook_button.custom_minimum_size = Vector2(112, 48)
	wordbook_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wordbook_button.position = Vector2(-590, -92)
	wordbook_button.pressed.connect(_open_wordbook)
	layer.add_child(wordbook_button)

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
	spacer.custom_minimum_size = Vector2(72, 66)
	parent.add_child(spacer)

func _add_direction_button(parent: GridContainer, caption: String, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 52)
	button.button_down.connect(func(): held_directions[direction] = true)
	button.button_up.connect(func(): held_directions[direction] = false)
	parent.add_child(button)

func _physics_process(delta: float) -> void:
	if player == null or lesson_open or journal_open or dialog_open or inventory_panel.visible or shop_panel.visible:
		return
	var input_dir := Vector3.ZERO
	if Input.is_action_pressed("move_forward") or held_directions.get("forward", false):
		input_dir.z -= 1
	if Input.is_action_pressed("move_back") or held_directions.get("back", false):
		input_dir.z += 1
	if Input.is_action_pressed("move_left") or held_directions.get("left", false):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right") or held_directions.get("right", false):
		input_dir.x += 1
	if input_dir.length() > 0.01:
		input_dir = input_dir.normalized()
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-input_dir.x, -input_dir.z), delta * 12.0)
		player.velocity.x = input_dir.x * 4.2
		player.velocity.z = input_dir.z * 4.2
		walk_phase += delta * 10.0
		var swing := sin(walk_phase) * 0.58
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing
		left_arm.rotation.x = -swing * 0.72
		right_arm.rotation.x = swing * 0.72
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 24.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 24.0 * delta)
		left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, delta * 12.0)
		right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, delta * 12.0)
		left_arm.rotation.x = lerp_angle(left_arm.rotation.x, 0.0, delta * 12.0)
		right_arm.rotation.x = lerp_angle(right_arm.rotation.x, 0.0, delta * 12.0)
	player.velocity.y -= 20.0 * delta
	if player.is_on_floor():
		player.velocity.y = 0
	player.move_and_slide()
	var camera := get_node_or_null("Camera3D") as Camera3D
	if camera != null:
		var offset := Vector3(sin(camera_yaw) * 12.0, 8.0, cos(camera_yaw) * 12.0)
		camera.position = camera.position.lerp(player.position + offset, delta * 5.0)
		camera.look_at(player.position + Vector3(0, 0.7, 0), Vector3.UP)
	if Input.is_action_just_pressed("interact"):
		_try_interact()

func _try_interact() -> void:
	if lesson_open or dialog_open:
		return
	if player.global_position.distance_to(NPC_POSITION) <= 3.2:
		_complete_quest("meet_teacher")
		if quests[1]["done"]:
			_complete_quest("explore_village")
		dialog_text.text = "Привет, путешественник! Меня зовут Эдвард. Здесь мы будем учить английский постепенно: сначала простые слова, затем фразы и разговоры. Готов к первому уроку?"
		_play_ui_sound(520.0)
		dialog_open = true
		dialog_panel.visible = true
	else:
		status_label.text = "Учитель ждёт на площади впереди. Подойди ближе."

func _open_lesson() -> void:
	dialog_open = false
	lesson_open = true
	lesson_panel.visible = true
	_show_next_word()

func _show_next_word() -> void:
	for child in answer_box.get_children():
		child.queue_free()
	var words := _load_vocabulary()
	var next_word: Dictionary = {}
	for word in words:
		if not completed_words.has(word["en"]):
			next_word = word
			break
	if next_word.is_empty():
		_complete_quest("learn_words")
		lesson_text.text = "Отличная работа! Ты выучил все 30 базовых слов. Задание выполнено — награда добавлена в журнал."
		var finish := Button.new()
		finish.text = "Завершить урок"
		finish.pressed.connect(_close_lesson)
		answer_box.add_child(finish)
		return

	var options: Array[String] = [str(next_word["ru"])]
	var distractors: Array[String] = []
	for candidate in words:
		if candidate["en"] != next_word["en"] and not distractors.has(str(candidate["ru"])):
			distractors.append(str(candidate["ru"]))
	distractors.shuffle()
	options.append_array(distractors.slice(0, 2))
	options.shuffle()
	next_word["answers"] = options
	next_word["correct"] = options.find(str(next_word["ru"]))
	lesson_text.text = "УЧИТЕЛЬ • СЛОВО %d ИЗ %d\n\n%s\nКак переводится это слово?" % [completed_words.size() + 1, words.size(), next_word["en"]]
	for i in range(next_word["answers"].size()):
		var answer := Button.new()
		answer.text = str(next_word["answers"][i])
		answer.custom_minimum_size = Vector2(0, 44)
		answer.pressed.connect(_check_answer.bind(next_word, i))
		answer_box.add_child(answer)

func _load_vocabulary() -> Array:
	var file := FileAccess.open("res://data/vocabulary/a0_starter.json", FileAccess.READ)
	if file == null:
		return [{"en": "HELLO", "ru": "Привет"}, {"en": "GOODBYE", "ru": "До свидания"}, {"en": "THANK YOU", "ru": "Спасибо"}]
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Array else []

func _check_answer(word: Dictionary, selected: int) -> void:
	if selected == int(word["correct"]):
		_play_ui_sound(880.0)
		completed_words.append(str(word["en"]))
		xp += 10
		if completed_words.size() >= 30:
			_complete_quest("learn_words")
		_save_progress()
		_update_progress()
		_refresh_journal()
		_refresh_wordbook()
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
	xp_label.text = "Уровень %d   •   XP: %d   •   Слова: %d/30" % [_current_level(), xp, completed_words.size()]
	if coins_label != null:
		coins_label.text = "Монеты: %d" % coins

func _on_coin_body_entered(body: Node3D, coin_id: String, pickup: Area3D) -> void:
	if body != player or collected_coin_ids.has(coin_id):
		return
	collected_coin_ids.append(coin_id)
	coins += 1
	pickup.queue_free()
	_play_ui_sound(980.0)
	if collected_coin_ids.size() >= VILLAGE_COIN_POSITIONS.size():
		_complete_quest("coin_hunt")
	_update_progress()
	_refresh_journal()
	_refresh_inventory()
	_save_progress()
	status_label.text = "Монета найдена! +1 монета."

func _close_lesson() -> void:
	lesson_open = false
	lesson_panel.visible = false
	status_label.text = "Продолжай исследовать деревню. Выучено слов: %d из 30." % completed_words.size()

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "xp", xp)
	config.set_value("progress", "completed_words", completed_words)
	config.set_value("progress", "coins", coins)
	config.set_value("progress", "inventory", inventory)
	config.set_value("progress", "collected_coin_ids", collected_coin_ids)
	config.set_value("progress", "quests", quests)
	config.save(SAVE_PATH)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		xp = int(config.get_value("progress", "xp", 0))
		coins = int(config.get_value("progress", "coins", 0))
		inventory = config.get_value("progress", "inventory", {})
		var saved_coin_ids = config.get_value("progress", "collected_coin_ids", [])
		collected_coin_ids.clear()
		for coin_id in saved_coin_ids:
			collected_coin_ids.append(str(coin_id))
		var saved_quests = config.get_value("progress", "quests", [])
		if saved_quests is Array and not saved_quests.is_empty():
			for i in range(min(saved_quests.size(), quests.size())):
				quests[i]["done"] = bool(saved_quests[i].get("done", false))
		var saved_words = config.get_value("progress", "completed_words", [])
		completed_words.clear()
		for word in saved_words:
			completed_words.append(str(word))
